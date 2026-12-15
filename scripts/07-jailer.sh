#!/usr/bin/env bash
# Boot the same VM the production way: inside the jailer (chroot + new namespaces + unprivileged uid + seccomp).
# Needs root. The jailer only sees files inside its chroot, so we copy the kernel and disk in first.
set -euo pipefail
ID="${ID:-demo}"
JAIL_UID="${JAIL_UID:-1000}"
CHROOT="/srv/jailer/firecracker/$ID/root"

rm -rf "/srv/jailer/firecracker/$ID"
mkdir -p "$CHROOT"
cp --reflink=auto vmlinux rootfs.ext4 "$CHROOT/"
chown "$JAIL_UID:$JAIL_UID" "$CHROOT/vmlinux" "$CHROOT/rootfs.ext4"

./jailer --id "$ID" --exec-file "$PWD/firecracker" --uid "$JAIL_UID" --gid "$JAIL_UID" \
  --cgroup-version 2 --daemonize -- --api-sock /run/firecracker.socket

SOCK="$CHROOT/run/firecracker.socket"
until [ -S "$SOCK" ]; do sleep 0.05; done
api() {  # METHOD path [json]: call the Firecracker API, print the status, show the error body on failure
  local code; code=$(curl -sS --unix-socket "$SOCK" -X "$1" "http://localhost/$2" -H "Content-Type: application/json" ${3:+-d "$3"} -o /tmp/fc-api.out -w "%{http_code}")
  echo "$1 /$2 -> $code"; if [ "$code" -ge 300 ]; then cat /tmp/fc-api.out; echo; return 1; fi; }
# Paths are now relative to the chroot, not to this folder
api PUT logger '{"log_path": "fc.log", "level": "Info"}'
api PUT boot-source '{"kernel_image_path": "/vmlinux", "boot_args": "console=ttyS0 reboot=k panic=1"}'
api PUT drives/rootfs '{"drive_id": "rootfs", "path_on_host": "/rootfs.ext4", "is_root_device": true, "is_read_only": false}'
api PUT machine-config '{"vcpu_count": 1, "mem_size_mib": 256}'
api PUT actions '{"action_type": "InstanceStart"}'
echo "jailed VM $ID booted"
