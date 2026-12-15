#!/usr/bin/env bash
# Load a snapshot into a FRESH Firecracker process (nothing configured yet) and resume it.
# The tap device named in the snapshot (tap0) must exist on the host.
set -euo pipefail
SOCK="${SOCK:-/tmp/firecracker-restore.socket}"
api() {  # METHOD path [json]: call the Firecracker API, print the status, show the error body on failure
  local code; code=$(curl -sS --unix-socket "$SOCK" -X "$1" "http://localhost/$2" -H "Content-Type: application/json" ${3:+-d "$3"} -o /tmp/fc-api.out -w "%{http_code}")
  echo "$1 /$2 -> $code"; if [ "$code" -ge 300 ]; then cat /tmp/fc-api.out; echo; return 1; fi; }
api PUT snapshot/load '{"snapshot_path": "vm.snap", "mem_backend": {"backend_type": "File", "backend_path": "vm.mem"}, "resume_vm": true}'

