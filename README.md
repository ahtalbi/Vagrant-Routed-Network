# Connect

![Packet Tracer diagram showing one gateway connecting the Internet to subnets A and B](./diagram.webp)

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
