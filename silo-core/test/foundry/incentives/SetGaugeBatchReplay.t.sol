// SPDX-License-Identifier: BUSL-1.1
pragma solidity ^0.8.28;

import {Test} from "forge-std/Test.sol";
import {stdJson} from "forge-std/StdJson.sol";
import {Vm} from "forge-std/Vm.sol";

/*
How to use:

1) Point to any Safe batch JSON (Set Gauge / whitelist / etc):
   SET_GAUGE_BATCH_JSON="scripts/tasks/set-permissioned-liquidation/out/Set Gauge for Current Markets - bnb.json"

2) Run on a fork of the target chain:
   FOUNDRY_PROFILE=core_test forge test \
     --match-contract SetGaugeBatchReplayTest \
     -vvv
*/
contract SetGaugeBatchReplayTest is Test {
    using stdJson for string;

    error UnsupportedInputType(string solidityType);
    error BatchTxFailed(uint256 index, address target, bytes revertData);

    string internal constant DEFAULT_BATCH_PATH =
        "scripts/tasks/set-permissioned-liquidation/out/Set Gauge for Current Markets - mainnet - Part 8.json";
    bytes32 internal constant TYPE_ADDRESS = keccak256("address");
    bytes32 internal constant TYPE_BOOL = keccak256("bool");
    bytes32 internal constant TYPE_BYTES32 = keccak256("bytes32");
    bytes32 internal constant TYPE_UINT256 = keccak256("uint256");
    bytes32 internal constant TYPE_UINT = keccak256("uint");

    function test_skip_replayBatchTransactionsFromJson() external {
        vm.createSelectFork(vm.envString("RPC_MAINNET"), 25081922);

        string memory batchPath = vm.envOr("SET_GAUGE_BATCH_JSON", DEFAULT_BATCH_PATH);
        // forge-lint: disable-next-line(unsafe-cheatcode)
        string memory json = vm.readFile(batchPath);

        if (!json.keyExists(".transactions[0]")) {
            return;
        }

        address owner = json.readAddress(".meta.createdFromSafeAddress");
        uint256 txCount = _transactionsCount({json: json});

        vm.startPrank(owner);

        for (uint256 i = 0; i < txCount; i++) {
            string memory txPath = _txPath({index: i});
            address target = json.readAddress(string.concat(txPath, ".to"));
            bytes memory callData = _buildCallData({json: json, txPath: txPath});

            (bool ok, bytes memory revertData) = target.call(callData);
            if (!ok) revert BatchTxFailed({index: i, target: target, revertData: revertData});
        }

        vm.stopPrank();
    }

    /// @dev Replays every `Replace Helpers on *.json` on a fresh fork of that file's chain.
    function test_skip_replayReplaceHelperBatches() external {
        string memory dir = "scripts/tasks/set-permissioned-liquidation/out";
        Vm.DirEntry[] memory entries = vm.readDir(dir);
        uint256 replayed;

        for (uint256 i = 0; i < entries.length; i++) {
            if (entries[i].isDir) continue;
            if (!_isReplaceHelpersFile(entries[i].path)) continue;

            // forge-lint: disable-next-line(unsafe-cheatcode)
            string memory json = vm.readFile(entries[i].path);
            if (!json.keyExists(".transactions[0]")) continue;

            uint256 chainId = vm.parseUint(json.readString(".chainId"));
            vm.createSelectFork(_rpcForChain(chainId));
            _replayBatch(json);
            replayed++;
        }

        require(replayed != 0, "no Replace Helpers batches");
    }

    function _replayBatch(string memory json) internal {
        address owner = json.readAddress(".meta.createdFromSafeAddress");
        uint256 txCount = _transactionsCount({json: json});

        vm.startPrank(owner);
        for (uint256 i = 0; i < txCount; i++) {
            string memory txPath = _txPath({index: i});
            address target = json.readAddress(string.concat(txPath, ".to"));
            bytes memory callData = _buildCallData({json: json, txPath: txPath});

            (bool ok, bytes memory revertData) = target.call(callData);
            if (!ok) revert BatchTxFailed({index: i, target: target, revertData: revertData});
        }
        vm.stopPrank();
    }

    function _rpcForChain(uint256 chainId) internal view returns (string memory) {
        if (chainId == 1) return vm.envString("RPC_MAINNET");
        if (chainId == 50) return vm.envString("RPC_XDC");
        if (chainId == 146) return vm.envString("RPC_SONIC");
        if (chainId == 1672) return vm.envString("RPC_PHAROS");
        if (chainId == 1776) return vm.envString("RPC_INJECTIVE");
        if (chainId == 42161) return vm.envString("RPC_ARBITRUM");
        if (chainId == 43114) return vm.envString("RPC_AVALANCHE");
        revert(string.concat("no rpc for chain ", vm.toString(chainId)));
    }

    function _isReplaceHelpersFile(string memory path) internal pure returns (bool) {
        bytes memory haystack = bytes(path);
        bytes memory needle = bytes("Replace Helpers on ");
        if (haystack.length < needle.length) return false;

        for (uint256 i = 0; i <= haystack.length - needle.length; i++) {
            bool matches = true;
            for (uint256 j = 0; j < needle.length; j++) {
                if (haystack[i + j] != needle[j]) {
                    matches = false;
                    break;
                }
            }
            if (matches) return true;
        }
        return false;
    }

    function _transactionsCount(string memory json) internal view returns (uint256 count) {
        while (json.keyExists(_txPath({index: count}))) {
            count++;
        }
    }

    function _txPath(uint256 index) internal pure returns (string memory) {
        return string.concat(".transactions[", vm.toString(index), "]");
    }

    function _buildCallData(string memory json, string memory txPath) internal view returns (bytes memory) {
        string memory methodName = json.readString(string.concat(txPath, ".contractMethod.name"));
        string memory typesCsv = _typesCsv({json: json, txPath: txPath});
        bytes4 selector = bytes4(keccak256(bytes(string.concat(methodName, "(", typesCsv, ")"))));
        bytes memory encodedArgs = _encodeArgs({json: json, txPath: txPath});
        return bytes.concat(selector, encodedArgs);
    }

    function _typesCsv(string memory json, string memory txPath) internal view returns (string memory out) {
        uint256 inputCount = _inputsCount({json: json, txPath: txPath});
        for (uint256 j = 0; j < inputCount; j++) {
            string memory inputPath = _inputPath({txPath: txPath, inputIndex: j});
            string memory solidityType = json.readString(string.concat(inputPath, ".type"));
            out = j == 0 ? solidityType : string.concat(out, ",", solidityType);
        }
    }

    function _encodeArgs(string memory json, string memory txPath) internal view returns (bytes memory encoded) {
        uint256 inputCount = _inputsCount({json: json, txPath: txPath});
        for (uint256 j = 0; j < inputCount; j++) {
            string memory inputPath = _inputPath({txPath: txPath, inputIndex: j});
            string memory solidityType = json.readString(string.concat(inputPath, ".type"));
            string memory inputName = json.readString(string.concat(inputPath, ".name"));
            string memory valuePath = string.concat(txPath, ".contractInputsValues.", inputName);
            bytes32 word = _encodeStaticWord({json: json, valuePath: valuePath, solidityType: solidityType});
            encoded = bytes.concat(encoded, abi.encodePacked(word));
        }
    }

    function _encodeStaticWord(string memory json, string memory valuePath, string memory solidityType)
        internal
        pure
        returns (bytes32)
    {
        bytes32 t = _keccakString(solidityType);

        if (t == TYPE_ADDRESS) {
            return bytes32(uint256(uint160(json.readAddress(valuePath))));
        }

        if (t == TYPE_BOOL) {
            // Safe Transaction Builder stores every input as a string.
            string memory raw = json.readString(valuePath);
            if (_keccakString(raw) == _keccakString("true")) return bytes32(uint256(1));
            if (_keccakString(raw) == _keccakString("false")) return bytes32(0);
            revert UnsupportedInputType(raw);
        }

        if (t == TYPE_BYTES32) {
            return json.readBytes32(valuePath);
        }

        if (t == TYPE_UINT256 || t == TYPE_UINT) {
            return bytes32(json.readUint(valuePath));
        }

        revert UnsupportedInputType(solidityType);
    }

    function _keccakString(string memory value) internal pure returns (bytes32 out) {
        bytes memory b = bytes(value);
        assembly {
            out := keccak256(add(b, 0x20), mload(b))
        }
    }

    function _inputsCount(string memory json, string memory txPath) internal view returns (uint256 count) {
        while (json.keyExists(_inputPath({txPath: txPath, inputIndex: count}))) {
            count++;
        }
    }

    function _inputPath(string memory txPath, uint256 inputIndex) internal pure returns (string memory) {
        return string.concat(txPath, ".contractMethod.inputs[", vm.toString(inputIndex), "]");
    }
}
