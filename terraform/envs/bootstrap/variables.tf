variable "node_name" {
  type        = string
  description = "Proxmox node the VMs run on."
}

variable "template_vm_id" {
  type        = number
  description = "VM id of the Packer template (template_vm_id in packer/debian-13)."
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
