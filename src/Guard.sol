// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

interface IAction {
    function executeActionDirect(bytes calldata params) external payable;
}

/// @dev Prototype. The host must authorize both configuration and execution.
/// Enabled code has full access to vault storage. This does not validate action parameters.
library Guard {
    struct State {
        mapping(address => bool) enabled;
    }

    error ActionDisabled(address action);
    error NoActionCode(address action);
    event ActionEnabled(address indexed action, bool enabled);

    function setActionEnabled(State storage self, address action, bool enabled) internal {
        if (enabled && action.code.length == 0) revert NoActionCode(action);
        self.enabled[action] = enabled;
        emit ActionEnabled(action, enabled);
    }

    function executeAction(State storage self, address action, bytes calldata params) internal {
        if (!self.enabled[action]) revert ActionDisabled(action);
        if (action.code.length == 0) revert NoActionCode(action);

        (bool success, bytes memory result) = action.delegatecall(abi.encodeCall(IAction.executeActionDirect, (params)));
        if (!success) {
            assembly ("memory-safe") {
                revert(add(result, 32), mload(result))
            }
        }
    }
}
