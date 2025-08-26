// SPDX-License-Identifier: MIT
pragma solidity ^0.8.16;

import {ERC20} from "@openzeppelin/contracts/token/ERC20/ERC20.sol";

/**
 * @title DSCStablecoin
 * @notice A decentralized stablecoin implementation inheriting from OpenZeppelin's ERC20
 * @dev This contract manages the minting and burning of the DSC stablecoin, controlled by an authorized engine
 */
contract DSCStablecoin is ERC20("DSCStablecoin", "DSC") {
    /**
     * @notice Error thrown when a non-engine address attempts to call engine-only functions
     */
    error DSCStablecoin__NotDSC_ENGINE();

    /**
     * @notice The address of the DSC engine contract that controls minting and burning
     * @dev This address is set during construction and cannot be changed
     */
    address public DSC_ENGINE;

    /**
     * @notice Initializes the DSC stablecoin contract
     * @param _DSC_ENGINE The address of the engine contract that will control minting and burning
     */
    constructor(address _DSC_ENGINE) {
        DSC_ENGINE = _DSC_ENGINE;
    }

    /**
     * @notice Modifier to restrict function access to only the DSC engine contract
     * @dev Reverts with DSCStablecoin__NotDSC_ENGINE if caller is not the engine
     */
    modifier onlyDSC_ENGINE() {
        if (msg.sender != DSC_ENGINE) {
            revert DSCStablecoin__NotDSC_ENGINE();
        }
        _;
    }

    /**
     * @notice Mints new DSC tokens to a specified address
     * @dev Can only be called by the DSC engine contract
     * @param _to The address to receive the minted tokens
     * @param _amount The amount of tokens to mint
     */
    function mint(address _to, uint256 _amount) public onlyDSC_ENGINE {
        _mint(_to, _amount);
    }

    /**
     * @notice Burns DSC tokens from a specified address
     * @dev Can only be called by the DSC engine contract
     * @param _from The address to burn tokens from
     * @param _amount The amount of tokens to burn
     */
    function burn(address _from, uint256 _amount) public onlyDSC_ENGINE {
        _burn(_from, _amount);
    }
}
