output "ipv4_addresses" {
  description = "Address of each server, by hostname."
  value       = { for name, vm in module.vm : name => vm.ipv4_address }
}

output "devel_password" {
  description = "Plain text devel password of each server, by hostname. Save it in infra.kdbx with scripts/save-devel-passwords.sh (D8, D14)."
  value       = { for name, vm in module.vm : name => vm.devel_password }
  sensitive   = true
}
