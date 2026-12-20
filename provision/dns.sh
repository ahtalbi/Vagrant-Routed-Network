#!/bin/bash
set -euo pipefail
apt-get install -y dnsmasq

cat > /etc/dnsmasq.conf <<'CONFIG'
interface=eth1
interface=eth2
bind-dynamic
no-hosts
no-resolv
server=1.1.1.1
host-record=client-a,192.168.10.2
host-record=client-b,192.168.20.2
conf-file=/etc/connect-dhcp.conf
CONFIG

dnsmasq --test
systemctl enable dnsmasq
systemctl restart dnsmasq
