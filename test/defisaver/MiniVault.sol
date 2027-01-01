// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {DeFiSaverActions} from "../../src/DeFiSaverActions.sol";

contract MiniVault is DeFiSaverActions {
    address public immutable owner = msg.sender;
    error Unauthorized();

    modifier onlyOwner() {
        if (msg.sender != owner) revert Unauthorized();
        _;
    }

    function setActionEnabled(address action, bool enabled) external onlyOwner {
        _setActionEnabled(action, enabled);
    }

    function executeAction(address action, bytes calldata params) external onlyOwner {
        _executeAction(action, params);
    }
}
