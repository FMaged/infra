# PLACEHOLDERS: the Proxmox node isn't set up yet (2026-12-10).
# Change every value to the real one before the first apply (T3.7).
proxmox_endpoint     = "https://pve.example.lan:8006/"
node_name            = "pve"
template_vm_id       = 9000
cloud_init_interface = "ide0" # read the real slot with qm config 9000 (T2.5)
datastore_id         = "local-lvm"
snippet_datastore_id = "local"
bridge               = "vmbr0"

# Public, not secret. The private key is ~/.ssh/ansible_ed25519 (T1.3).
ansible_ssh_public_keys = [
  "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIJDrm9yhg4hRn6Gxgpgm6UK7OjhW7bqjDuUNlM6t1yIu ansible@infra",
]
