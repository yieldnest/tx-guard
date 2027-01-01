// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {TokenizedVaultAdapter} from "defisaver/actions/utils/TokenizedVaultAdapter.sol";
import {DefisaverLogger} from "defisaver/utils/DefisaverLogger.sol";
import {Guard} from "../../src/Guard.sol";
import {MiniVault} from "./MiniVault.sol";

interface Vm {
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

contract GuardTest {
    Vm constant vm = Vm(address(uint160(uint256(keccak256("hevm cheat code")))));
    address adapter;
    MiniVault vault;
    TestToken token;
    TestMarket market;

    function setUp() external {
        TokenizedVaultAdapter action = new TokenizedVaultAdapter();
        adapter = address(action);
        // Direct actions call the logger at a fixed network address.
        vm.etch(address(action.logger()), type(DefisaverLogger).runtimeCode);
        vault = new MiniVault();
        token = new TestToken();
        market = new TestMarket(token);
        token.mint(address(vault), 100);
    }

    function depositParams(uint256 minShares) internal view returns (bytes memory) {
        return abi.encode(
            TokenizedVaultAdapter.Params({
                amount: 100,
                minOutOrMaxIn: minShares,
                vaultAddress: address(market),
                from: address(vault),
                to: address(vault),
                operationId: TokenizedVaultAdapter.OperationId.DEPOSIT
            })
        );
    }

    function testDepositFromVault() external {
        vault.setActionEnabled(adapter, true);
        vault.executeAction(adapter, depositParams(50));

        require(token.balanceOf(address(vault)) == 0);
        require(token.balanceOf(address(market)) == 100);
        require(market.balanceOf(address(vault)) == 50);
        require(market.balanceOf(adapter) == 0);
    }

    function testSlippageRevertsDepositAndApproval() external {
        vault.setActionEnabled(adapter, true);
        vm.expectPartialRevert(TokenizedVaultAdapter.TokenizedVaultSlippageHit.selector);
        vault.executeAction(adapter, depositParams(51));
        require(token.balanceOf(address(vault)) == 100);
        require(token.allowance(address(vault), address(market)) == 0);
        require(market.balanceOf(address(vault)) == 0);
    }

    function testEachVaultHasItsOwnAllowlist() external {
        MiniVault other = new MiniVault();
        vault.setActionEnabled(adapter, true);
        require(vault.actionEnabled(adapter));
        require(!other.actionEnabled(adapter));
        vm.expectRevert(abi.encodeWithSelector(Guard.ActionDisabled.selector, adapter));
        other.executeAction(adapter, depositParams(50));
    }

    function testDisabledByDefaultAndAfterRemoval() external {
        bytes memory reason = abi.encodeWithSelector(Guard.ActionDisabled.selector, adapter);
        vm.expectRevert(reason);
        vault.executeAction(adapter, depositParams(50));
        vault.setActionEnabled(adapter, true);
        vault.setActionEnabled(adapter, false);
        vm.expectRevert(reason);
        vault.executeAction(adapter, depositParams(50));
    }

    function testOnlyOwnerCanConfigureAndExecute() external {
        bytes memory reason = abi.encodeWithSelector(MiniVault.Unauthorized.selector);
        vm.expectRevert(reason);
        vm.prank(address(123));
        vault.setActionEnabled(adapter, true);
        vault.setActionEnabled(adapter, true);
        vm.expectRevert(reason);
        vm.prank(address(123));
        vault.executeAction(adapter, depositParams(50));
    }

    function testCannotEnableEmptyAddress() external {
        vm.expectRevert(abi.encodeWithSelector(Guard.NoActionCode.selector, address(123)));
        vault.setActionEnabled(address(123), true);
    }
}
