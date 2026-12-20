#!/bin/bash
set -euo pipefail

apt-get update
apt-get install -y nftables

echo 'net.ipv4.ip_forward=1' > /etc/sysctl.d/90-connect.conf
sysctl -p /etc/sysctl.d/90-connect.conf

cat > /etc/nftables.conf <<'RULES'
#!/usr/sbin/nft -f
flush ruleset

table inet connect {
    chain forward {
        type filter hook forward priority filter; policy drop;
        ct state established,related accept

        # Both offices may reach the Internet through eth0.
        iifname { "eth1", "eth2" } oifname "eth0" meta nfproto ipv4 accept

        # The only new traffic allowed between offices is ping and SSH.
        iifname "eth1" oifname "eth2" ip protocol icmp accept
        iifname "eth2" oifname "eth1" ip protocol icmp accept
        iifname "eth1" oifname "eth2" ip protocol tcp tcp dport 22 accept
        iifname "eth2" oifname "eth1" ip protocol tcp tcp dport 22 accept
    }
}

table ip connect_nat {
    chain postrouting {
        type nat hook postrouting priority srcnat; policy accept;
        oifname "eth0" ip saddr { 192.168.10.0/24, 192.168.20.0/24 } counter masquerade
    }
}
RULES

nft -c -f /etc/nftables.conf
systemctl enable nftables
systemctl restart nftables
