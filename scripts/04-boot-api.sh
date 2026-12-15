#!/usr/bin/env bash
# Start Firecracker with an API socket, configure the VM with REST calls, then boot it.
# Firecracker itself runs in another terminal:  ./firecracker --api-sock /tmp/firecracker.socket
set -euo pipefail
SOCK="${SOCK:-/tmp/firecracker.socket}"
api() {  # METHOD path [json]: call the Firecracker API, print the status, show the error body on failure
  local code; code=$(curl -sS --unix-socket "$SOCK" -X "$1" "http://localhost/$2" -H "Content-Type: application/json" ${3:+-d "$3"} -o /tmp/fc-api.out -w "%{http_code}")
  echo "$1 /$2 -> $code"; if [ "$code" -ge 300 ]; then cat /tmp/fc-api.out; echo; return 1; fi; }

api PUT logger '{"log_path": "firecracker.log", "level": "Info"}'
api PUT boot-source '{"kernel_image_path": "vmlinux", "boot_args": "console=ttyS0 reboot=k panic=1"}'
api PUT drives/rootfs '{"drive_id": "rootfs", "path_on_host": "rootfs.ext4", "is_root_device": true, "is_read_only": false}'
api PUT machine-config '{"vcpu_count": 2, "mem_size_mib": 1024}'
api PUT network-interfaces/eth0 '{"iface_id": "eth0", "guest_mac": "06:00:AC:10:00:02", "host_dev_name": "tap0"}'
api PUT actions '{"action_type": "InstanceStart"}'

