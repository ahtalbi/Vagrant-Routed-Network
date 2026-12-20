# Connect

![Connect network diagram with subnet, gateway, and client addresses](./diagram.png)

## Overview

Connect extends Add-VM to build a two-office network with Vagrant and VirtualBox.<br>
Each office will have its own subnet and one Debian client. A shared gateway will route traffic between offices and provide Internet access through NAT.<br>
The gateway will also provide DHCP for subnet A, resolve internal names for both offices and filter traffic between them.

## Addressing plan

Each office gets a separate range of IPv4 addresses. The **CIDR (Classless Inter-Domain Routing) prefix** `/24` means the first 24 bits identify the network. In these two ranges, that leaves the last number for devices.

| Addressing detail | Subnet A | Subnet B |
| --- | --- | --- |
| CIDR range | `192.168.10.0/24` | `192.168.20.0/24` |
| Subnet mask | `255.255.255.0` | `255.255.255.0` |
| Network address | `192.168.10.0` | `192.168.20.0` |
| First usable address | `192.168.10.1` | `192.168.20.1` |
| Last usable address | `192.168.10.254` | `192.168.20.254` |
| Broadcast address | `192.168.10.255` | `192.168.20.255` |
| Usable host addresses | 254 | 254 |

### Why the ranges do not overlap

Every address in subnet A starts with `192.168.10`, while every address in subnet B starts with `192.168.20`. Both clients can use `.2` because their full addresses are different. When client A sends a packet to `192.168.20.2`, it sees that the destination is outside its own subnet and forwards the packet to its gateway at `192.168.10.1`.

### Why we chose /24 for both offices

Simply because in our the subject we don't have specific number how much emloyes or potential pc's are gonna be in the subnet that's why i choose cidr /24 that's it which is netmask of 255.255.255.0.

### Gateway and client addresses

The gateway will have three network interfaces. Its Internet interface will get its address from VirtualBox NAT. Each office will connect to a separate internal interface with a fixed address.

| Setting | Subnet A | Subnet B |
| --- | --- | --- |
| Gateway interface | `192.168.10.1/24` | `192.168.20.1/24` |
| Client | `client-a` | `client-b` |
| Client address | `192.168.10.2/24` | `192.168.20.2/24` |
| Assignment method | DHCP reservation | Static configuration |
| Client's default gateway | `192.168.10.1` | `192.168.20.1` |
| Client's DNS server | `192.168.10.1` | `192.168.20.1` |

Each client will use the same address for two jobs. The gateway forwards packets to other networks, and its DNS service answers questions such as “What is the IP address of client-b?”

### DHCP reservation and pool

The gateway will serve DHCP only on subnet A. We will give client A's internal network adapter the same MAC address on every Vagrant rebuild. The DHCP server will use that identifier to choose the address.

| Who requests an address on subnet A? | What the DHCP server will offer |
| --- | --- |
| Client A with MAC `02:00:00:10:00:02` | The reserved address `192.168.10.2` |
| Other clients | An available address from `192.168.10.100` through `192.168.10.199` |

This pool provides 100 automatic leases. Starting at .100 keeps the gateway (.1) and client A (.2) outside the pool, so another client cannot receive either address from it. Client B will get its settings directly from provisioning.

## Build and test

Run `vagrant up` to build the lab. Vagrant uses adapter `eth0` for SSH into each VM. The clients use `eth1` to reach their lab gateway.

### Where each provisioner runs

| Provisioner | Gateway | Client A | Client B | What it does |
| --- | :---: | :---: | :---: | --- |
| `provision/linux.sh` | ✓ | ✓ | ✓ | Sets up Linux and uses the VM's hostname to pick its network settings |
| `provision/login.sh` | ✓ | ✓ | ✓ | Configures users, permissions, and SSH |
| `diagnostics` | ✓ | ✓ | ✓ | Installs `dig`, `tcpdump`, and `curl` |
| `provision/verify.sh` | ✓ | ✓ | ✓ | Checks the Add-VM login and permissions setup |
| `provision/gateway.sh` | ✓ | | | Configures routing, NAT, and the firewall |
| `provision/dhcp.sh` | ✓ | | | Defines the DHCP pool and Client A's reservation |
| `provision/dns.sh` | ✓ | | | Starts dnsmasq with the DHCP settings and both DNS records |

In the Vagrantfile, `config.vm.provision` applies to all three VMs, and `gateway.vm.provision` applies only to the gateway. For example, Client A runs `linux.sh` to ask for an IP address. The gateway runs dnsmasq to give Client A its reserved address.

### Network checks

The gateway answers DNS on both internal interfaces. It knows `client-a` and `client-b` from its dnsmasq configuration and forwards external queries to `1.1.1.1`. DHCP runs on subnet A only.

The firewall drops forwarded traffic by default. Between offices it allows IPv4 ICMP and SSH on TCP port 22 in both directions. It also permits replies to allowed traffic and lets both offices reach the Internet through NAT on the gateway.

```bash
vagrant status
vagrant ssh gateway -c 'ip -4 route; sudo nft list ruleset'
vagrant ssh client-a -c 'ip -br link show eth1; ip -br -4 addr show eth1'
vagrant ssh client-a -c 'sudo ifdown eth1 && sudo ifup eth1 && ip -br -4 addr show eth1'
vagrant ssh client-a -c 'ip -4 route get 1.1.1.1; ping -c 2 1.1.1.1'
vagrant ssh client-b -c 'ip -4 route get 1.1.1.1; ping -c 2 1.1.1.1'
vagrant ssh client-a -c 'getent hosts client-b; ping -c 2 client-b'
vagrant ssh client-b -c 'ping -c 2 client-a'
vagrant ssh client-a -c 'dig @192.168.10.1 client-b'
vagrant ssh client-a -c 'ssh-keyscan -T 3 client-b'
```

The route to `1.1.1.1` should say `via 192.168.10.1 dev eth1` on Client A and `via 192.168.20.1 dev eth1` on Client B. A line like `192.168.20.0/24 dev eth2` on the gateway means it can send packets to that subnet directly through `eth2`.

To demonstrate a blocked service, start a temporary HTTP server on Client B with `python3 -m http.server 8080 --bind 192.168.20.2`. In another terminal, use `vagrant ssh client-b -c 'ss -ltn sport = :8080'` to show it is listening. Then run `vagrant ssh client-a -c 'curl --max-time 3 http://192.168.20.2:8080/'`. The connection should time out. Stop the HTTP server with Ctrl+C.
