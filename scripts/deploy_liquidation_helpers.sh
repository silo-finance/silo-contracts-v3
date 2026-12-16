#!/usr/bin/env bash
#
# Deploy LiquidationHelper (per aggregator) and ManualLiquidationHelper.
#
# Order is cheapest gas first. On the first non-zero exit the script stops.
# Comment out the calls that already succeeded, then run this script again.
#
# Resume verification commands (if broadcast succeeded and verify failed):
#   scripts/verify_liquidation_helpers.md
#
# Usage, from the repo root:
#   ./scripts/deploy_liquidation_helpers.sh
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
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
cd "$REPO_ROOT"

if [[ -f .env ]]; then
    set -a
    # shellcheck disable=SC1091
    source .env
    set +a
fi

: "${PRIVATE_KEY:?Set PRIVATE_KEY (in .env or the environment)}"

ARCHIVE_ROOT="silo-core/broadcast/liquidation-helper-runs"
INJECTIVE_VERIFIER_URL_DEFAULT="https://blockscout-api.injective.network/api"
# chainid must be in the URL. `--verifier etherscan` rejects chain 50 on Foundry 1.4.4.
XDC_VERIFIER_URL_DEFAULT="https://api.etherscan.io/v2/api?chainid=50"

LIQUIDATION_SCRIPT="silo-core/deploy/LiquidationHelperDeploy.s.sol"
LIQUIDATION_CONTRACT="LiquidationHelperDeploy"
MANUAL_SCRIPT="silo-core/deploy/ManualLiquidationHelperDeploy.s.sol"
MANUAL_CONTRACT="ManualLiquidationHelperDeploy"

file_mtime() {
    if stat -f %m "$1" >/dev/null 2>&1; then
        stat -f %m "$1"
    else
        stat -c %Y "$1"
    fi
}

archive_if_updated() {
    local latest="$1"
    local chain_id="$2"
    local archive_name="$3"
    local before_mtime="$4"

    if [[ ! -f "$latest" ]]; then
        echo "No broadcast artifact at ${latest}"
        return 0
    fi

    local after_mtime
    after_mtime="$(file_mtime "$latest")"
    if [[ "$after_mtime" -le "$before_mtime" ]]; then
        echo "Broadcast artifact was not updated; nothing archived"
        return 0
    fi

    mkdir -p "${ARCHIVE_ROOT}/${chain_id}"
    cp "$latest" "${ARCHIVE_ROOT}/${chain_id}/${archive_name}.json"
    echo "Archived broadcast to ${ARCHIVE_ROOT}/${chain_id}/${archive_name}.json"
}

# deploy_one <title> <script> <contract> <chain_id> <rpc_var> <archive_name> [aggregator]
deploy_one() {
    local title="$1"
    local script_file="$2"
    local contract="$3"
    local chain_id="$4"
    local rpc_var="$5"
    local archive_name="$6"
    local aggregator="${7:-}"
    local deploy_status=0

    local rpc_url="${!rpc_var:-}"
    if [[ -z "$rpc_url" ]]; then
        echo "ERROR: ${rpc_var} is not set" >&2
        exit 1
    fi

    local -a verify_args=()
    case "$chain_id" in
        42161)
            : "${VERIFIER_URL_ARBISCAN:?Set VERIFIER_URL_ARBISCAN}"
            verify_args=(--verifier-url "$VERIFIER_URL_ARBISCAN")
            ;;
        146)
            : "${VERIFIER_URL_SONIC:?Set VERIFIER_URL_SONIC}"
            : "${VERIFIER_API_KEY_SONIC:?Set VERIFIER_API_KEY_SONIC}"
            verify_args=(
                --verifier-url "$VERIFIER_URL_SONIC"
                --etherscan-api-key "$VERIFIER_API_KEY_SONIC"
            )
            ;;
        1672)
            : "${VERIFIER_URL_PHAROS:?Set VERIFIER_URL_PHAROS}"
            verify_args=(
                --verifier blockscout
                --verifier-url "$VERIFIER_URL_PHAROS"
                --slow
            )
            ;;
        1776)
            local injective_url="${VERIFIER_URL_INJECTIVE:-$INJECTIVE_VERIFIER_URL_DEFAULT}"
            verify_args=(
                --verifier blockscout
                --verifier-url "$injective_url"
            )
            ;;
        43114)
            : "${VERIFIER_URL_SNOWSCAN:?Set VERIFIER_URL_SNOWSCAN}"
            verify_args=(
                --verifier blockscout
                --verifier-url "$VERIFIER_URL_SNOWSCAN"
            )
            ;;
        50)
            : "${ETHERSCAN_API_KEY:?Set ETHERSCAN_API_KEY}"
            local xdc_url="${VERIFIER_URL_XDC:-$XDC_VERIFIER_URL_DEFAULT}"
            verify_args=(
                --legacy
                --chain 50
                --verifier custom
                --verifier-url "$xdc_url"
                --etherscan-api-key "$ETHERSCAN_API_KEY"
            )
            ;;
        1)
            : "${VERIFIER_URL_MAINNET:?Set VERIFIER_URL_MAINNET}"
            verify_args=(--verifier-url "$VERIFIER_URL_MAINNET")
            ;;
        *)
            echo "ERROR: no verifier flags for chain id ${chain_id}" >&2
            exit 1
            ;;
    esac

    if [[ -n "$aggregator" ]]; then
        export AGGREGATOR="$aggregator"
    else
        unset AGGREGATOR
    fi

    echo ""
    echo "======== ${title} ========"
    echo ""

    local script_base latest before_mtime
    script_base="$(basename "$script_file")"
    latest="silo-core/broadcast/${script_base}/${chain_id}/run-latest.json"
    before_mtime=0
    if [[ -f "$latest" ]]; then
        before_mtime="$(file_mtime "$latest")"
    fi

    set +e
    if [[ ${#verify_args[@]} -eq 0 ]]; then
        FOUNDRY_PROFILE=core forge script "${script_file}:${contract}" \
            --ffi \
            --rpc-url "$rpc_url" \
            --broadcast \
            --verify
    else
        FOUNDRY_PROFILE=core forge script "${script_file}:${contract}" \
            --ffi \
            --rpc-url "$rpc_url" \
            --broadcast \
            --verify \
            "${verify_args[@]}"
    fi
    deploy_status=$?
    set -e

    archive_if_updated "$latest" "$chain_id" "$archive_name" "$before_mtime"

    if [[ "$deploy_status" -ne 0 ]]; then
        echo "" >&2
        echo "FAILED: ${title} (exit ${deploy_status})" >&2
        echo "Stopped. Comment out the calls that already succeeded, then run the script again." >&2
        echo "If the transaction was sent and only verification failed, resume it from:" >&2
        echo "  scripts/verify_liquidation_helpers.md" >&2
        echo "  ${title}" >&2
        exit "$deploy_status"
    fi
}

deploy_liquidation() {
    local title="$1"
    local chain_id="$2"
    local rpc_var="$3"
    local archive_name="$4"
    local aggregator="$5"
    deploy_one "$title" "$LIQUIDATION_SCRIPT" "$LIQUIDATION_CONTRACT" \
        "$chain_id" "$rpc_var" "$archive_name" "$aggregator"
}

deploy_manual() {
    local title="$1"
    local chain_id="$2"
    local rpc_var="$3"
    deploy_one "$title" "$MANUAL_SCRIPT" "$MANUAL_CONTRACT" \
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
