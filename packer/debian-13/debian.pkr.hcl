packer {
  required_version = ">= 1.11.0"
  required_plugins {
    proxmox = {
      source  = "github.com/hashicorp/proxmox"
      version = "= 1.2.4"
    }
  }
}

locals {
  build_date = formatdate("YYYY-MM-DD hh:mm ZZZ", timestamp())
}

# Throwaway: the packer user is deleted at the end of the build (D10).
local "packer_password" {
  expression = uuidv4()
  sensitive  = true
}

source "proxmox-iso" "debian13" {
  proxmox_url              = var.proxmox_url
  insecure_skip_tls_verify = var.proxmox_insecure_skip_tls_verify
  username                 = var.proxmox_token_id
  token                    = var.proxmox_token_secret
  node                     = var.proxmox_node

  vm_id                = var.template_vm_id
  vm_name              = var.template_name
  template_description = "Debian 13 golden image, built ${local.build_date} by Packer from packer/debian-13."

  boot_iso {
    type  = "ide"
    index = 2
    # Packer downloads the ISO, checks the checksum, and uploads it to the node.
    iso_url          = var.iso_url
    iso_checksum     = var.iso_checksum
    iso_storage_pool = var.iso_storage_pool
    unmount          = true
  }
  # Disk first: it is empty on the first boot, so the ISO starts the installer,
  # and the installer's reboot starts the installed system instead of a second install.
  boot = "order=scsi0;ide2"

  os              = "l26"
  cpu_type        = "x86-64-v2-AES" # clones can move between nodes with different CPUs
  cores           = var.cores
  memory          = var.memory
  qemu_agent      = true
  scsi_controller = "virtio-scsi-single"

  disks {
    type         = "scsi"
    disk_size    = var.disk_size
    storage_pool = var.vm_storage
  }

  network_adapters {
    model  = "virtio"
    bridge = var.bridge
  }

  cloud_init              = true
  cloud_init_storage_pool = var.vm_storage

  # bcrypt() makes a new salt on every build; that is fine, the user is deleted.
  http_content = {
    "/preseed.cfg" = templatefile("http/preseed.cfg", { # read from this folder, unlike script paths
      packer_password_hash = bcrypt(local.packer_password)
    })
  }
  # Long enough for SeaBIOS to try the empty disk before it reaches the ISO's menu.
  boot_wait = "10s"
  boot_command = [
    "<esc><wait>",
    "auto url=http://{{ .HTTPIP }}:{{ .HTTPPort }}/preseed.cfg",
    " hostname=debian domain=localdomain<enter>",
  ]

  ssh_username = "packer"
  ssh_password = local.packer_password
  ssh_timeout  = "30m"
}

build {
  sources = ["source.proxmox-iso.debian13"]

  # cleanup.sh deletes the packer user it is logged in as, so Packer can neither
  # remove the uploaded script nor expect the session to end cleanly.
  provisioner "shell" {
    script            = "${path.root}/scripts/cleanup.sh"
    execute_command   = "sudo -E bash '{{ .Path }}'"
    skip_clean        = true
    expect_disconnect = true
  }
}
