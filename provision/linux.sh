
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

# Leave eth0 up for Vagrant SSH. Reload only the internal interfaces.
for nic in eth1 eth2; do
    if ifquery --state "$nic" >/dev/null 2>&1; then
        ifdown "$nic"
    fi
done

cat > /etc/network/interfaces <<'EOF'
auto lo
iface lo inet loopback

auto eth0
iface eth0 inet dhcp
EOF

case "$(hostname -s)" in
    gateway)
        cat >> /etc/network/interfaces <<'EOF'

auto eth1
iface eth1 inet static
    address 192.168.10.1/24

auto eth2
iface eth2 inet static
    address 192.168.20.1/24
EOF
        ifup eth1 eth2
        ;;
    client-a)
        cat >> /etc/network/interfaces <<'EOF'

auto eth1
iface eth1 inet dhcp
EOF
        # Keep provisioning while the client waits for a DHCP offer.
        systemd-run --no-block ifup eth1
        ;;
    client-b)
        cat >> /etc/network/interfaces <<'EOF'

auto eth1
iface eth1 inet static
    address 192.168.20.2/24
EOF
        ifup eth1
        ;;
esac

# Configure DNS
echo "nameserver 1.1.1.1" > /etc/resolv.conf
echo "LINUX: DNS configured"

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
