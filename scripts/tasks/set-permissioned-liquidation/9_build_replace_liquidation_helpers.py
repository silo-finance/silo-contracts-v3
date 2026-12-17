#!/usr/bin/env python3
"""
Build Safe Transaction Builder bundles that replace redeployed liquidation helpers.

Hooks (id >= 3000, SiloHookV2/V3): revoke old helpers that are ALLOWED_ROLE members,
then grant new helpers that are missing. Hooks with an empty role are skipped.

PermissionedLiquidationController gauges: same revoke/grant on every gauge from the
deploy JSON (any market id). Records with success=false or empty entries are skipped.

Pharos is not in those JSON files. Its markets are read from SiloFactory.

    python3 scripts/tasks/set-permissioned-liquidation/9_build_replace_liquidation_helpers.py
"""

from __future__ import annotations

import json
import os
import re
import subprocess
import time
from pathlib import Path
from typing import Any

REPO_ROOT = Path(__file__).resolve().parents[3]
SCRIPT_DIR = Path(__file__).resolve().parent
MARKETS_JSON = SCRIPT_DIR / "v3_markets_by_chain.json"
GAUGES_JSON = SCRIPT_DIR / "permissioned_liquidation_deploy_gauges_by_chain.json"
OUTPUT_DIR = SCRIPT_DIR / "out"

# Commit that wrote the redeployed helper deployment files.
REDEPLOY_COMMIT = "c0fd50e12"
ALLOWED_ROLE = "0xd5dc6b389d0dd5687ab5bd9338f760ebeaff2d2852a93a9a9ebaebbfefc763ac"
MIN_HOOK_ID = 3000
PHAROS_FACTORY = "0x499c6e65c115b52236316f776C59f8d4911d9e5F"

# Portfele z build_gauge_whitelist_multisig.py. Nie są helperami i nie wchodzą do revoke.
KEEPER_WALLETS = {
    "0x1ff60e85852ac73cd05b69a8b6641fc24a3fc011",
    "0xc04f84a02cc65f14f4e8c982a7a467ee88c5311e",
    "0xd3ec1026c9f911e201de4d52a667dc10bc3754d7",
    "0x731e9aba5507b93b3425393918ede31d7c8e9dab",
}

CHAIN_IDS: dict[str, int] = {
    "mainnet": 1,
    "xdc": 50,
    "sonic": 146,
    "pharos": 1672,
    "injective": 1776,
    "arbitrum_one": 42161,
    "avalanche": 43114,
}

RPC_ENV: dict[str, str] = {
    "mainnet": "RPC_MAINNET",
    "xdc": "RPC_XDC",
    "sonic": "RPC_SONIC",
    "pharos": "RPC_PHAROS",
    "injective": "RPC_INJECTIVE",
    "arbitrum_one": "RPC_ARBITRUM",
    "avalanche": "RPC_AVALANCHE",
}

ROLE_ABI: dict[str, Any] = {
    "inputs": [
        {"internalType": "bytes32", "name": "role", "type": "bytes32"},
        {"internalType": "address", "name": "account", "type": "address"},
    ],
    "outputs": [],
    "stateMutability": "nonpayable",
    "type": "function",
}


def is_address(value: str) -> bool:
    value = value.strip()
    if not value.startswith("0x") or len(value) != 42:
        return False
    try:
        int(value[2:], 16)
    except ValueError:
        return False
    return True


def normalize_address(value: str) -> str:
    if not is_address(value):
        raise ValueError(f"Invalid address: {value}")
    return value.lower()


def short(addr: str) -> str:
    return f"{addr[:6]}{addr[-4:]}"


def cast(rpc: str, args: list[str], *, allow_fail: bool = False) -> str | None:
    proc = subprocess.run(
        ["cast", *args, "--rpc-url", rpc],
        capture_output=True,
        text=True,
        check=False,
    )
    if proc.returncode != 0:
        if allow_fail:
            return None
        detail = (proc.stderr or proc.stdout).strip()
        raise RuntimeError(f"cast {' '.join(args)} failed: {detail}")
    return proc.stdout.strip()


def git_show_address(rev: str, path: str) -> str | None:
    proc = subprocess.run(
        ["git", "show", f"{rev}:{path}"],
        cwd=REPO_ROOT,
        capture_output=True,
        text=True,
        check=False,
    )
    if proc.returncode != 0:
        return None
    try:
        address = json.loads(proc.stdout).get("address")
    except json.JSONDecodeError:
        return None
    if isinstance(address, str) and is_address(address):
        return normalize_address(address)
    return None


