terraform {
  required_providers {
    libvirt = {
      source  = "dmacvicar/libvirt"
      version = "0.8.3"
    }
  }
}

provider "libvirt" {
  uri = "qemu:///system"
}

resource "libvirt_volume" "base" {
  name   = "ubuntu-base.qcow2"
  pool   = "default"
  source = "https://cloud-images.ubuntu.com/noble/current/noble-server-cloudimg-amd64.img"
  format = "qcow2"
}

resource "libvirt_volume" "disk" {
  name           = "web-vm.qcow2"
  pool           = "default"
  base_volume_id = libvirt_volume.base.id
  size           = 10 * 1024 * 1024 * 1024
}

resource "libvirt_cloudinit_disk" "init" {
  name      = "web-vm-init.iso"
  pool      = "default"
  user_data = <<-EOT
    #cloud-config
    ssh_pwauth: false
    ssh_authorized_keys:
      - ${trimspace(file(pathexpand("~/.ssh/id_ed25519.pub")))}
  EOT
}

resource "libvirt_domain" "web" {
  name      = "web-vm"
  memory    = 2048
  vcpu      = 2
  cloudinit = libvirt_cloudinit_disk.init.id

  disk {
    volume_id = libvirt_volume.disk.id
  }

  network_interface {
    network_name   = "default"
    wait_for_lease = true
  }

  console {
    type        = "pty"
    target_port = "0"
  }
}

output "ip" {
  value = libvirt_domain.web.network_interface[0].addresses
}
