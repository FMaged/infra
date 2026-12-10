output "name" {
  description = "VM name and hostname."
  value       = var.name
}

output "devel_password" {
  description = "Plain text devel password, for the password manager (D8)."
  value       = random_password.devel.result
  sensitive   = true
}

output "devel_password_hash" {
  description = "bcrypt hash of the devel password, for the inventory variable devel_password_hash."
  # The bcrypt_hash attribute stays the same between plans; the bcrypt() function would not.
  value     = random_password.devel.bcrypt_hash
  sensitive = true
}