def helper_sets(chain: str) -> tuple[list[str], list[str]]:
    """Return (old_addresses, new_addresses) for helpers whose address changed."""
    deployments = REPO_ROOT / "silo-core" / "deployments" / chain
    old: set[str] = set()
    new: set[str] = set()
    if not deployments.exists():
        return [], []

    for path in sorted(deployments.glob("*.json")):
        stem = path.stem.lower()
        if "liquidationhelper" not in stem:
            continue
        data = json.loads(path.read_text(encoding="utf-8"))
        current = data.get("address")
        if not isinstance(current, str) or not is_address(current):
            continue
        current_n = normalize_address(current)
        rel = path.relative_to(REPO_ROOT).as_posix()
        log = subprocess.run(
            ["git", "log", "--format=%h", "--", rel],
            cwd=REPO_ROOT,
            capture_output=True,
            text=True,
            check=False,
        )
        commits = [line for line in log.stdout.split() if line]
        if not commits or not commits[0].startswith(REDEPLOY_COMMIT):
            continue
        previous: str | None = None
        for commit in commits[1:]:
            older = git_show_address(commit, rel)
            if older and older != current_n:
                previous = older
                break
        if previous == current_n:
            continue
        if previous is not None:
            if previous in KEEPER_WALLETS:
                raise RuntimeError(f"{chain} {path.name}: old helper {previous} is a keeper wallet")
            old.add(previous)
        new.add(current_n)

    # An address that is still a live helper must not be revoked.
    old -= new
    return sorted(old), sorted(new)


def role_members(rpc: str, target: str) -> set[str]:
    raw = cast(rpc, ["call", target, "getRoleMembers(bytes32)(address[])", ALLOWED_ROLE])
    if raw is None or raw in ("", "[]"):
        return set()
    inner = raw.strip()
    if inner.startswith("[") and inner.endswith("]"):
        inner = inner[1:-1]
    members: set[str] = set()
    for part in inner.split(","):
        part = part.strip().strip('"')
        if is_address(part):
            members.add(normalize_address(part))
    return members


def role_tx(method: str, target: str, account: str) -> dict[str, Any]:
    abi = dict(ROLE_ABI)
    abi["name"] = method
    return {
        "to": target,
        "value": "0",
        "data": None,
        "contractMethod": abi,
        "contractInputsValues": {
            "role": ALLOWED_ROLE,
            "account": account,
        },
    }


def replacement_txs(rpc: str, target: str, old: list[str], new: list[str], *, skip_if_empty: bool) -> list[dict[str, Any]]:
    members = role_members(rpc, target)
    if skip_if_empty and not members:
        return []
    txs: list[dict[str, Any]] = []
    for account in old:
        if account in members:
            txs.append(role_tx("revokeRole", target, account))
    for account in new:
        if account not in members:
            txs.append(role_tx("grantRole", target, account))
    return txs


def load_hook_targets(chain: str) -> dict[str, str]:
    """hook -> owner for V2/V3 markets with id >= 3000."""
    data = json.loads(MARKETS_JSON.read_text(encoding="utf-8"))
    rows = data.get(chain, [])
    hooks: dict[str, str] = {}
    if not isinstance(rows, list):
        return hooks
    for market in rows:
        if not isinstance(market, dict):
            continue
        market_id = market.get("id")
        version = market.get("hookVersion")
        hook = market.get("hook")
        owner = market.get("hookOwner")
        if not isinstance(market_id, int) or market_id < MIN_HOOK_ID:
            continue
        if not isinstance(version, str) or ("SiloHookV2" not in version and "SiloHookV3" not in version):
            continue
        if not isinstance(hook, str) or not isinstance(owner, str):
            continue
        if not is_address(hook) or not is_address(owner):
            continue
        hooks[normalize_address(hook)] = normalize_address(owner)
    return hooks


