#!/usr/bin/env bash
# ssh into the guest at 172.16.0.2 with the key 02-get-artifacts.sh put on the disk.
exec ssh -i vm_key -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR "root@${VM_IP:-172.16.0.2}" "$@"
