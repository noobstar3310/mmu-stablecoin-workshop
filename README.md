# Building a Decentralized Stablecoin Protocol

This workshop guides you through building a decentralized stablecoin (DSC) protocol that uses ETH as collateral. The stablecoin maintains its 1:1 USD peg through overcollateralization and liquidation mechanisms.

## Protocol Overview

Our stablecoin system consists of two main contracts:
1. `DSCStablecoin.sol` - The ERC20 stablecoin token
2. `DSCEngine.sol` - The core logic handling deposits, minting, and liquidations

## Key Features
- Uses native ETH as collateral (no WETH wrapper needed)
- Maintains 150% minimum collateralization ratio
- Integrates with Chronicle oracle for ETH/USD price feeds
- Includes liquidation mechanism for undercollateralized positions

## Step-by-Step Build Guide

### Step 1: Setting Up the Stablecoin Contract
```solidity
contract DSCStablecoin is ERC20("DSCStablecoin", "DSC") {
    address public DSC_ENGINE;
    
    constructor(address _DSC_ENGINE) {
        DSC_ENGINE = _DSC_ENGINE;
    }
}
```
- Basic ERC20 token
- Only the engine can mint/burn tokens
- Controlled by DSCEngine contract

### Step 2: Building the Engine - Core Components
```solidity
contract DSCEngine {
    uint256 public constant MIN_COLLATERAL_RATIO = 1.5e18;  // 150%
    
    mapping(address => uint256) public addressToDeposit;    // ETH deposits
    mapping(address => uint256) public addressToMinted;     // DSC minted
}
```

### Step 3: Implementing Deposit and Mint Functions
```solidity
// Users deposit ETH
function deposit() public payable {
    if(msg.value == 0) revert DSCEngine__DepositFailed();
    addressToDeposit[msg.sender] += msg.value;
}

// Users mint DSC against their collateral
function mint(uint256 amount) public {
    addressToMinted[msg.sender] += amount;
    if (collatRatio(msg.sender) < MIN_COLLATERAL_RATIO) {
        revert DSCEngine__NotEnoughCollateral();
    }
    dsc.mint(msg.sender, amount);
}
```

### Step 4: Collateral Ratio Calculation
```solidity
function collatRatio(address user) public view returns (uint256) {
    uint256 minted = addressToMinted[user];
    if (minted == 0) return type(uint256).max;
    
    // ETH amount * ETH/USD price = USD value
    uint256 totalValue = (addressToDeposit[user] * getLatestAnswer()) / 1e18;
    return (totalValue * 1e18) / minted;
}
```

### Step 5: Implementing Liquidation Mechanism
```solidity
function liquidate(address user) public {
    // Check if position is undercollateralized
    if (collatRatio(user) >= MIN_COLLATERAL_RATIO) {
        revert DSCEngine__HealthyPosition();
    }
    
    uint256 userDeposit = addressToDeposit[user];
    uint256 userDebt = addressToMinted[user];
    
    // Verify liquidator has enough DSC
    if (dsc.balanceOf(msg.sender) < userDebt) {
        revert DSCEngine__InsufficientDSCBalance();
    }
    
    // Execute liquidation
    dsc.burn(msg.sender, userDebt);
    (bool success, ) = msg.sender.call{value: userDeposit}("");
    if (!success) revert DSCEngine__TransferFailed();
    
    // Clear position
    addressToDeposit[user] = 0;
    addressToMinted[user] = 0;
}
```

## Understanding the Protocol

### Minting Process
1. User deposits ETH as collateral
2. System calculates maximum DSC that can be minted (based on 150% ratio)
3. User mints DSC tokens within their limit

Example:
```
User deposits 1 ETH @ $2000
Maximum DSC = (2000 * 100) / 150 = 1333.33 DSC
```

### Liquidation Process
1. ETH price drops, making a position undercollateralized
2. Anyone can liquidate if collateral ratio < 150%
3. Liquidator pays the user's DSC debt
4. Liquidator receives all collateral as reward

Example:
```
Initial: 1 ETH ($2000) collateral, 1000 DSC debt
ETH drops to $1400
New ratio = 140% (below 150%)
Position can be liquidated
```

## Testing the Protocol

### Test Case 1: Minting DSC
```solidity
// Deposit 1 ETH
deposit{value: 1 ether}()

// Mint 1000 DSC (assuming ETH = $2000)
mint(1000e18)  // Using 18 decimals
```

### Test Case 2: Liquidation
```solidity
// Setup: User deposits and mints
deposit{value: 1 ether}()
mint(1000e18)

// Price drops to $1400
// Liquidator needs 1000 DSC
liquidate(userAddress)
```

## Common Issues & Solutions

1. **Decimal Handling**
   - ETH amounts use 18 decimals
   - Oracle prices use 18 decimals
   - DSC uses 18 decimals
   - Always use proper scaling

2. **Price Updates**
   - Oracle provides real-time ETH/USD prices
   - Used for all collateral calculations
   - Critical for liquidation checks

3. **Gas Optimization**
   - Using native ETH saves gas (no WETH)
   - Efficient state updates
   - Minimal external calls

## Security Considerations

1. **Collateral Safety**
   - All ETH held by contract
   - Only withdrawable with sufficient ratio
   - Protected withdrawal function

2. **Access Control**
   - Only engine can mint/burn DSC
   - Public liquidation function
   - Protected state modifications

3. **Oracle Dependency**
   - Relies on Chronicle oracle
   - Price feed crucial for system
   - Consider oracle fallbacks

## Next Steps & Improvements

1. **Partial Liquidations**
   - Allow partial position liquidations
   - More flexible for users
   - Better capital efficiency

2. **Liquidation Incentives**
   - Add liquidation bonus
   - Return excess collateral
   - More fair to users

3. **Price Feed Redundancy**
   - Multiple oracle support
   - Fallback mechanisms
   - Price deviation checks

## Workshop Exercises

1. Implement partial liquidations
2. Add liquidation bonus calculation
3. Implement multi-oracle support
4. Add emergency pause mechanism
5. Create frontend interface

## Support

For questions or issues:
- Open a GitHub issue
- Join our Discord community
- Check the documentation