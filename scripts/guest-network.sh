#!/usr/bin/env bash
# The CI rootfs gives eth0 an address but no default route or DNS. Add both inside the guest.
set -euo pipefail
"$(dirname "$0")/vm-ssh.sh" 'ip route add default via 172.16.0.1 dev eth0 && echo "nameserver 1.1.1.1" > /etc/resolv.conf'