def load_gauge_targets(chain: str, hook_owners: dict[str, str]) -> dict[str, str]:
    """gauge -> owner. Owner comes from the hook on the same entry."""
    data = json.loads(GAUGES_JSON.read_text(encoding="utf-8"))
    records = data.get("byChain", {}).get(chain, [])
    gauges: dict[str, str] = {}
    if not isinstance(records, list):
        return gauges
    for record in records:
        if not isinstance(record, dict):
            continue
        if record.get("success") is False:
            continue
        entries = record.get("entries")
        if not isinstance(entries, list) or not entries:
            continue
        for entry in entries:
            if not isinstance(entry, dict):
                continue
            gauge = entry.get("gauge")
            hook = entry.get("hook")
            version = entry.get("gaugeVersion")
            if not isinstance(gauge, str) or not isinstance(hook, str):
                continue
            if not is_address(gauge) or not is_address(hook):
                continue
            if isinstance(version, str) and "PermissionedLiquidationController" not in version:
                continue
            owner = hook_owners.get(normalize_address(hook))
            if owner is None:
                # Gauges below id 3000 are not in hook_owners. Read owner from the market list of any id.
                owner = _owner_from_any_market(chain, normalize_address(hook))
            if owner is None:
                raise RuntimeError(f"{chain}: missing hookOwner for hook {hook} gauge {gauge}")
            gauges[normalize_address(gauge)] = owner
    return gauges


def _owner_from_any_market(chain: str, hook: str) -> str | None:
    data = json.loads(MARKETS_JSON.read_text(encoding="utf-8"))
    for market in data.get(chain, []):
        if not isinstance(market, dict):
            continue
        market_hook = market.get("hook")
        owner = market.get("hookOwner")
        if isinstance(market_hook, str) and isinstance(owner, str) and is_address(market_hook) and is_address(owner):
            if normalize_address(market_hook) == hook:
                return normalize_address(owner)
    return None


def _first_pharos_market_id(rpc: str, next_id: int) -> int:
    """First id whose SiloConfig is non-zero. Ids below that are empty on Pharos."""
    if next_id <= 0:
        return 0
    low = 0
    high = next_id
    while low < high:
        mid = (low + high) // 2
        config = cast(rpc, ["call", PHAROS_FACTORY, "idToSiloConfig(uint256)(address)", str(mid)])
        if config is not None and is_address(config) and int(config, 16) != 0:
            high = mid
        else:
            low = mid + 1
    return low


def load_pharos(rpc: str) -> tuple[dict[str, str], dict[str, str]]:
    next_raw = cast(rpc, ["call", PHAROS_FACTORY, "getNextSiloId()(uint256)"])
    if next_raw is None:
        raise RuntimeError("Pharos factory getNextSiloId failed")
    next_id = int(next_raw, 0)
    first_id = _first_pharos_market_id(rpc, next_id)
    print(f"[info] pharos id range {first_id}..{next_id - 1}", flush=True)
    hooks: dict[str, str] = {}
    gauges: dict[str, str] = {}
    for market_id in range(first_id, next_id):
        config = cast(rpc, ["call", PHAROS_FACTORY, "idToSiloConfig(uint256)(address)", str(market_id)])
        if config is None or not is_address(config) or int(config, 16) == 0:
            continue
        silos = cast(rpc, ["call", config, "getSilos()(address,address)"])
        if silos is None:
            continue
        silo_addresses = re.findall(r"0x[a-fA-F0-9]{40}", silos)
        if not silo_addresses:
            continue
        shares = cast(rpc, ["call", config, "getShareTokens(address)(address,address,address)", silo_addresses[0]])
        if shares is None:
            continue
        share_addresses = re.findall(r"0x[a-fA-F0-9]{40}", shares)
        if len(share_addresses) < 2:
            continue
        protected, collateral = share_addresses[0], share_addresses[1]
        hook_raw = cast(rpc, ["call", collateral, "hookReceiver()(address)"], allow_fail=True)
        if hook_raw is None or not is_address(hook_raw):
            continue
        hook = normalize_address(hook_raw)
        owner_raw = cast(rpc, ["call", hook, "owner()(address)"], allow_fail=True)
        if owner_raw is None or not is_address(owner_raw):
            continue
        owner = normalize_address(owner_raw)
        version = cast(rpc, ["call", hook, "VERSION()(string)"], allow_fail=True) or ""
        if market_id >= MIN_HOOK_ID and ("SiloHookV2" in version or "SiloHookV3" in version):
            hooks[hook] = owner
        for share in (protected, collateral):
            gauge = cast(rpc, ["call", hook, "configuredGauges(address)(address)", share], allow_fail=True)
            if gauge is None or not is_address(gauge) or int(gauge, 16) == 0:
                continue
            gauge_version = cast(rpc, ["call", gauge, "VERSION()(string)"], allow_fail=True) or ""
            if "PermissionedLiquidationController" not in gauge_version:
                continue
            gauges[normalize_address(gauge)] = owner
    print(f"[info] pharos factory markets={next_id} hooks={len(hooks)} controllers={len(gauges)}")
    return hooks, gauges


