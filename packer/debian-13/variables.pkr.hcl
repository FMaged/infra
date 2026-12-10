variable "proxmox_url" {
  type        = string
  description = "Proxmox API URL, for example https://pve.example.lan:8006/api2/json."
  validation {
    condition     = can(regex("^https://.+/api2/json$", var.proxmox_url))
    error_message = "The proxmox_url must be https://<host>:8006/api2/json."
  }
}

variable "proxmox_node" {
  type        = string
  description = "Name of the Proxmox node that runs the build."
}

variable "proxmox_insecure_skip_tls_verify" {
  type        = bool
  default     = false
  description = "Accept the node's self-signed certificate. Only while the node has no trusted certificate."
}

variable "proxmox_token_id" {
  type        = string
  default     = "packer@pve!build"
  description = "API token id of the packer@pve user (D11)."
}

variable "proxmox_token_secret" {
  type        = string
  sensitive   = true
  description = "API token secret. Set PKR_VAR_proxmox_token_secret or put it in the git-ignored local.pkrvars.hcl."
}

variable "iso_url" {
  type        = string
  description = "Debian 13 netinst ISO URL. A point release moves from debian-cd/current/ to cdimage/archive/<version>/ when the next one comes out; change the URL and iso_checksum together."
  validation {
    condition     = can(regex("^https://.+\\.iso$", var.iso_url))
    error_message = "The iso_url must be an https URL of an .iso file."
  }
}

variable "iso_storage_pool" {
  type        = string
  default     = "local"
  description = "Storage on the node that Packer uploads the ISO to. It must allow the ISO content type."
}

variable "iso_checksum" {
  type        = string
  description = "Checksum of the ISO from the Debian site, as sha256:<hex>."
  validation {
    condition     = can(regex("^sha256:[0-9a-f]{64}$", var.iso_checksum))
    error_message = "The iso_checksum must be sha256:<64 hex digits>, never none."
  }
}

variable "vm_storage" {
  type        = string
  default     = "local-lvm"
  description = "Storage for the build VM's disk and the template's cloud-init drive."
}

variable "bridge" {
  type        = string
  default     = "vmbr0"
  description = "Bridge the build VM is attached to. It needs DHCP and must reach the machine running Packer (preseed over HTTP)."
}

variable "template_vm_id" {
  type        = number
  default     = 9000
  description = "VM id of the template."
}

variable "template_name" {
  type        = string
  default     = "debian-13-golden"
  description = "Name of the template that Terraform clones."
}

variable "cores" {
  type    = number
  default = 2
}

variable "memory" {
  type        = number
  default     = 2048
  description = "Memory of the build VM in MB."
}

variable "disk_size" {
  type        = string
  default     = "10G"
  description = "Disk of the template. Keep it small: Terraform can grow a clone's disk, never shrink it."
}
