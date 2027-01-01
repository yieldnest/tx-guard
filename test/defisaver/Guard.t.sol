// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Guard} from "../../src/Guard.sol";
import {MiniVault} from "./MiniVault.sol";

interface Vm {
    function readFile(string calldata path) external view returns (string memory);
    function parseBytes(string calldata value) external pure returns (bytes memory);
    function trim(string calldata value) external pure returns (string memory);
    function etch(address target, bytes calldata code) external;
    function prank(address sender) external;
    function expectRevert(bytes calldata reason) external;
    function expectPartialRevert(bytes4 selector) external;
}

contract TestToken {
    mapping(address => uint256) public balanceOf;
    mapping(address => mapping(address => uint256)) public allowance;

    function mint(address to, uint256 amount) external {
        balanceOf[to] += amount;
    }

    function approve(address spender, uint256 amount) external returns (bool) {
        allowance[msg.sender][spender] = amount;
        return true;
    }

    function transferFrom(address from, address to, uint256 amount) external returns (bool) {
        allowance[from][msg.sender] -= amount;
        balanceOf[from] -= amount;
        balanceOf[to] += amount;
        return true;
    }
}

contract TestMarket {
    TestToken public immutable asset;
    mapping(address => uint256) public balanceOf;

    constructor(TestToken token) {
        asset = token;
    }

    function deposit(uint256 assets, address receiver) external returns (uint256 shares) {
        asset.transferFrom(msg.sender, address(this), assets);
        shares = assets / 2;
        balanceOf[receiver] += shares;
    }
}

contract TestLogger {
    address public caller;

    function logActionDirectEvent(string calldata, bytes calldata) external {
        caller = msg.sender;
    }
}

contract GuardTest {
    Vm constant vm = Vm(address(uint160(uint256(keccak256("hevm cheat code")))));
    address constant ADAPTER = 0x30aB8926FBE6c3aeEf52aFC575E54FAD3ae84a24;
    TestLogger constant LOGGER = TestLogger(0xcE7a977Cac4a481bc84AC06b2Da0df614e621cf3);
    MiniVault vault;
    TestToken token;
    TestMarket market;

    function setUp() external {
        string memory code = vm.readFile("test/defisaver/fixtures/TokenizedVaultAdapter.hex");
        vm.etch(ADAPTER, vm.parseBytes(vm.trim(code)));
        vm.etch(address(LOGGER), type(TestLogger).runtimeCode);
        vault = new MiniVault();
        token = new TestToken();
        market = new TestMarket(token);
        token.mint(address(vault), 100);
    }

    function depositParams(uint256 minShares) internal view returns (bytes memory) {
        // TokenizedVaultAdapter.Params: amount, limit, vaultAddress, from, to, DEPOSIT.
        return abi.encode(100, minShares, address(market), address(vault), address(vault), uint8(0));
    }

    function testDepositFromVault() external {
        vault.setActionEnabled(ADAPTER, true);
        vault.executeAction(ADAPTER, depositParams(50));

        require(token.balanceOf(address(vault)) == 0);
        require(token.balanceOf(address(market)) == 100);
        require(market.balanceOf(address(vault)) == 50);
        require(LOGGER.caller() == address(vault));
    }

    function testSlippageRevertsDepositAndApproval() external {
        vault.setActionEnabled(ADAPTER, true);
        vm.expectPartialRevert(
            bytes4(keccak256("TokenizedVaultSlippageHit((uint256,uint256,address,address,address,uint8),uint256)"))
        );
        vault.executeAction(ADAPTER, depositParams(51));
        require(token.balanceOf(address(vault)) == 100);
        require(token.allowance(address(vault), address(market)) == 0);
        require(market.balanceOf(address(vault)) == 0);
    }

    function testEachVaultHasItsOwnAllowlist() external {
        MiniVault other = new MiniVault();
        vault.setActionEnabled(ADAPTER, true);
        require(vault.actionEnabled(ADAPTER));
        require(!other.actionEnabled(ADAPTER));
        vm.expectRevert(abi.encodeWithSelector(Guard.ActionDisabled.selector, ADAPTER));
        other.executeAction(ADAPTER, depositParams(50));
    }

    function testDisabledByDefaultAndAfterRemoval() external {
        bytes memory reason = abi.encodeWithSelector(Guard.ActionDisabled.selector, ADAPTER);
        vm.expectRevert(reason);
        vault.executeAction(ADAPTER, depositParams(50));
        vault.setActionEnabled(ADAPTER, true);
        vault.setActionEnabled(ADAPTER, false);
        vm.expectRevert(reason);
        vault.executeAction(ADAPTER, depositParams(50));
    }

    function testOnlyOwnerCanConfigureAndExecute() external {
        bytes memory reason = abi.encodeWithSelector(MiniVault.Unauthorized.selector);
        vm.expectRevert(reason);
        vm.prank(address(123));
        vault.setActionEnabled(ADAPTER, true);
        vault.setActionEnabled(ADAPTER, true);
        vm.expectRevert(reason);
        vm.prank(address(123));
        vault.executeAction(ADAPTER, depositParams(50));
    }

    function testCannotEnableEmptyAddress() external {
        vm.expectRevert(abi.encodeWithSelector(Guard.NoActionCode.selector, address(123)));
        vault.setActionEnabled(address(123), true);
    }
}
