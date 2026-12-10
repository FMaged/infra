output "ipv4_addresses" {
  description = "Address of each server, by hostname."
  value       = { for name, vm in module.vm : name => vm.ipv4_address }
}

output "devel_password" {
  description = "Plain text devel password of each server, by hostname. Save it in the password manager: terraform output -json devel_password (D8)."
  value       = { for name, vm in module.vm : name => vm.devel_password }
  sensitive   = true
}
