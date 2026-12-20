# Troubleshooting log

## 1. The Vagrantfile defined one VM

The Vagrantfile still defined only the Add-VM machine. I checked the file, added the gateway and both clients, and ran `vagrant status`. It then listed all three.

## 2. The DNS install stopped

I wrote the DNS settings before installing dnsmasq. The installer found the file and asked which version to keep. I installed dnsmasq first, then wrote the settings. The next clean build finished, and Client A got its reserved IP.

## 3. Each VM needed different network settings

Vagrant runs `linux.sh` on all three VMs. The original script tried to set the same static IP on whichever VM ran it. I added `if` and `elif` checks for the hostname. Now the gateway gets two static IPs, Client A asks DHCP for an IP, and Client B gets one static IP. I checked the addresses with `ip -br addr`.
