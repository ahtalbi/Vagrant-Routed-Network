#!/bin/bash
set -euo pipefail

# dnsmasq reads this file when dns.sh starts the service.
cat > /etc/connect-dhcp.conf <<'CONFIG'
no-dhcp-interface=eth2
dhcp-range=192.168.10.100,192.168.10.199,255.255.255.0,12h
dhcp-host=02:00:00:10:00:02,192.168.10.2
dhcp-option=option:router,192.168.10.1
dhcp-option=option:dns-server,192.168.10.1
CONFIG
