// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {EulerQuietRate, IEulerMarket, IRiscZeroVerifier} from "../src/EulerQuietRate.sol";

interface Vm {
    function warp(uint256 time) external;
    function expectRevert(bytes4 reason) external;
    function prank(address sender) external;
}

contract MockVerifier is IRiscZeroVerifier {
    error InvalidSeal();

    function verify(bytes calldata seal, bytes32 id, bytes32 digest) external pure {
        if (id != bytes32(uint256(1)) || keccak256(seal) != keccak256(abi.encode(digest))) revert InvalidSeal();
    }
}

contract EulerQuietRateTest is IEulerMarket {
    Vm constant vm = Vm(address(uint160(uint256(keccak256("hevm cheat code")))));
    EulerQuietRate model;
    uint64 constant START = 100;
    uint64 constant END = START + 14 days;
    bool installed = true;
    bool failRefresh;
    error RefreshFailed();
    uint256 cachedRate = 42;

    function hookConfig() external view returns (address, uint32) {
        return (address(model), installed ? uint32(1 << 11) : 0);
    }

    function interestRateModel() external view returns (address) {
        return address(model);
    }

    function touch() external {
        if (failRefresh) revert RefreshFailed();
        cachedRate = model.computeInterestRate(address(this), 1, 1);
    }

    function setUp() external {
        vm.warp(START);
        model = new EulerQuietRate(this, new MockVerifier(), bytes32(uint256(1)), 42);
        model.start();
    }

    function seal(uint64 since, uint64 end) private view returns (bytes memory) {
        return
            abi.encode(sha256(abi.encodePacked(block.chainid, address(this), address(model), since, end, uint256(0))));
    }

    function testExactThresholdAndReset() external {
        vm.warp(END);
        bytes memory proof = seal(START, END);
        model.applyProof(END, proof);
        require(cachedRate == 0);
        vm.expectRevert(EulerQuietRate.InvalidObservation.selector);
        model.applyProof(END, proof);
        model.liquidate(address(0), address(0), 1, 0);
        require(model.quietSince() == END && model.computeInterestRateView(address(this), 1, 1) == 42);
        vm.warp(END + 14 days);
        model.applyProof(END + 14 days, seal(END, END + 14 days));
    }

    function testEarlyAndFuture() external {
        vm.warp(END - 1);
        bytes memory early = seal(START, END - 1);
        vm.expectRevert(EulerQuietRate.InvalidObservation.selector);
        model.applyProof(END - 1, early);
        bytes memory future = seal(START, END);
        vm.expectRevert(EulerQuietRate.InvalidObservation.selector);
        model.applyProof(END, future);
    }

    function testStaleAndTamperedProof() external {
        vm.warp(END);
        model.liquidate(address(0), address(0), 1, 0);
        bytes memory stale = seal(START, END);
        vm.expectRevert(EulerQuietRate.InvalidObservation.selector);
        model.applyProof(END, stale);
        vm.warp(END + 14 days);
        bytes memory wrongTimer = seal(START, END + 14 days);
        vm.expectRevert(MockVerifier.InvalidSeal.selector);
        model.applyProof(END + 14 days, wrongTimer);
    }

    function testRefreshFailureRollsBack() external {
        vm.warp(END);
        failRefresh = true;
        bytes memory proof = seal(START, END);
        vm.expectRevert(RefreshFailed.selector);
        model.applyProof(END, proof);
        require(!model.zeroRate() && cachedRate == 42);
    }

    function testHookTrust() external {
        vm.expectRevert(EulerQuietRate.InvalidMarket.selector);
        vm.prank(address(123));
        model.liquidate(address(0), address(0), 1, 0);
        vm.warp(END);
        installed = false;
        bytes memory proof = seal(START, END);
        vm.expectRevert(EulerQuietRate.InvalidMarket.selector);
        model.applyProof(END, proof);
    }
}
