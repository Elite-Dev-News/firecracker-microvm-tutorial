#!/usr/bin/env bash
# Can this machine run Firecracker? Needs Linux, KVM, and read/write access to /dev/kvm.
set -euo pipefail
echo "arch:   $(uname -m)"
echo "kernel: $(uname -r)"
if [ -r /dev/kvm ] && [ -w /dev/kvm ]; then
  echo "kvm:    OK (/dev/kvm is readable and writable)"
else
  echo "kvm:    NOT available. Enable virtualization in the BIOS, load kvm_intel or kvm_amd,"
  echo "        and give your user access: sudo setfacl -m u:\${USER}:rw /dev/kvm"
  exit 1
fi
