variable "proxmox_endpoint" {
  type        = string
  description = "Proxmox API URL, for example https://pve.example.lan:8006/."
  validation {
    condition     = can(regex("^https://[^/]+/$", var.proxmox_endpoint))
    error_message = "The proxmox_endpoint must be https://<host>:8006/ with the trailing slash and no path."
  }
}

variable "proxmox_api_token" {
  type        = string
  sensitive   = true
  ephemeral   = true
  description = "API token of terraform@pve as <user>!<token id>=<secret> (D11). Set TF_VAR_proxmox_api_token; never put it in a file."
  validation {
    condition     = can(regex("^[^@]+@[^!]+![^=]+=.+$", var.proxmox_api_token))
    error_message = "The proxmox_api_token must look like terraform@pve!tf=<secret>."
  }
}

variable "proxmox_insecure" {
  type        = bool
  default     = false
  description = "Accept the node's self-signed certificate. Only while the node has no trusted certificate."
}

variable "proxmox_ssh_username" {
  type        = string
  default     = "terraform"
  description = "Linux user on the node that uploads snippets over SSH (T1.7)."
}

variable "proxmox_node_address" {
  type        = string
  default     = null
  description = "Address the snippet upload connects to over SSH. Null lets the provider look it up through the API."
}

variable "proxmox_ssh_key_path" {
  type        = string
  default     = "~/.ssh/proxmox_terraform_ed25519"
  description = "Private key of proxmox_ssh_username, outside the repo."
}

variable "node_name" {
  type        = string
  description = "Proxmox node the VMs run on."
}

variable "template_vm_id" {
  type        = number
  description = "VM id of the Packer template (template_vm_id in packer/debian-13)."
}

variable "cloud_init_interface" {
  type        = string
  description = "Slot of the template's cloud-init drive, from qm config <template_vm_id> after the Packer build (T2.5)."
}

variable "datastore_id" {
  type        = string
  description = "Storage for the VM disks and cloud-init drives."
}

variable "snippet_datastore_id" {
  type        = string
  description = "Storage with the snippets content type, for the cloud-init user-data."
}

variable "bridge" {
  type        = string
  description = "Bridge the VMs are attached to."
}

variable "ansible_ssh_public_keys" {
  type        = list(string)
  description = "Public keys of the ansible account (D2). The same keys as in ansible/inventory/group_vars/all/users.yml."
}

variable "servers" {
  type = map(object({
    vm_id        = optional(number)
    cores        = optional(number, 2)
    memory_mb    = optional(number, 2048)
    disk_size_gb = optional(number, 20)
    vlan_id      = optional(number)
    ipv4_address = string
    ipv4_gateway = optional(string)
    dns_servers  = optional(list(string), [])
    groups       = optional(list(string), [])
  }))
  description = "Servers in this stack, keyed by hostname. groups are Ansible groups, for example docker_hosts."

  validation {
    condition = alltrue(flatten([
      for s in values(var.servers) : [
        for g in s.groups : can(regex("^[a-z][a-z0-9_]*$", g)) && !contains(["all", "ungrouped"], g)
      ]
    ]))
    error_message = "Each group must be an Ansible group name (lowercase letters, digits and _), and not all or ungrouped."
  }
}
