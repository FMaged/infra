variable "name" {
  type        = string
  description = "VM name and hostname. cloud-init sets the hostname once: a rename changes only the Proxmox name in place, so rebuild the VM to change the hostname."
  validation {
    condition     = can(regex("^[a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?$", var.name))
    error_message = "The name must be lowercase letters, digits and -, at most 63 characters, not starting or ending with -."
  }
}

variable "node_name" {
  type        = string
  description = "Proxmox node the VM runs on."
}

variable "vm_id" {
  type        = number
  default     = null
  description = "Proxmox VM id. Null lets Proxmox pick the next free one."
  validation {
    condition     = var.vm_id == null || (var.vm_id >= 100 && var.vm_id <= 999999999)
    error_message = "The vm_id must be between 100 and 999999999."
  }
}

variable "template_vm_id" {
  type        = number
  description = "VM id of the Packer template to clone (template_vm_id in packer/debian-13)."
}

variable "cloud_init_interface" {
  type        = string
  description = "Slot of the template's cloud-init drive, as qm config <template_vm_id> shows it, for example ide0. Another slot would add a second, empty cloud-init drive to the clone."
  validation {
    condition     = can(regex("^(ide[0-3]|sata[0-5]|scsi([0-9]|[12][0-9]|30))$", var.cloud_init_interface))
    error_message = "The cloud_init_interface must be a disk slot such as ide0, sata0 or scsi1."
  }
}

variable "cores" {
  type        = number
  default     = 2
  description = "Number of CPU cores."
  validation {
    condition     = var.cores >= 1
    error_message = "The cores must be at least 1."
  }
}

variable "memory_mb" {
  type        = number
  default     = 2048
  description = "Memory in MB."
  validation {
    condition     = var.memory_mb >= 512
    error_message = "The memory_mb must be at least 512."
  }
}

variable "disk_size_gb" {
  type        = number
  default     = 20
  description = "Size of the OS disk in GB. A clone's disk can grow but never shrink below the template's."
  validation {
    # The template disk is 10G (disk_size in packer/debian-13).
    condition     = var.disk_size_gb >= 10
    error_message = "The disk_size_gb must be at least 10, the size of the template disk."
  }
}

variable "datastore_id" {
  type        = string
  description = "Storage for the VM disk and its cloud-init drive, for example local-lvm."
}

variable "snippet_datastore_id" {
  type        = string
  description = "Storage with the snippets content type, for the cloud-init user-data, for example local."
}

variable "bridge" {
  type        = string
  description = "Bridge the VM's network card is attached to, for example vmbr0."
}

variable "vlan_id" {
  type        = number
  default     = null
  description = "VLAN tag of the network card. Null for an untagged port."
  validation {
    condition     = var.vlan_id == null || (var.vlan_id >= 1 && var.vlan_id <= 4094)
    error_message = "The vlan_id must be between 1 and 4094."
  }
}

variable "ipv4_address" {
  type        = string
  description = "IPv4 address in CIDR form, for example 192.168.10.20/24, or \"dhcp\". Changing it later only applies to a new VM: cloud-init runs once."
  validation {
    condition     = var.ipv4_address == "dhcp" || can(regex("^\\d+\\.\\d+\\.\\d+\\.\\d+/\\d+$", var.ipv4_address)) && can(cidrhost(var.ipv4_address, 0))
    error_message = "The ipv4_address must be an IPv4 address in CIDR form (a.b.c.d/nn) or \"dhcp\"."
  }
}

variable "ipv4_gateway" {
  type        = string
  default     = null
  description = "IPv4 gateway for a static address. Null with \"dhcp\"."
  validation {
    condition = (
      var.ipv4_address == "dhcp"
      ? var.ipv4_gateway == null
      : can(regex("^\\d+\\.\\d+\\.\\d+\\.\\d+$", var.ipv4_gateway)) && can(cidrhost("${var.ipv4_gateway}/32", 0))
    )
    error_message = "The ipv4_gateway must be an IPv4 address with a static ipv4_address, and null with \"dhcp\"."
  }
}

variable "dns_servers" {
  type        = list(string)
  default     = []
  description = "IPv4 DNS servers. Empty takes them from DHCP."
  validation {
    condition = alltrue([
      for s in var.dns_servers : can(regex("^\\d+\\.\\d+\\.\\d+\\.\\d+$", s)) && can(cidrhost("${s}/32", 0))
    ])
    error_message = "Each of the dns_servers must be an IPv4 address."
  }
}

variable "ansible_ssh_public_keys" {
  type        = list(string)
  description = "Public keys cloud-init puts on the ansible account (D2, D7). More than one only while a key is being rotated. cloud-init runs once, so a change reaches only a new VM; on existing VMs the users role changes the keys."
  validation {
    condition     = length(var.ansible_ssh_public_keys) > 0
    error_message = "Give at least one key in ansible_ssh_public_keys."
  }
  validation {
    condition     = alltrue([for k in var.ansible_ssh_public_keys : startswith(k, "ssh-ed25519 ")])
    error_message = "Each of the ansible_ssh_public_keys must be an ed25519 public key (ssh-ed25519 ...), D6."
  }
}

variable "tags" {
  type        = list(string)
  default     = []
  description = "Proxmox tags on the VM."
  validation {
    condition     = alltrue([for t in var.tags : can(regex("^[a-z0-9_][a-z0-9_.+-]*$", t))])
    error_message = "Each of the tags must be lowercase letters, digits, and _ . + -, not starting with . + or -."
  }
}
