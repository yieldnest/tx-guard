// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

interface IDeFiSaverAction {
    function executeActionDirect(bytes calldata params) external payable;
}

/// @dev Prototype. The host must authorize both configuration and execution.
/// Enabled code has full access to vault storage. This does not validate action parameters.
abstract contract DeFiSaverActions {
    mapping(address => bool) public actionEnabled;

    error ActionDisabled(address action);
    error NoActionCode(address action);
    event ActionEnabled(address indexed action, bool enabled);

    function _setActionEnabled(address action, bool enabled) internal {
        if (enabled && action.code.length == 0) revert NoActionCode(action);
        actionEnabled[action] = enabled;
        emit ActionEnabled(action, enabled);
    }

    function _executeAction(address action, bytes calldata params) internal {
        if (!actionEnabled[action]) revert ActionDisabled(action);
        if (action.code.length == 0) revert NoActionCode(action);

        (bool success, bytes memory result) =
            action.delegatecall(abi.encodeCall(IDeFiSaverAction.executeActionDirect, (params)));
        if (!success) {
            assembly ("memory-safe") {
                revert(add(result, 32), mload(result))
            }
        }
    }
}
