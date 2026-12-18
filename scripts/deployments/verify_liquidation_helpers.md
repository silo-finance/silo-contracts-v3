# Liquidation Helper verification

Resume verification commands for when [scripts/deployments/deploy_liquidation_helpers.sh](deploy_liquidation_helpers.sh) sent the transaction and `--verify` failed.

Run from the repository root with `.env` loaded:

```bash
set -a && source .env && set +a
```

Each section restores that contract's broadcast first. A later deploy of the same Foundry script overwrites `run-latest.json`, so without `cp` `--resume` would verify a different contract.

These commands only verify. Do not run them if the deploy transaction never landed on chain.

Tower registration is a separate step. `TowerRegistration` does not cover `LCX` or `LI_FI` yet.

## Arbitrum (42161)

### LiquidationHelper 1INCH

```bash
cp silo-core/broadcast/liquidation-helper-runs/42161/LiquidationHelper_1INCH.json \
  silo-core/broadcast/LiquidationHelperDeploy.s.sol/42161/run-latest.json

FOUNDRY_PROFILE=core AGGREGATOR=1INCH \
  forge script silo-core/deploy/LiquidationHelperDeploy.s.sol:LiquidationHelperDeploy \
  --ffi \
  --rpc-url "$RPC_ARBITRUM" \
  --verify \
  --verifier-url "$VERIFIER_URL_ARBISCAN" \
  --private-key "$PRIVATE_KEY" \
  --resume
```

### LiquidationHelper ENSO

```bash
cp silo-core/broadcast/liquidation-helper-runs/42161/LiquidationHelper_ENSO.json \
  silo-core/broadcast/LiquidationHelperDeploy.s.sol/42161/run-latest.json

FOUNDRY_PROFILE=core AGGREGATOR=ENSO \
  forge script silo-core/deploy/LiquidationHelperDeploy.s.sol:LiquidationHelperDeploy \
  --ffi \
  --rpc-url "$RPC_ARBITRUM" \
  --verify \
  --verifier-url "$VERIFIER_URL_ARBISCAN" \
  --private-key "$PRIVATE_KEY" \
  --resume
```

### LiquidationHelper ODOS

```bash
cp silo-core/broadcast/liquidation-helper-runs/42161/LiquidationHelper_ODOS.json \
  silo-core/broadcast/LiquidationHelperDeploy.s.sol/42161/run-latest.json

FOUNDRY_PROFILE=core AGGREGATOR=ODOS \
  forge script silo-core/deploy/LiquidationHelperDeploy.s.sol:LiquidationHelperDeploy \
  --ffi \
  --rpc-url "$RPC_ARBITRUM" \
  --verify \
  --verifier-url "$VERIFIER_URL_ARBISCAN" \
  --private-key "$PRIVATE_KEY" \
  --resume
```

### LiquidationHelper LCX

```bash
cp silo-core/broadcast/liquidation-helper-runs/42161/LiquidationHelper_LCX.json \
  silo-core/broadcast/LiquidationHelperDeploy.s.sol/42161/run-latest.json

FOUNDRY_PROFILE=core AGGREGATOR=LCX \
  forge script silo-core/deploy/LiquidationHelperDeploy.s.sol:LiquidationHelperDeploy \
  --ffi \
  --rpc-url "$RPC_ARBITRUM" \
  --verify \
  --verifier-url "$VERIFIER_URL_ARBISCAN" \
  --private-key "$PRIVATE_KEY" \
  --resume
```

### ManualLiquidationHelper

```bash
cp silo-core/broadcast/liquidation-helper-runs/42161/ManualLiquidationHelper.json \
  silo-core/broadcast/ManualLiquidationHelperDeploy.s.sol/42161/run-latest.json

FOUNDRY_PROFILE=core \
  forge script silo-core/deploy/ManualLiquidationHelperDeploy.s.sol:ManualLiquidationHelperDeploy \
  --ffi \
  --rpc-url "$RPC_ARBITRUM" \
  --verify \
  --verifier-url "$VERIFIER_URL_ARBISCAN" \
  --private-key "$PRIVATE_KEY" \
  --resume
```

## Sonic (146)

### LiquidationHelper 1INCH

```bash
cp silo-core/broadcast/liquidation-helper-runs/146/LiquidationHelper_1INCH.json \
  silo-core/broadcast/LiquidationHelperDeploy.s.sol/146/run-latest.json

FOUNDRY_PROFILE=core AGGREGATOR=1INCH \
  forge script silo-core/deploy/LiquidationHelperDeploy.s.sol:LiquidationHelperDeploy \
  --ffi \
  --rpc-url "$RPC_SONIC" \
  --verify \
  --verifier-url "$VERIFIER_URL_SONIC" \
  --etherscan-api-key "$VERIFIER_API_KEY_SONIC" \
  --private-key "$PRIVATE_KEY" \
  --resume
```