def build_batch(
    *,
    chain: str,
    chain_id: int,
    owner: str,
    kind: str,
    targets: list[str],
    txs: list[dict[str, Any]],
    old: list[str],
    new: list[str],
) -> dict[str, Any]:
    description = "\n".join(
        [
            f"Replace liquidation helpers on {kind} for {chain}",
            f"Hook owner (Safe): {owner}",
            f"Targets: {len(targets)}",
            f"Transactions: {len(txs)}",
            "",
            "Revoke old helpers:",
            *[f"- {a}" for a in old],
            "",
            "Grant new helpers:",
            *[f"- {a}" for a in new],
        ]
    )
    return {
        "version": "1.0",
        "chainId": str(chain_id),
        "createdAt": int(time.time() * 1000),
        "meta": {
            "name": f"Replace Helpers on {kind} - {chain}",
            "description": description,
            "txBuilderVersion": "1.17.0",
            "createdFromSafeAddress": owner,
            "createdFromOwnerAddress": "",
            "checksum": "",
        },
        "transactions": txs,
    }


def write_owner_files(
    *,
    chain: str,
    kind: str,
    txs_by_owner: dict[str, list[dict[str, Any]]],
    targets_by_owner: dict[str, list[str]],
    old: list[str],
    new: list[str],
) -> list[Path]:
    written: list[Path] = []
    chain_id = CHAIN_IDS[chain]
    many_owners = len(txs_by_owner) > 1
    label = "Hooks" if kind == "hooks" else "Controllers"
    for owner, txs in sorted(txs_by_owner.items()):
        if not txs:
            continue
        batch = build_batch(
            chain=chain,
            chain_id=chain_id,
            owner=owner,
            kind=label,
            targets=targets_by_owner[owner],
            txs=txs,
            old=old,
            new=new,
        )
        suffix = f" - {short(owner)}" if many_owners else ""
        path = OUTPUT_DIR / f"Replace Helpers on {label} - {chain}{suffix}.json"
        path.write_text(json.dumps(batch, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
        print(f"[ok] {path.name} targets={len(targets_by_owner[owner])} tx={len(txs)}")
        written.append(path)
    return written


def main() -> int:
    OUTPUT_DIR.mkdir(parents=True, exist_ok=True)
    for stale in OUTPUT_DIR.glob("Replace Helpers on *.json"):
        stale.unlink()

    written: list[Path] = []
    for chain in sorted(CHAIN_IDS):
        old, new = helper_sets(chain)
        if not new:
            print(f"[info] {chain}: no helper address changes")
            continue
        rpc_var = RPC_ENV[chain]
        rpc = os.environ.get(rpc_var, "")
        if not rpc:
            raise RuntimeError(f"{rpc_var} is not set")

        print(f"[info] {chain}: revoke {len(old)} grant {len(new)}", flush=True)
        if chain == "pharos":
            hooks, gauges = load_pharos(rpc)
        else:
            hooks = load_hook_targets(chain)
            gauges = load_gauge_targets(chain, hooks)

        hook_txs: dict[str, list[dict[str, Any]]] = {}
        hook_targets: dict[str, list[str]] = {}
        for hook, owner in sorted(hooks.items()):
            txs = replacement_txs(rpc, hook, old, new, skip_if_empty=True)
            if not txs:
                continue
            hook_txs.setdefault(owner, []).extend(txs)
            hook_targets.setdefault(owner, []).append(hook)

        gauge_txs: dict[str, list[dict[str, Any]]] = {}
        gauge_targets: dict[str, list[str]] = {}
        for gauge, owner in sorted(gauges.items()):
            txs = replacement_txs(rpc, gauge, old, new, skip_if_empty=False)
            if not txs:
                continue
            gauge_txs.setdefault(owner, []).extend(txs)
            gauge_targets.setdefault(owner, []).append(gauge)

        written.extend(
            write_owner_files(
                chain=chain, kind="hooks", txs_by_owner=hook_txs, targets_by_owner=hook_targets, old=old, new=new
            )
        )
        written.extend(
            write_owner_files(
                chain=chain,
                kind="controllers",
                txs_by_owner=gauge_txs,
                targets_by_owner=gauge_targets,
                old=old,
                new=new,
            )
        )

    print(f"Generated files: {len(written)}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
