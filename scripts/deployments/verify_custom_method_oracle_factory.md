# CustomMethodOracleFactory verification

Resume verification commands for when [scripts/deployments/deploy_custom_method_oracle_factory.sh](deploy_custom_method_oracle_factory.sh) sent the transaction and `--verify` failed.

Run from the repository root with `.env` loaded:

```bash
set -a && source .env && set +a
```

Each section restores that chain's broadcast first. A later deploy of the same Foundry script overwrites `run-latest.json`, so without `cp` `--resume` would verify a different chain.

These commands only verify. Do not run them if the deploy transaction never landed on chain.

The factory constructor deploys `CustomMethodOracle`. Forge verifies both contracts from this broadcast.

## Arbitrum (42161)

### CustomMethodOracleFactory

```bash
cp silo-oracles/broadcast/custom-method-oracle-factory-runs/42161/CustomMethodOracleFactory.json \
  silo-oracles/broadcast/CustomMethodOracleFactoryDeploy.s.sol/42161/run-latest.json

FOUNDRY_PROFILE=oracles \
  forge script silo-oracles/deploy/custom-method/CustomMethodOracleFactoryDeploy.s.sol:CustomMethodOracleFactoryDeploy \
  --ffi \
  --rpc-url "$RPC_ARBITRUM" \
  --verify \
  --verifier-url "$VERIFIER_URL_ARBISCAN" \
  --private-key "$PRIVATE_KEY" \
  --resume
```

## Pharos (1672)

### CustomMethodOracleFactory

```bash
cp silo-oracles/broadcast/custom-method-oracle-factory-runs/1672/CustomMethodOracleFactory.json \
  silo-oracles/broadcast/CustomMethodOracleFactoryDeploy.s.sol/1672/run-latest.json

FOUNDRY_PROFILE=oracles \
  forge script silo-oracles/deploy/custom-method/CustomMethodOracleFactoryDeploy.s.sol:CustomMethodOracleFactoryDeploy \
  --ffi \
  --rpc-url "$RPC_PHAROS" \
  --verify \
  --verifier blockscout \
  --verifier-url "$VERIFIER_URL_PHAROS" \
  --slow \
  --private-key "$PRIVATE_KEY" \
  --resume
```

## Injective (1776)

`VERIFIER_URL_INJECTIVE` in `.env` points at `blockscout-api.injective.network`, whose certificate does not match that host. Use `https://blockscout.injective.network/api/`.

### CustomMethodOracleFactory

```bash
cp silo-oracles/broadcast/custom-method-oracle-factory-runs/1776/CustomMethodOracleFactory.json \
  silo-oracles/broadcast/CustomMethodOracleFactoryDeploy.s.sol/1776/run-latest.json

FOUNDRY_PROFILE=oracles \
  forge script silo-oracles/deploy/custom-method/CustomMethodOracleFactoryDeploy.s.sol:CustomMethodOracleFactoryDeploy \
  --ffi \
  --rpc-url "$RPC_INJECTIVE" \
  --verify \
  --verifier blockscout \
  --verifier-url "https://blockscout.injective.network/api/" \
  --private-key "$PRIVATE_KEY" \
  --resume
```

## MegaETH (4326)

### CustomMethodOracleFactory

```bash
cp silo-oracles/broadcast/custom-method-oracle-factory-runs/4326/CustomMethodOracleFactory.json \
  silo-oracles/broadcast/CustomMethodOracleFactoryDeploy.s.sol/4326/run-latest.json

FOUNDRY_PROFILE=oracles \
  forge script silo-oracles/deploy/custom-method/CustomMethodOracleFactoryDeploy.s.sol:CustomMethodOracleFactoryDeploy \
  --ffi \
  --rpc-url "$RPC_MEGAETH" \
  --verify \
  --chain 4326 \
  --verifier custom \
  --verifier-url "${VERIFIER_URL_MEGAETH:-https://api.etherscan.io/v2/api?chainid=4326}" \
  --etherscan-api-key "$ETHERSCAN_API_KEY" \
  --private-key "$PRIVATE_KEY" \
  --resume
```

## Mantle (5000)

### CustomMethodOracleFactory

```bash
cp silo-oracles/broadcast/custom-method-oracle-factory-runs/5000/CustomMethodOracleFactory.json \
  silo-oracles/broadcast/CustomMethodOracleFactoryDeploy.s.sol/5000/run-latest.json

FOUNDRY_PROFILE=oracles \
  forge script silo-oracles/deploy/custom-method/CustomMethodOracleFactoryDeploy.s.sol:CustomMethodOracleFactoryDeploy \
  --ffi \
  --rpc-url "$RPC_MANTLE" \
  --verify \
  --chain 5000 \
  --verifier custom \
  --verifier-url "${VERIFIER_URL_MANTLE:-https://api.etherscan.io/v2/api?chainid=5000}" \
  --etherscan-api-key "$ETHERSCAN_API_KEY" \
  --private-key "$PRIVATE_KEY" \
  --resume
```

## XDC (50)

XDCScan is an Etherscan explorer, but Foundry 1.4.4 has no built-in URL for chain id 50. `--verifier etherscan` fails with `No known Etherscan API URL for chain 50`. Use `--verifier custom` and `https://api.etherscan.io/v2/api?chainid=50` (`VERIFIER_URL_XDC`). Keep `--legacy`, because the XDC chain requires it.

### CustomMethodOracleFactory

```bash
cp silo-oracles/broadcast/custom-method-oracle-factory-runs/50/CustomMethodOracleFactory.json \
  silo-oracles/broadcast/CustomMethodOracleFactoryDeploy.s.sol/50/run-latest.json

FOUNDRY_PROFILE=oracles \
  forge script silo-oracles/deploy/custom-method/CustomMethodOracleFactoryDeploy.s.sol:CustomMethodOracleFactoryDeploy \
  --ffi \
  --rpc-url "$RPC_XDC" \
  --verify \
  --legacy \
  --chain 50 \
  --verifier custom \
  --verifier-url "${VERIFIER_URL_XDC:-https://api.etherscan.io/v2/api?chainid=50}" \
  --etherscan-api-key "$ETHERSCAN_API_KEY" \
  --private-key "$PRIVATE_KEY" \
  --resume
```