### LiquidationHelper ENSO

```bash
cp silo-core/broadcast/liquidation-helper-runs/146/LiquidationHelper_ENSO.json \
  silo-core/broadcast/LiquidationHelperDeploy.s.sol/146/run-latest.json

FOUNDRY_PROFILE=core AGGREGATOR=ENSO \
  forge script silo-core/deploy/LiquidationHelperDeploy.s.sol:LiquidationHelperDeploy \
  --ffi \
  --rpc-url "$RPC_SONIC" \
  --verify \
  --verifier-url "$VERIFIER_URL_SONIC" \
  --etherscan-api-key "$VERIFIER_API_KEY_SONIC" \
  --private-key "$PRIVATE_KEY" \
  --resume
```

### LiquidationHelper ODOS

```bash
cp silo-core/broadcast/liquidation-helper-runs/146/LiquidationHelper_ODOS.json \
  silo-core/broadcast/LiquidationHelperDeploy.s.sol/146/run-latest.json

FOUNDRY_PROFILE=core AGGREGATOR=ODOS \
  forge script silo-core/deploy/LiquidationHelperDeploy.s.sol:LiquidationHelperDeploy \
  --ffi \
  --rpc-url "$RPC_SONIC" \
  --verify \
  --verifier-url "$VERIFIER_URL_SONIC" \
  --etherscan-api-key "$VERIFIER_API_KEY_SONIC" \
  --private-key "$PRIVATE_KEY" \
  --resume
```

### LiquidationHelper LCX

```bash
cp silo-core/broadcast/liquidation-helper-runs/146/LiquidationHelper_LCX.json \
  silo-core/broadcast/LiquidationHelperDeploy.s.sol/146/run-latest.json

FOUNDRY_PROFILE=core AGGREGATOR=LCX \
  forge script silo-core/deploy/LiquidationHelperDeploy.s.sol:LiquidationHelperDeploy \
  --ffi \
  --rpc-url "$RPC_SONIC" \
  --verify \
  --verifier-url "$VERIFIER_URL_SONIC" \
  --etherscan-api-key "$VERIFIER_API_KEY_SONIC" \
  --private-key "$PRIVATE_KEY" \
  --resume
```

### ManualLiquidationHelper

```bash
cp silo-core/broadcast/liquidation-helper-runs/146/ManualLiquidationHelper.json \
  silo-core/broadcast/ManualLiquidationHelperDeploy.s.sol/146/run-latest.json

FOUNDRY_PROFILE=core \
  forge script silo-core/deploy/ManualLiquidationHelperDeploy.s.sol:ManualLiquidationHelperDeploy \
  --ffi \
  --rpc-url "$RPC_SONIC" \
  --verify \
  --verifier-url "$VERIFIER_URL_SONIC" \
  --etherscan-api-key "$VERIFIER_API_KEY_SONIC" \
  --private-key "$PRIVATE_KEY" \
  --resume
```

## Pharos (1672)

Faros in this repo is Pharos (`RPC_PHAROS`).

### LiquidationHelper LCX

```bash
cp silo-core/broadcast/liquidation-helper-runs/1672/LiquidationHelper_LCX.json \
  silo-core/broadcast/LiquidationHelperDeploy.s.sol/1672/run-latest.json

FOUNDRY_PROFILE=core AGGREGATOR=LCX \
  forge script silo-core/deploy/LiquidationHelperDeploy.s.sol:LiquidationHelperDeploy \
  --ffi \
  --rpc-url "$RPC_PHAROS" \
  --verify \
  --verifier blockscout \
  --verifier-url "$VERIFIER_URL_PHAROS" \
  --slow \
  --private-key "$PRIVATE_KEY" \
  --resume
```

### ManualLiquidationHelper

```bash
cp silo-core/broadcast/liquidation-helper-runs/1672/ManualLiquidationHelper.json \
  silo-core/broadcast/ManualLiquidationHelperDeploy.s.sol/1672/run-latest.json

FOUNDRY_PROFILE=core \
  forge script silo-core/deploy/ManualLiquidationHelperDeploy.s.sol:ManualLiquidationHelperDeploy \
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

ManualLiquidationHelper only. LCX is not deployed on Injective.

When `VERIFIER_URL_INJECTIVE` is unset, use the URL from `foundry.toml`: `https://blockscout-api.injective.network/api`.

### ManualLiquidationHelper

