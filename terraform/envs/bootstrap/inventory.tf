locals {
  groups = distinct(flatten([for s in values(var.servers) : s.groups]))

  inventory = {
    all = {
      hosts = {
        for name, vm in module.vm : name => {
          ansible_host        = vm.ipv4_address
          devel_password_hash = vm.devel_password_hash
        }
      }
      children = {
        for g in local.groups : g => {
          hosts = { for name, s in var.servers : name => {} if contains(s.groups, g) }
        }
      }
    }
  }
}

# Sensitive file: it holds the devel password hashes (D8). Git-ignored.
resource "local_sensitive_file" "inventory" {
  filename        = "${path.root}/../../../ansible/inventory/${basename(abspath(path.root))}/hosts.yml"
  file_permission = "0600"
  content         = yamlencode(local.inventory)
}
