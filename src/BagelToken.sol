// SPDX-License-Identifier:MIT
pragma solidity ^0.8.30;

import {ERC20} from "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";

contract BagelToken is Ownable, ERC20 {
    /**
     * @dev Initializes the contract.
     */
    constructor() ERC20("Bagel", "BAGEL") Ownable(msg.sender) {}

    /**
     * @dev Mints new tokens and assigns them to an account.
     * @param to The account that will receive the tokens.
     * @param amount The amount of tokens to mint.
     */
    function mint(address to, uint256 amount) external onlyOwner {
        _mint(to, amount);
    }
}