```bash
cp silo-core/broadcast/liquidation-helper-runs/1776/ManualLiquidationHelper.json \
  silo-core/broadcast/ManualLiquidationHelperDeploy.s.sol/1776/run-latest.json

FOUNDRY_PROFILE=core \
  forge script silo-core/deploy/ManualLiquidationHelperDeploy.s.sol:ManualLiquidationHelperDeploy \
  --ffi \
  --rpc-url "$RPC_INJECTIVE" \
  --verify \
  --verifier blockscout \
  --verifier-url "${VERIFIER_URL_INJECTIVE:-https://blockscout-api.injective.network/api}" \
  --private-key "$PRIVATE_KEY" \
  --resume
```

## Avalanche (43114)

`foundry.toml` has two entries for chain id 43114, so the verifier is set explicitly (Snowscan / Blockscout).

### LiquidationHelper 1INCH

```bash
cp silo-core/broadcast/liquidation-helper-runs/43114/LiquidationHelper_1INCH.json \
  silo-core/broadcast/LiquidationHelperDeploy.s.sol/43114/run-latest.json

FOUNDRY_PROFILE=core AGGREGATOR=1INCH \
  forge script silo-core/deploy/LiquidationHelperDeploy.s.sol:LiquidationHelperDeploy \
  --ffi \
  --rpc-url "$RPC_AVALANCHE" \
  --verify \
  --verifier blockscout \
  --verifier-url "$VERIFIER_URL_SNOWSCAN" \
  --private-key "$PRIVATE_KEY" \
  --resume
```

### LiquidationHelper ENSO

```bash
cp silo-core/broadcast/liquidation-helper-runs/43114/LiquidationHelper_ENSO.json \
  silo-core/broadcast/LiquidationHelperDeploy.s.sol/43114/run-latest.json

FOUNDRY_PROFILE=core AGGREGATOR=ENSO \
  forge script silo-core/deploy/LiquidationHelperDeploy.s.sol:LiquidationHelperDeploy \
  --ffi \
  --rpc-url "$RPC_AVALANCHE" \
  --verify \
  --verifier blockscout \
  --verifier-url "$VERIFIER_URL_SNOWSCAN" \
  --private-key "$PRIVATE_KEY" \
  --resume
```

### LiquidationHelper ODOS

```bash
cp silo-core/broadcast/liquidation-helper-runs/43114/LiquidationHelper_ODOS.json \
  silo-core/broadcast/LiquidationHelperDeploy.s.sol/43114/run-latest.json

FOUNDRY_PROFILE=core AGGREGATOR=ODOS \
  forge script silo-core/deploy/LiquidationHelperDeploy.s.sol:LiquidationHelperDeploy \
  --ffi \
  --rpc-url "$RPC_AVALANCHE" \
  --verify \
  --verifier blockscout \
  --verifier-url "$VERIFIER_URL_SNOWSCAN" \
  --private-key "$PRIVATE_KEY" \
  --resume
```

### LiquidationHelper LCX

```bash
cp silo-core/broadcast/liquidation-helper-runs/43114/LiquidationHelper_LCX.json \
  silo-core/broadcast/LiquidationHelperDeploy.s.sol/43114/run-latest.json

FOUNDRY_PROFILE=core AGGREGATOR=LCX \
  forge script silo-core/deploy/LiquidationHelperDeploy.s.sol:LiquidationHelperDeploy \
  --ffi \
  --rpc-url "$RPC_AVALANCHE" \
  --verify \
  --verifier blockscout \
  --verifier-url "$VERIFIER_URL_SNOWSCAN" \
  --private-key "$PRIVATE_KEY" \
  --resume
```

### ManualLiquidationHelper

```bash
cp silo-core/broadcast/liquidation-helper-runs/43114/ManualLiquidationHelper.json \
  silo-core/broadcast/ManualLiquidationHelperDeploy.s.sol/43114/run-latest.json

FOUNDRY_PROFILE=core \
  forge script silo-core/deploy/ManualLiquidationHelperDeploy.s.sol:ManualLiquidationHelperDeploy \
  --ffi \
  --rpc-url "$RPC_AVALANCHE" \
  --verify \
  --verifier blockscout \
  --verifier-url "$VERIFIER_URL_SNOWSCAN" \
  --private-key "$PRIVATE_KEY" \
  --resume
```

## XDC (50)

XDCScan is an Etherscan explorer, but Foundry 1.4.4 has no built-in URL for chain id 50. `--verifier etherscan` fails with `No known Etherscan API URL for chain 50`. Use `--verifier custom` and `https://api.etherscan.io/v2/api?chainid=50` (`VERIFIER_URL_XDC`). Keep `--legacy`, because the XDC chain requires it.

