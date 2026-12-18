# Connect

![Packet Tracer diagram showing one gateway connecting the Internet to subnets A and B](./diagram.webp)

## Overview

Connect extends Add-VM to build a two-office network with Vagrant and VirtualBox.<br>
Each office will have its own subnet and one Debian client. A shared gateway will route traffic between offices and provide Internet access through NAT.<br>
The gateway will also provide DHCP for subnet A, resolve internal names for both offices and filter traffic between them.

## Addressing plan

Each office gets a separate range of IPv4 addresses. The **CIDR prefix** `/24` means the first 24 bits identify the network. In these two ranges, that leaves the last number for devices.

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

An IPv4 address has 32 bits. A `/24` leaves 8 bits for hosts, giving each office `2⁸ = 256` addresses. The network address (`.0`) identifies the subnet, and the broadcast address (`.255`) reaches all devices on that subnet. That leaves **254 usable addresses** per office.

Each office initially needs two addresses, one for the gateway interface (`.1`) and one for the client (`.2`). A smaller subnet would also work. We chose `/24` for both offices so we can use the same numbering scheme and add up to 252 more devices per office without changing the subnet mask.
