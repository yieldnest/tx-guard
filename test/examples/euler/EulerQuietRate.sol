// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {IRiscZeroVerifier, RiscZeroProof} from "../../../src/RiscZeroProof.sol";

interface IEulerMarket {
    function hookConfig() external view returns (address, uint32);
    function interestRateModel() external view returns (address);
    function touch() external;
}

/// @notice Example EVK liquidation hook and fixed-rate model for one dedicated market.
/// @dev Requires continuous hook installation. Deploy a fresh instance after any gap.
contract EulerQuietRate {
    uint32 public constant OP_LIQUIDATE = 1 << 11;
    IEulerMarket public immutable market;
    IRiscZeroVerifier public immutable verifier;
    bytes32 public immutable imageId;
    uint256 public immutable baseRate;
    uint64 public quietSince;
    bool public zeroRate;

    error InvalidMarket();
    error InvalidObservation();
    event ObservationStarted(uint64 since);
    event ZeroRateApplied(uint64 asOf);

    constructor(IEulerMarket vault, IRiscZeroVerifier router, bytes32 guest, uint256 rate) {
        if (address(vault).code.length == 0 || rate == 0 || rate > 291867278914945094175) {
            revert InvalidMarket();
        }
        if (address(router).code.length == 0 || guest == 0) revert RiscZeroProof.InvalidConfiguration();
        market = vault;
        verifier = router;
        imageId = guest;
        baseRate = rate;
    }

    function isHookTarget() external pure returns (bytes4) {
        return this.isHookTarget.selector;
    }

    function _checkInstallation() private view {
        (address target, uint32 ops) = market.hookConfig();
        if (target != address(this) || ops != OP_LIQUIDATE || market.interestRateModel() != address(this)) {
            revert InvalidMarket();
        }
    }

    function start() external {
        _checkInstallation();
        if (quietSince != 0) revert InvalidObservation();
        _reset();
    }

    // EVK forwards the original calldata with the authenticated caller appended.
    // If liquidation reverts, this update rolls back too.
    function liquidate(address, address, uint256, uint256) external {
        if (msg.sender != address(market)) revert InvalidMarket();
        if (quietSince != 0) _reset();
    }

    function _reset() private {
        zeroRate = false;
        quietSince = uint64(block.timestamp);
        emit ObservationStarted(quietSince);
    }

    function applyProof(uint64 asOf, bytes calldata seal) external {
        _checkInstallation();
        uint64 since = quietSince;
        if (zeroRate || since == 0 || asOf > block.timestamp || asOf < uint256(since) + 14 days) {
            revert InvalidObservation();
        }
        bytes memory journal = abi.encodePacked(block.chainid, address(market), address(this), since, asOf, uint256(0));
        RiscZeroProof.check(verifier, imageId, journal, seal);
        zeroRate = true;
        emit ZeroRateApplied(asOf);
        market.touch();
    }

    function computeInterestRate(address, uint256, uint256) external view returns (uint256) {
        return zeroRate ? 0 : baseRate;
    }

    function computeInterestRateView(address, uint256, uint256) external view returns (uint256) {
        return zeroRate ? 0 : baseRate;
    }
}