### LiquidationHelper LI_FI

```bash
cp silo-core/broadcast/liquidation-helper-runs/50/LiquidationHelper_LI_FI.json \
  silo-core/broadcast/LiquidationHelperDeploy.s.sol/50/run-latest.json

FOUNDRY_PROFILE=core AGGREGATOR=LI_FI \
  forge script silo-core/deploy/LiquidationHelperDeploy.s.sol:LiquidationHelperDeploy \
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

### LiquidationHelper LCX

```bash
cp silo-core/broadcast/liquidation-helper-runs/50/LiquidationHelper_LCX.json \
  silo-core/broadcast/LiquidationHelperDeploy.s.sol/50/run-latest.json

FOUNDRY_PROFILE=core AGGREGATOR=LCX \
  forge script silo-core/deploy/LiquidationHelperDeploy.s.sol:LiquidationHelperDeploy \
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

### ManualLiquidationHelper

```bash
cp silo-core/broadcast/liquidation-helper-runs/50/ManualLiquidationHelper.json \
  silo-core/broadcast/ManualLiquidationHelperDeploy.s.sol/50/run-latest.json

FOUNDRY_PROFILE=core \
  forge script silo-core/deploy/ManualLiquidationHelperDeploy.s.sol:ManualLiquidationHelperDeploy \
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

## Ethereum (1)

### LiquidationHelper 1INCH

```bash
cp silo-core/broadcast/liquidation-helper-runs/1/LiquidationHelper_1INCH.json \
  silo-core/broadcast/LiquidationHelperDeploy.s.sol/1/run-latest.json

FOUNDRY_PROFILE=core AGGREGATOR=1INCH \
  forge script silo-core/deploy/LiquidationHelperDeploy.s.sol:LiquidationHelperDeploy \
  --ffi \
  --rpc-url "$RPC_MAINNET" \
  --verify \
  --verifier-url "$VERIFIER_URL_MAINNET" \
  --private-key "$PRIVATE_KEY" \
  --resume
```

### LiquidationHelper ENSO

```bash
cp silo-core/broadcast/liquidation-helper-runs/1/LiquidationHelper_ENSO.json \
  silo-core/broadcast/LiquidationHelperDeploy.s.sol/1/run-latest.json

FOUNDRY_PROFILE=core AGGREGATOR=ENSO \
  forge script silo-core/deploy/LiquidationHelperDeploy.s.sol:LiquidationHelperDeploy \
  --ffi \
  --rpc-url "$RPC_MAINNET" \
  --verify \
  --verifier-url "$VERIFIER_URL_MAINNET" \
  --private-key "$PRIVATE_KEY" \
  --resume
```

### LiquidationHelper ODOS

```bash
cp silo-core/broadcast/liquidation-helper-runs/1/LiquidationHelper_ODOS.json \
  silo-core/broadcast/LiquidationHelperDeploy.s.sol/1/run-latest.json

FOUNDRY_PROFILE=core AGGREGATOR=ODOS \
  forge script silo-core/deploy/LiquidationHelperDeploy.s.sol:LiquidationHelperDeploy \
  --ffi \
  --rpc-url "$RPC_MAINNET" \
  --verify \
  --verifier-url "$VERIFIER_URL_MAINNET" \
  --private-key "$PRIVATE_KEY" \
  --resume
```

### LiquidationHelper LCX

```bash
cp silo-core/broadcast/liquidation-helper-runs/1/LiquidationHelper_LCX.json \
  silo-core/broadcast/LiquidationHelperDeploy.s.sol/1/run-latest.json

FOUNDRY_PROFILE=core AGGREGATOR=LCX \
  forge script silo-core/deploy/LiquidationHelperDeploy.s.sol:LiquidationHelperDeploy \
  --ffi \
  --rpc-url "$RPC_MAINNET" \
  --verify \
  --verifier-url "$VERIFIER_URL_MAINNET" \
  --private-key "$PRIVATE_KEY" \
  --resume
```

### ManualLiquidationHelper

```bash
cp silo-core/broadcast/liquidation-helper-runs/1/ManualLiquidationHelper.json \
  silo-core/broadcast/ManualLiquidationHelperDeploy.s.sol/1/run-latest.json

FOUNDRY_PROFILE=core \
  forge script silo-core/deploy/ManualLiquidationHelperDeploy.s.sol:ManualLiquidationHelperDeploy \
  --ffi \
  --rpc-url "$RPC_MAINNET" \
  --verify \
  --verifier-url "$VERIFIER_URL_MAINNET" \
  --private-key "$PRIVATE_KEY" \
  --resume
```
