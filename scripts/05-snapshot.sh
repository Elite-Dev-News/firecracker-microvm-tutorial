#!/usr/bin/env bash
# Pause the running VM and write a full snapshot: vm.snap (device + CPU state) and vm.mem (all guest memory).
set -euo pipefail
SOCK="${SOCK:-/tmp/firecracker.socket}"
api() {  # METHOD path [json]: call the Firecracker API, print the status, show the error body on failure
  local code; code=$(curl -sS --unix-socket "$SOCK" -X "$1" "http://localhost/$2" -H "Content-Type: application/json" ${3:+-d "$3"} -o /tmp/fc-api.out -w "%{http_code}")
  echo "$1 /$2 -> $code"; if [ "$code" -ge 300 ]; then cat /tmp/fc-api.out; echo; return 1; fi; }
api PATCH vm '{"state": "Paused"}'
api PUT snapshot/create '{"snapshot_type": "Full", "snapshot_path": "vm.snap", "mem_file_path": "vm.mem"}'
ls -lh vm.snap vm.mem
