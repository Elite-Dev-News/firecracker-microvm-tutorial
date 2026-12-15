#!/usr/bin/env bash
# One tap device for one microVM, plus NAT so the guest can reach the internet. Needs root.
# The CI rootfs sets its own IP from the MAC: 06:00:AC:10:00:02 -> 172.16.0.2/30, gateway 172.16.0.1.
set -euo pipefail
TAP="${TAP:-tap0}"
HOST_IFACE="${HOST_IFACE:-$(ip -j route list default | jq -r '.[0].dev')}"

ip link del "$TAP" 2>/dev/null || true
ip tuntap add dev "$TAP" mode tap
ip addr add 172.16.0.1/30 dev "$TAP"
ip link set dev "$TAP" up

# Forward + masquerade only this /30, not everything
[ "$(cat /proc/sys/net/ipv4/ip_forward)" = 1 ] || sysctl -qw net.ipv4.ip_forward=1
iptables -t nat -C POSTROUTING -s 172.16.0.0/30 -o "$HOST_IFACE" -j MASQUERADE 2>/dev/null \
  || iptables -t nat -A POSTROUTING -s 172.16.0.0/30 -o "$HOST_IFACE" -j MASQUERADE
iptables -C FORWARD -i "$TAP" -o "$HOST_IFACE" -j ACCEPT 2>/dev/null \
  || iptables -A FORWARD -i "$TAP" -o "$HOST_IFACE" -j ACCEPT
iptables -C FORWARD -i "$HOST_IFACE" -o "$TAP" -m state --state RELATED,ESTABLISHED -j ACCEPT 2>/dev/null \
  || iptables -A FORWARD -i "$HOST_IFACE" -o "$TAP" -m state --state RELATED,ESTABLISHED -j ACCEPT
ip -br addr show "$TAP"
