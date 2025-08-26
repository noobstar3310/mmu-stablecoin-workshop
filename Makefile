-include .env

test:; forge test

build:; forge build

install-chronicle-std:; forge install chronicleprotocol/chronicle-std@v2

snapshot:; forge snapshot

coverage:; forge coverage --report lcov

clean:; forge clean

NETWORK_ARGS := --rpc-url http://localhost:8545 --private-key $(DEV_WALLET_PRIVATE_KEY) --broadcast

ifeq ($(findstring --network sepolia,$(ARGS)),--network sepolia)
	NETWORK_ARGS := --rpc-url $(SEPOLIA_RPC_URL) --private-key $(DEV_WALLET_PRIVATE_KEY) --broadcast --verify --etherscan-api-key $(ETHERSCAN_API_KEY) -vvvv
endif

deploy-getWethUsd:
	forge script script/DeployGetWethUsd.s.sol:DeployGetWethUsd --rpc-url $(SEPOLIA_RPC_URL) --private-key $(DEV_WALLET_PRIVATE_KEY) --broadcast --verify --etherscan-api-key $(ETHERSCAN_API_KEY)

deploy-getWethUsd-with-script:
	@forge script script/DeployGetWethUsd.s.sol:DeployGetWethUsd $(NETWORK_ARGS)

deploy-oracle-reader:
	forge create src/GetWethUsd.sol:OracleReader --rpc-url $(SEPOLIA_RPC_URL) --private-key $(DEV_WALLET_PRIVATE_KEY) --broadcast --verify --etherscan-api-key $(ETHERSCAN_API_KEY)