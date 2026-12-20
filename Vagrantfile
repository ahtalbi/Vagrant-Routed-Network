Vagrant.configure("2") do |config|
    key = File.expand_path("~/.ssh/ssh_key_vm")
    
    unless File.exist?(key) && File.exist?("#{key}.pub")
        raise "SSH key setup failed" unless system("bash", File.join(__dir__, "setup.sh"))
    end

    # on apple silicon we can use ARM64 Debian box
    config.vm.box = "debian/bookworm64"
    config.vm.box_version = "12.20250126.1"
    config.vm.provision "linux", type: "shell", path: "provision/linux.sh"

    config.vm.provider "virtualbox" do |virtualbox|
        virtualbox.memory = 2048
        virtualbox.cpus = 2
    end

    config.vm.define "gateway" do |gateway|
        gateway.vm.hostname = "gateway"
        gateway.vm.network "private_network", virtualbox__intnet: "subnet-a", auto_config: false, ip: "192.168.10.1"
        gateway.vm.network "private_network", virtualbox__intnet: "subnet-b", auto_config: false, ip: "192.168.20.1"
        gateway.vm.provider "virtualbox" do |vb|
            vb.name = "connect-gateway"
        end
        gateway.vm.provision "routing", type: "shell", path: "provision/gateway.sh"
        gateway.vm.provision "dhcp", type: "shell", path: "provision/dhcp.sh"
        gateway.vm.provision "dns", type: "shell", path: "provision/dns.sh"
    end

    config.vm.define "client-a" do |client_a|
        client_a.vm.hostname = "client-a"
        client_a.vm.network "private_network", virtualbox__intnet: "subnet-a", auto_config: false, type: "dhcp", mac: "020000100002"
        client_a.vm.provider "virtualbox" do |vb|
            vb.name = "connect-client-a"
        end
    end

    config.vm.define "client-b" do |client_b|
        client_b.vm.hostname = "client-b"
        client_b.vm.network "private_network", virtualbox__intnet: "subnet-b", auto_config: false, ip: "192.168.20.2"
        client_b.vm.provider "virtualbox" do |vb|
            vb.name = "connect-client-b"
        end
    end

    config.vm.provision "login", type: "shell", path: "provision/login.sh", env: { "PUBLIC_KEY" => File.read("#{key}.pub").strip }
    config.vm.provision "diagnostics", type: "shell", inline: "apt-get install -y dnsutils tcpdump curl"
    config.vm.provision "verify", type: "shell", path: "provision/verify.sh"
end
