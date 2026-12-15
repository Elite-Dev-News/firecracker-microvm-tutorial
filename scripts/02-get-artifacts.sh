#!/usr/bin/env bash
# Download Firecracker, the official CI guest kernel and the Ubuntu rootfs, then build a writable ext4 disk.
# Based on docs/getting-started.md (v1.18). Run as root (or with sudo) so the disk image gets root-owned files.
set -euo pipefail
ARCH="$(uname -m)"
FC_VERSION="${FC_VERSION:-v1.18.0}"

# 1. Firecracker + jailer from the GitHub release
curl -fsSL "https://github.com/firecracker-microvm/firecracker/releases/download/${FC_VERSION}/firecracker-${FC_VERSION}-${ARCH}.tgz" | tar -xz --no-same-owner
mv "release-${FC_VERSION}-${ARCH}/firecracker-${FC_VERSION}-${ARCH}" firecracker
mv "release-${FC_VERSION}-${ARCH}/jailer-${FC_VERSION}-${ARCH}" jailer
rm -rf "release-${FC_VERSION}-${ARCH}"

# 2. Newest CI kernel + Ubuntu rootfs (the date prefix changes with every CI build, so discover it)
S3="https://s3.amazonaws.com/spec.ccfc.min"
PREFIX=$(curl -fsSL "${S3}?list-type=2&prefix=firecracker-ci/&delimiter=/" \
  | grep -oP "(?<=<Prefix>)firecracker-ci/[0-9]{8}-[0-9a-f]+-0/(?=</Prefix>)" | sort | tail -1)
KERNEL_KEY=$(curl -fsSL "${S3}?list-type=2&prefix=${PREFIX}${ARCH}/vmlinux-" \
  | grep -oP "(?<=<Key>)${PREFIX}${ARCH}/vmlinux-[0-9]+\.[0-9]+\.[0-9]{1,3}(?=</Key>)" | sort -V | tail -1)
ROOTFS_KEY=$(curl -fsSL "${S3}?list-type=2&prefix=${PREFIX}${ARCH}/ubuntu-" \
  | grep -oP "(?<=<Key>)${PREFIX}${ARCH}/ubuntu-[0-9]+\.[0-9]+\.squashfs(?=</Key>)" | sort -V | tail -1)
curl -fsSL -o vmlinux "${S3}/${KERNEL_KEY}"
curl -fsSL -o rootfs.squashfs "${S3}/${ROOTFS_KEY}"
echo "kernel: $(basename "$KERNEL_KEY")  rootfs: $(basename "$ROOTFS_KEY")"

# 3. squashfs is read-only; Firecracker needs a writable block device -> copy it into an ext4 image
rm -rf squashfs-root
unsquashfs -q -no-progress rootfs.squashfs
ssh-keygen -q -t ed25519 -f vm_key -N ""
mkdir -p squashfs-root/root/.ssh
cp vm_key.pub squashfs-root/root/.ssh/authorized_keys
truncate -s 1G rootfs.ext4
mkfs.ext4 -q -d squashfs-root -F rootfs.ext4
rm -rf squashfs-root rootfs.squashfs
ls -lh firecracker jailer vmlinux rootfs.ext4
