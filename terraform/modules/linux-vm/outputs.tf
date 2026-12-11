output "vm_id" {
  description = "Proxmox VM id."
  value       = proxmox_virtual_environment_vm.this.vm_id
}

output "name" {
  description = "VM name and hostname."
  value       = var.name
}

output "ipv4_address" {
  description = "Address Ansible connects to: the static address, or with DHCP the first one the guest agent reports."
  value = (
    var.ipv4_address == "dhcp"
    ? try([for a in flatten(proxmox_virtual_environment_vm.this.ipv4_addresses) : a if !startswith(a, "127.")][0], null)
    : split("/", var.ipv4_address)[0]
  )
}

output "devel_password" {
  description = "Plain text devel password, to save in infra.kdbx (D8, D14)."
  value       = random_password.devel.result
  sensitive   = true
}

output "devel_password_hash" {
  description = "bcrypt hash of the devel password, for the inventory variable devel_password_hash."
  # The bcrypt_hash attribute stays the same between plans; the bcrypt() function would not.
  value     = random_password.devel.bcrypt_hash
  sensitive = true
}
