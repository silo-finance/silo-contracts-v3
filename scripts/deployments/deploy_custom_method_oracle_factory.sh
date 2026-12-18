#!/usr/bin/env bash
#
# Redeploy CustomMethodOracleFactory.
#
# The factory constructor deploys the CustomMethodOracle implementation, so this
# script does not deploy that contract separately.
#
# Chains that already have a deployment, plus Arbitrum so the verified
# source can be downloaded as Standard JSON from Arbiscan:
#   Arbitrum, Pharos, Injective, MegaETH, Mantle, XDC.
#
# On the first non-zero exit the script stops.
# Comment out the calls that already succeeded, then run this script again.
#
# Resume verification commands (if broadcast succeeded and verify failed):
#   scripts/deployments/verify_custom_method_oracle_factory.md
#
# Usage, from the repo root:
#   ./scripts/deployments/deploy_custom_method_oracle_factory.sh
#
# Loads .env when that file exists. Requires PRIVATE_KEY and the RPC variable
# of the chain that is about to run.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck disable=SC1091
source "$SCRIPT_DIR/common.sh"
deployments_init

BROADCAST_DIR="silo-oracles/broadcast"
ARCHIVE_ROOT="silo-oracles/broadcast/custom-method-oracle-factory-runs"
RESUME_DOC="scripts/deployments/verify_custom_method_oracle_factory.md"

SCRIPT_FILE="silo-oracles/deploy/custom-method/CustomMethodOracleFactoryDeploy.s.sol"
CONTRACT="CustomMethodOracleFactoryDeploy"

deploy_one() {
    local title="$1"
    local chain_id="$2"
    local rpc_var="$3"
    deploy_broadcast "$title" oracles "$SCRIPT_FILE" "$CONTRACT" \
        "$chain_id" "$rpc_var" "CustomMethodOracleFactory"
}

echo "Deploying CustomMethodOracleFactory. The script stops at the first error."

# -----------------------------------------------------------------------------
# Arbitrum (42161)
# -----------------------------------------------------------------------------

deploy_one "Arbitrum (42161) / CustomMethodOracleFactory" 42161 RPC_ARBITRUM

# -----------------------------------------------------------------------------
# Pharos (1672)
# -----------------------------------------------------------------------------

# deploy_one "Pharos (1672) / CustomMethodOracleFactory" 1672 RPC_PHAROS

# -----------------------------------------------------------------------------
# Injective (1776)
# -----------------------------------------------------------------------------

# deploy_one "Injective (1776) / CustomMethodOracleFactory" 1776 RPC_INJECTIVE

# -----------------------------------------------------------------------------
# MegaETH (4326)
# -----------------------------------------------------------------------------

# deploy_one "MegaETH (4326) / CustomMethodOracleFactory" 4326 RPC_MEGAETH

# -----------------------------------------------------------------------------
# Mantle (5000)
# -----------------------------------------------------------------------------

# deploy_one "Mantle (5000) / CustomMethodOracleFactory" 5000 RPC_MANTLE

# -----------------------------------------------------------------------------
# XDC (50)
# -----------------------------------------------------------------------------

# deploy_one "XDC (50) / CustomMethodOracleFactory" 50 RPC_XDC

echo ""
echo "Done."
