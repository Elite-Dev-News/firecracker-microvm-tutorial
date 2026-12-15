#!/usr/bin/env bash
# sandbox.sh <script.py>: run an untrusted Python script inside a brand-new, throwaway microVM.
# Fresh disk copy, host-only network (no internet), 1 vCPU, 256 MiB, a hard timeout, and everything is deleted afterwards.
set -euo pipefail
SCRIPT="$1"
ID="sbx-$$"
DIR="$(mktemp -d)"
trap 'kill "${FC_PID:-}" 2>/dev/null || true; rm -rf "$DIR"' EXIT

cp --reflink=auto rootfs.ext4 "$DIR/disk.ext4"         # the VM can wreck its own copy, never ours
ip tuntap add dev "$ID" mode tap 2>/dev/null || true    # host-only link for ssh, no NAT = no internet
ip addr add 172.16.0.5/30 dev "$ID" && ip link set "$ID" up
trap 'kill "${FC_PID:-}" 2>/dev/null || true; ip link del "$ID" 2>/dev/null || true; rm -rf "$DIR"' EXIT

jq --arg disk "$DIR/disk.ext4" --arg tap "$ID" '
  .drives[0].path_on_host = $disk
  | ."machine-config" = {vcpu_count: 1, mem_size_mib: 256}
  | ."network-interfaces"[0].host_dev_name = $tap
  | ."network-interfaces"[0].guest_mac = "06:00:AC:10:00:06"' config/vm_config.json > "$DIR/vm.json"

./firecracker --no-api --config-file "$DIR/vm.json" > "$DIR/serial.log" 2>&1 < /dev/null &
FC_PID=$!
for _ in $(seq 1 50); do VM_IP=172.16.0.6 scripts/vm-ssh.sh -o ConnectTimeout=1 true 2>/dev/null && break; sleep 0.1; done

echo "--- running $SCRIPT in microVM $ID"
set +e
VM_IP=172.16.0.6 timeout "${TIMEOUT:-10}" scripts/vm-ssh.sh python3 - < "$SCRIPT"
echo "--- exit code $?"
