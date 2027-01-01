// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Guard} from "../../src/Guard.sol";

contract MiniVault {
    using Guard for Guard.State;

    Guard.State private guard;
    address public immutable owner = msg.sender;
    error Unauthorized();

    modifier onlyOwner() {
        if (msg.sender != owner) revert Unauthorized();
        _;
    }

    function actionEnabled(address action) external view returns (bool) {
        return guard.enabled[action];
    }

    function setActionEnabled(address action, bool enabled) external onlyOwner {
        guard.setActionEnabled(action, enabled);
    }

    function executeAction(address action, bytes calldata params) external onlyOwner {
        guard.executeAction(action, params);
    }
}
