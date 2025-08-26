// SPDX-License-Identifier: MIT
pragma solidity ^0.8.16;

import {OracleReader} from "./OracleReader.sol";
import {DSCStablecoin} from "./DSCStablecoin.sol";

/**
 * @title DSCEngine
 * @notice The core engine contract for the DSC stablecoin system that handles ETH collateral, minting, burning, and liquidations
 * @dev This contract manages the collateralization ratio, ETH deposits, and stablecoin operations
 */
contract DSCEngine {
    error DSCEngine__TransferFailed();
    error DSCEngine__DepositFailed();
    error DSCEngine__NotEnoughCollateral();
    error DSCEngine__HealthyPosition();
    error DSCEngine__InsufficientDSCBalance();
    

    /**
     * @notice The minimum collateralization ratio required (150%)
     * @dev Stored as a fixed-point number with 18 decimal places (1.5e18)
     */
    uint256 public constant MIN_COLLATERAL_RATIO = 1.5e18;

    OracleReader public oracleReader;
    DSCStablecoin public dsc;

    mapping(address => uint256) public addressToDeposit;
    mapping(address => uint256) public addressToMinted;

    /**
     * @notice Initializes the DSC engine with the oracle contract
     * @dev Deploys a new DSCStablecoin contract and sets up initial contract references
     * @param _oracleReader The address of the oracle reader contract for price feeds
     */
    constructor(address _oracleReader) {
        DSCStablecoin decentralizedStableCoin = new DSCStablecoin(address(this));
        dsc = decentralizedStableCoin;
        oracleReader = OracleReader(_oracleReader);
    }

    /**
     * @notice Allows users to deposit ETH as collateral
     * @dev Updates the user's deposit balance with the received ETH
     */
    function deposit() public payable {
        if(msg.value == 0) revert DSCEngine__DepositFailed();
        addressToDeposit[msg.sender] += msg.value;
    }

    /**
     * @notice Allows users to burn their DSC tokens
     * @dev Reduces the user's minted DSC balance and burns the tokens
     * @param amount The amount of DSC to burn (in wei)
     */
    function burn(uint256 amount) public {
        addressToMinted[msg.sender] -= amount;
        dsc.burn(msg.sender, amount);
    }

    /**
     * @notice Allows users to mint new DSC tokens against their ETH collateral
     * @dev Checks the collateralization ratio before minting
     * @param amount The amount of DSC to mint (in wei)
     */
    function mint(uint256 amount) public {
        addressToMinted[msg.sender] += amount;

        if (collatRatio(msg.sender) < MIN_COLLATERAL_RATIO) {
            revert DSCEngine__NotEnoughCollateral();
        }

        dsc.mint(msg.sender, amount);
    }

    /**
     * @notice Allows users to withdraw their ETH collateral
     * @dev Checks if the withdrawal would maintain the minimum collateral ratio
     * @param amount The amount of ETH to withdraw (in wei)
     */
    function withdraw(uint256 amount) public {
        addressToDeposit[msg.sender] -= amount;

        if (collatRatio(msg.sender) < MIN_COLLATERAL_RATIO) {
            revert DSCEngine__NotEnoughCollateral();
        }

        (bool success, ) = msg.sender.call{value: amount}("");
        if (!success) revert DSCEngine__TransferFailed();
    }

    /**
     * @notice Allows anyone to liquidate an undercollateralized position
     * @dev The liquidator must have enough DSC to repay the user's debt
     * @param user The address of the user whose position is being liquidated
     * @custom:throws DSCEngine__HealthyPosition if the position is not undercollateralized
     * @custom:throws DSCEngine__InsufficientDSCBalance if liquidator doesn't have enough DSC
     * @custom:throws DSCEngine__TransferFailed if the ETH transfer to liquidator fails
     */
    function liquidate(address user) public {
        if (collatRatio(user) >= MIN_COLLATERAL_RATIO) {
            revert DSCEngine__HealthyPosition();
        }
        
        uint256 userDeposit = addressToDeposit[user];
        uint256 userDebt = addressToMinted[user];
        
        // Check if liquidator has enough DSC tokens
        if (dsc.balanceOf(msg.sender) < userDebt) {
            revert DSCEngine__InsufficientDSCBalance();
        }
        
        // Burn the liquidator's DSC to repay the user's debt
        dsc.burn(msg.sender, userDebt);
        
        // Transfer all collateral to liquidator
        (bool success, ) = msg.sender.call{value: userDeposit}("");
        if (!success) revert DSCEngine__TransferFailed();
        
        // Clear the user's position
        addressToDeposit[user] = 0;
        addressToMinted[user] = 0;
    }

    /**
     * @notice Calculates the collateralization ratio for a user
     * @dev Returns max uint256 if user has no minted DSC
     * @param user The address of the user to check
     * @return The collateralization ratio in fixed-point format with 18 decimals
     */
    function collatRatio(address user) public view returns (uint256) {
        uint256 minted = addressToMinted[user];
        if (minted == 0) {
            return type(uint256).max;
        } else {
            // ETH amount * ETH/USD price = USD value
            // Both ETH amount and price are in 18 decimals
            uint256 totalValue = (addressToDeposit[user] * getLatestAnswer()) / 1e18;
            return (totalValue * 1e18) / minted;
        }
    }

    /**
     * @notice Gets the latest ETH/USD price from the oracle
     * @dev Reads from the Chronicle oracle and returns the current value
     * @return The current ETH/USD price with 8 decimal places
     */
    function getLatestAnswer() public view returns (uint256) {
        (uint256 val,) = oracleReader.read();
        return val;
    }
}
