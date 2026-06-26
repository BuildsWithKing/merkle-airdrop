// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;

import {IERC20, SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import {MerkleProof} from "@openzeppelin/contracts/utils/cryptography/MerkleProof.sol";
import {EIP712} from "@openzeppelin/contracts/utils/cryptography/EIP712.sol";
import {ECDSA} from "@openzeppelin/contracts/utils/cryptography/ECDSA.sol";

contract MerkleAirdrop is EIP712 {
    /// @dev Using SafeERC20 for IERC20 to safely transfer ERC20 tokens
    using SafeERC20 for IERC20;

    // =========================================== Custom Errors ==================================
    /// @dev Thrown when the proof is invalid.
    error MerkleAirdrop__InvalidProof();

    /// @dev Thrown when the signature is invalid.
    error MerkleAirdrop__InvalidSignature();

    /// @dev Thrown when an account has already claimed their airdrop.
    error MerkleAirdrop__AlreadyClaimed();

    // ========================================== State Variables =================================
    /// @dev The merkle root of the merkle tree that contains all the eligible accounts and their corresponding airdrop amounts.
    bytes32 private immutable i_merkleRoot;

    /// @dev The ERC20 token that will be airdropped to the eligible accounts.
    IERC20 private immutable i_airdropToken;

    /// @dev The type hash for the AirdropClaim message, used for EIP-712 typed data signing.
    bytes32 private constant MESSAGE_TYPEHASH = keccak256("AirdropClaim(address account, uint256 amount)");

    // =========================================== Mappings ========================================
    /// @dev Mapping to track whether an account has already claimed their airdrop.
    mapping(address claimer => bool claimed) s_hasClaimed;

    // =========================================== Structs =========================================
    /// @dev Struct to represent an airdrop claim, containing the account and the amount of tokens to be claimed.
    struct AirdropClaim {
        address account;
        uint256 amount;
    }

    // =========================================== Events ==========================================
    /**
     *     @notice Emitted when an account successfully claims their airdrop.
     *     @param account The address of the account that claimed the airdrop.
     *     @param amount The amount of tokens that were claimed by the account.
     */
    event Claim(address indexed account, uint256 amount);

    // =========================================== Constructor =====================================
    /**
     *     @dev Initializes the MerkleAirdrop contract with the given merkle root and airdrop token.
     *     @param merkleRoot The merkle root of the merkle tree that contains all the eligible accounts and their corresponding airdrop amounts.
     *     @param airdropToken The ERC20 token that will be airdropped to the eligible accounts.
     */
    constructor(bytes32 merkleRoot, IERC20 airdropToken) EIP712("MerkleAirdrop", "1") {
        i_merkleRoot = merkleRoot;
        i_airdropToken = airdropToken;
    }

    // ========================================== External Write Functions ========================
    /**
     * @dev Claims the airdrop for the given account and amount.
     * @param account The address of the account claiming the airdrop.
     * @param amount The amount of tokens to be claimed.
     * @param merkleProof The merkle proof for the claim.
     * @param v The v value of the signature.
     * @param r The r value of the signature.
     * @param s The s value of the signature.
     */
    function claim(address account, uint256 amount, bytes32[] calldata merkleProof, uint8 v, bytes32 r, bytes32 s)
        external
    {
        if (s_hasClaimed[account]) {
            revert MerkleAirdrop__AlreadyClaimed();
        }

        // Revert if the signature is not valid for the given account and amount
        if (!_isValidSignature(account, getMessageHash(account, amount), v, r, s)) {
            revert MerkleAirdrop__InvalidSignature();
        }

        // Calculate using the account and the amount, the hash -> leaf node
        bytes32 leaf = keccak256(bytes.concat(keccak256(abi.encode(account, amount))));
        if (!MerkleProof.verify(merkleProof, i_merkleRoot, leaf)) {
            revert MerkleAirdrop__InvalidProof();
        }
        s_hasClaimed[account] = true;
        emit Claim(account, amount);
        i_airdropToken.safeTransfer(account, amount);
    }

    // ========================================== External Read Functions ==========================
    /**
     * @dev Returns the merkle root of the merkle tree that contains all the eligible accounts and their corresponding airdrop amounts.
     * @return The merkle root.
     */
    function getMerkleRoot() external view returns (bytes32) {
        return i_merkleRoot;
    }

    /**
     * @dev Returns the ERC20 token that will be airdropped to the eligible accounts.
     * @return The ERC20 token.
     */
    function getAirdropToken() external view returns (IERC20) {
        return i_airdropToken;
    }

    // =========================================== Public Read Functions ===========================
    /**
     *     @dev Returns the EIP-712 typed data hash for the given account and amount.
     *     @param account The address of the account claiming the airdrop.
     *     @param amount The amount of tokens to be claimed.
     *     @return The EIP-712 typed data hash.
     */
    function getMessageHash(address account, uint256 amount) public view returns (bytes32) {
        return
            _hashTypedDataV4(keccak256(abi.encode(MESSAGE_TYPEHASH, AirdropClaim({account: account, amount: amount}))));
    }

    // ============================================ Internal Read Functions =========================
    /**
     *     @dev Verifies if the given signature is valid for the given account and digest.
     *     @param account The address of the account claiming the airdrop.
     *     @param digest The EIP-712 typed data hash for the given account and amount.
     *     @param v The v value of the signature.
     *     @param r The r value of the signature.
     *     @param s The s value of the signature.
     *     @return True if the signature is valid, false otherwise.
     */
    function _isValidSignature(address account, bytes32 digest, uint8 v, bytes32 r, bytes32 s)
        internal
        pure
        returns (bool)
    {
        (address actualSigner,,) = ECDSA.tryRecover(digest, v, r, s);
        return actualSigner == account;
    }
}
