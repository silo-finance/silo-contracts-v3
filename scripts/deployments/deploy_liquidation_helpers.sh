#!/usr/bin/env bash
#
# Deploy LiquidationHelper (per aggregator) and ManualLiquidationHelper.
#
# Order is cheapest gas first. On the first non-zero exit the script stops.
# Comment out the calls that already succeeded, then run this script again.
#
# Resume verification commands (if broadcast succeeded and verify failed):
#   scripts/deployments/verify_liquidation_helpers.md
#
# Usage, from the repo root:
#   ./scripts/deployments/deploy_liquidation_helpers.sh
#
# Loads .env when that file exists. Requires PRIVATE_KEY and the RPC variable
# of the chain that is about to run.
#
# Skipped on purpose:
#   - aggregator 0x: no router address and no existing helper on these chains
#   - LCX on Injective
#   - 1INCH / ENSO / ODOS where that helper was never deployed
#   - LI_FI everywhere except XDC
#
# XDC: foundry.toml says the [etherscan] xdc entry can break the broadcast.
# If this script fails before a transaction is sent, comment that line out,
# deploy, then restore it for verification.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck disable=SC1091
source "$SCRIPT_DIR/common.sh"
deployments_init

BROADCAST_DIR="silo-core/broadcast"
ARCHIVE_ROOT="silo-core/broadcast/liquidation-helper-runs"
RESUME_DOC="scripts/deployments/verify_liquidation_helpers.md"

LIQUIDATION_SCRIPT="silo-core/deploy/LiquidationHelperDeploy.s.sol"
LIQUIDATION_CONTRACT="LiquidationHelperDeploy"
MANUAL_SCRIPT="silo-core/deploy/ManualLiquidationHelperDeploy.s.sol"
MANUAL_CONTRACT="ManualLiquidationHelperDeploy"

deploy_liquidation() {
    local title="$1"
    local chain_id="$2"
    local rpc_var="$3"
    local archive_name="$4"
    local aggregator="$5"
    deploy_broadcast "$title" core "$LIQUIDATION_SCRIPT" "$LIQUIDATION_CONTRACT" \
        "$chain_id" "$rpc_var" "$archive_name" "$aggregator"
}

deploy_manual() {
    local title="$1"
    local chain_id="$2"
    local rpc_var="$3"
    deploy_broadcast "$title" core "$MANUAL_SCRIPT" "$MANUAL_CONTRACT" \
        "$chain_id" "$rpc_var" "ManualLiquidationHelper"
}

echo "Deploying liquidation helpers. The script stops at the first error."

# -----------------------------------------------------------------------------
# Arbitrum (42161)
# -----------------------------------------------------------------------------

# deploy_liquidation "Arbitrum (42161) / LiquidationHelper 1INCH" 42161 RPC_ARBITRUM LiquidationHelper_1INCH 1INCH
# deploy_liquidation "Arbitrum (42161) / LiquidationHelper ENSO" 42161 RPC_ARBITRUM LiquidationHelper_ENSO ENSO
# deploy_liquidation "Arbitrum (42161) / LiquidationHelper ODOS" 42161 RPC_ARBITRUM LiquidationHelper_ODOS ODOS
# deploy_liquidation "Arbitrum (42161) / LiquidationHelper LCX" 42161 RPC_ARBITRUM LiquidationHelper_LCX LCX
# deploy_manual "Arbitrum (42161) / ManualLiquidationHelper" 42161 RPC_ARBITRUM

# -----------------------------------------------------------------------------
# Sonic (146)
# -----------------------------------------------------------------------------

# deploy_liquidation "Sonic (146) / LiquidationHelper 1INCH" 146 RPC_SONIC LiquidationHelper_1INCH 1INCH
# deploy_liquidation "Sonic (146) / LiquidationHelper ENSO" 146 RPC_SONIC LiquidationHelper_ENSO ENSO
# deploy_liquidation "Sonic (146) / LiquidationHelper ODOS" 146 RPC_SONIC LiquidationHelper_ODOS ODOS
# deploy_liquidation "Sonic (146) / LiquidationHelper LCX" 146 RPC_SONIC LiquidationHelper_LCX LCX
# deploy_manual "Sonic (146) / ManualLiquidationHelper" 146 RPC_SONIC

# -----------------------------------------------------------------------------
# Pharos (1672) — Faros in conversation; chain alias in this repo is pharos.
# ManualLiquidationHelper on Pharos was deployed on 2026-09-23, after the July
# bytecode fix. Comment out that call to keep the existing deployment.
# -----------------------------------------------------------------------------

# deploy_liquidation "Pharos (1672) / LiquidationHelper LCX" 1672 RPC_PHAROS LiquidationHelper_LCX LCX
# deploy_manual "Pharos (1672) / ManualLiquidationHelper" 1672 RPC_PHAROS

# -----------------------------------------------------------------------------
# Injective (1776) — ManualLiquidationHelper only. No LCX.
# -----------------------------------------------------------------------------

# deploy_manual "Injective (1776) / ManualLiquidationHelper" 1776 RPC_INJECTIVE

# -----------------------------------------------------------------------------
# Avalanche (43114)
# -----------------------------------------------------------------------------

# deploy_liquidation "Avalanche (43114) / LiquidationHelper 1INCH" 43114 RPC_AVALANCHE LiquidationHelper_1INCH 1INCH
# deploy_liquidation "Avalanche (43114) / LiquidationHelper ENSO" 43114 RPC_AVALANCHE LiquidationHelper_ENSO ENSO
# deploy_liquidation "Avalanche (43114) / LiquidationHelper ODOS" 43114 RPC_AVALANCHE LiquidationHelper_ODOS ODOS
# deploy_liquidation "Avalanche (43114) / LiquidationHelper LCX" 43114 RPC_AVALANCHE LiquidationHelper_LCX LCX
# deploy_manual "Avalanche (43114) / ManualLiquidationHelper" 43114 RPC_AVALANCHE

# -----------------------------------------------------------------------------
# XDC (50)
# -----------------------------------------------------------------------------

# deploy_liquidation "XDC (50) / LiquidationHelper LI_FI" 50 RPC_XDC LiquidationHelper_LI_FI LI_FI
# deploy_liquidation "XDC (50) / LiquidationHelper LCX" 50 RPC_XDC LiquidationHelper_LCX LCX
deploy_manual "XDC (50) / ManualLiquidationHelper" 50 RPC_XDC

# -----------------------------------------------------------------------------
# Ethereum (1)
# -----------------------------------------------------------------------------

# deploy_liquidation "Ethereum (1) / LiquidationHelper 1INCH" 1 RPC_MAINNET LiquidationHelper_1INCH 1INCH
# deploy_liquidation "Ethereum (1) / LiquidationHelper ENSO" 1 RPC_MAINNET LiquidationHelper_ENSO ENSO
# deploy_liquidation "Ethereum (1) / LiquidationHelper ODOS" 1 RPC_MAINNET LiquidationHelper_ODOS ODOS
# deploy_liquidation "Ethereum (1) / LiquidationHelper LCX" 1 RPC_MAINNET LiquidationHelper_LCX LCX
# deploy_manual "Ethereum (1) / ManualLiquidationHelper" 1 RPC_MAINNET

echo ""
echo "All liquidation helper deployments finished."
