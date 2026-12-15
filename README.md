# Firecracker microVM tutorial (v1.18): boot, network, snapshot, sandbox, jailer

The full code from the Elite Dev News video **Firecracker MicroVM Tutorial for Beginners – Boot a VM in 1 Second**.

Video: https://youtu.be/wUgx6TyzV6w

Seven small bash scripts that take you from "does my machine have KVM?" to a booted Ubuntu microVM with a network,
snapshots that restore in milliseconds, a throwaway sandbox for untrusted (for example AI-generated) Python code, and the
same VM started the production way inside the jailer.

Tested with **Firecracker v1.18.0** on an x86_64 Linux host with KVM, the official CI guest kernel **6.18.65** and the
CI **Ubuntu 24.04** rootfs. Measured on our machine: SSH answered about 1.2 s after starting Firecracker
(guest `systemd-analyze`: 593 ms kernel + 295 ms userspace), and a snapshot restore call took 14 ms.

## You need

- Linux with KVM and read/write access to `/dev/kvm` (`scripts/01-check-host.sh` checks it). Cloud VMs need nested
  virtualization or a bare-metal instance.
- root (or sudo) for the disk image, the tap network and the jailer.
- `curl`, `jq`, `ssh`, `ssh-keygen`, `unsquashfs` (squashfs-tools), `mkfs.ext4` (e2fsprogs), `ip` (iproute2), `iptables`.

## Run it

```bash
git clone https://github.com/Elite-Dev-News/firecracker-microvm-tutorial
cd firecracker-microvm-tutorial
./scripts/01-check-host.sh
sudo ./scripts/02-get-artifacts.sh        # firecracker, jailer, vmlinux, rootfs.ext4, vm_key (about a minute)
sudo ./scripts/03-host-network.sh         # tap0 = 172.16.0.1/30 + NAT for that range only

# terminal 1: Firecracker waits for instructions on a socket
sudo ./firecracker --api-sock /tmp/firecracker.socket

# terminal 2: configure + boot with REST calls, then log in
sudo ./scripts/04-boot-api.sh
sudo ./scripts/guest-network.sh           # default route + DNS inside the guest
sudo ./scripts/vm-ssh.sh                  # root@172.16.0.2
```

The CI rootfs gives itself an IP from its MAC address: `06:00:AC:10:00:02` becomes `172.16.0.2/30`.

### One config file instead of the API

```bash
sudo rm -f /tmp/firecracker.socket
sudo ./firecracker --no-api --config-file config/vm_config.json
```

A reboot inside the guest ends the Firecracker process (exit code 0). Start a new process to boot again.

### Snapshot and restore

```bash
sudo ./scripts/05-snapshot.sh             # pause + vm.snap (CPU/device state, ~25 KB) + vm.mem (all guest RAM)
sudo pkill -x firecracker
sudo ./firecracker --api-sock /tmp/firecracker-restore.socket    # terminal 1
sudo ./scripts/06-restore.sh              # terminal 2: load + resume
```

After a restore the guest clock carries on from the moment of the snapshot. Fix it with NTP/chrony or the
`clock_realtime` option on load. Restoring one snapshot many times clones its random state and IDs.

### A sandbox for untrusted code

```bash
sudo ./scripts/sandbox.sh examples/hello.py
sudo ./scripts/sandbox.sh examples/evil.py              # tries to find a key, reach the internet, wipe the disk
sudo TIMEOUT=3 ./scripts/sandbox.sh examples/busyloop.py
```

Each run gets a fresh copy of the disk, a host-only tap (no NAT, so no internet), 1 vCPU, 256 MiB, a timeout, and
everything is deleted afterwards. **This is a teaching sketch, not a hardened product**: real sandboxes also run inside the
jailer, use cgroups and rate limiters, and never trust the guest.

### The jailer

```bash
sudo ./scripts/07-jailer.sh
```

The jailer copies nothing for you: the script copies the kernel and disk into `/srv/jailer/firecracker/demo/root`, then
the jailer starts Firecracker in that chroot, in new namespaces, as uid 1000, with seccomp filters on every thread.

## Chapters → code

| Chapter | Code |
| --- | --- |
| What a Firecracker microVM is | — |
| Requirements: Linux, KVM, /dev/kvm | `scripts/01-check-host.sh` |
| Download Firecracker, kernel, rootfs | `scripts/02-get-artifacts.sh` |
| Start Firecracker with an API socket | `./firecracker --api-sock /tmp/firecracker.socket` |
| Configure and boot with the REST API | `scripts/04-boot-api.sh`, `scripts/vm-ssh.sh` |
| Networking: tap, NAT, guest IP | `scripts/03-host-network.sh`, `scripts/guest-network.sh` |
| Config file mode | `config/vm_config.json` |
| Snapshots | `scripts/05-snapshot.sh`, `scripts/06-restore.sh` |
| Sandbox for untrusted code | `scripts/sandbox.sh`, `examples/` |
| The jailer | `scripts/07-jailer.sh` |

## Notes

- The v1.18 getting-started guide sets the host FORWARD policy to ACCEPT; `03-host-network.sh` only forwards the
  VM's own /30.
- firectl, firecracker-go-sdk and firecracker-containerd were archived in November 2026; this repo talks to the API with
  plain curl.
- Firecracker is © Amazon.com, Inc., Apache-2.0. This repo is not affiliated with AWS or the Firecracker project.

## License

MIT
