// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @dev Minimal ABI of RISC Zero's reverting verifier.
interface IRiscZeroVerifier {
    function verify(bytes calldata seal, bytes32 imageId, bytes32 journalDigest) external view;
}

library RiscZeroProof {
    error InvalidConfiguration();

    /// @dev The application supplies the trusted verifier, guest ID and expected outputs.
    function check(IRiscZeroVerifier verifier, bytes32 imageId, bytes memory journal, bytes calldata seal)
        internal
        view
    {
        if (address(verifier).code.length == 0 || imageId == 0) revert InvalidConfiguration();
        verifier.verify(seal, imageId, sha256(journal));
    }
}
