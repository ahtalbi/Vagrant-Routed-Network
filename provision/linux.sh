
#!/bin/bash

# Configure file to fail if error happend -e (errexit) -- -u (nounset) -- -o pipefail
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive
echo "LINUX: setup started"

# Configure users
echo "root:123" | chpasswd
if ! id ahmed >/dev/null 2>&1; then
    useradd -m -s /bin/bash ahmed
fi
echo "ahmed:123" | chpasswd
echo "LINUX: users configured"

# Stop the default interfaces
if ifquery --state eth1 >/dev/null 2>&1; then
    ifdown eth1
fi

if ifquery --state eth2 >/dev/null 2>&1; then
    ifdown eth2
fi

cat > /etc/network/interfaces <<'EOF'
auto lo
iface lo inet loopback

auto eth0
iface eth0 inet dhcp
EOF

vm_name=$(hostname -s)

if [ "$vm_name" != "gateway" ]; then
    cat > /etc/dhcp/dhclient-enter-hooks.d/connect-management <<'EOF'
if [ "$interface" = "eth0" ]; then
    unset new_routers new_rfc3442_classless_static_routes new_domain_name_servers
    make_resolv_conf() { :; }
fi
EOF
    ip -4 route flush default dev eth0
    echo 'net.ipv6.conf.eth0.accept_ra=0' > /etc/sysctl.d/90-connect-client.conf
    sysctl -p /etc/sysctl.d/90-connect-client.conf
    ip -6 route flush default dev eth0
fi

if [ "$vm_name" = "gateway" ]; then
    cat >> /etc/network/interfaces <<'EOF'
auto eth1
iface eth1 inet static
    address 192.168.10.1/24

auto eth2
iface eth2 inet static
    address 192.168.20.1/24
EOF
    ifup eth1 eth2
    echo "nameserver 1.1.1.1" > /etc/resolv.conf
elif [ "$vm_name" = "client-a" ]; then
    cat >> /etc/network/interfaces <<'EOF'
auto eth1
iface eth1 inet dhcp
EOF
    ifup eth1
elif [ "$vm_name" = "client-b" ]; then
    cat >> /etc/network/interfaces <<'EOF'

auto eth1
iface eth1 inet static
    address 192.168.20.2/24
    gateway 192.168.20.1
EOF
    ifup eth1
    echo "nameserver 192.168.20.1" > /etc/resolv.conf
fi

# Create custom service script
cat > /home/myservice.sh <<'EOF'
#!/bin/bash

count=1

while true; do
    echo "At ($(date)) the count is $count"
    count=$((count + 1))
    sleep 3
done
EOF
chmod 755 /home/myservice.sh

# Create systemd unit
cat > /etc/systemd/system/myservice.service <<'EOF'
[Service]
ExecStart=/home/myservice.sh
Restart=always

[Install]
WantedBy=multi-user.target
EOF

# Enable and start service
systemctl daemon-reload
systemctl enable myservice.service
systemctl restart myservice.service
echo "LINUX: configuration completed"
