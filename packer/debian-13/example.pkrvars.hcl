# Copy to local.pkrvars.hcl (git-ignored) and fill in. Or set the secrets as
# PKR_VAR_proxmox_token_secret and PKR_VAR_packer_password instead.
proxmox_url          = "https://pve.example.lan:8006/api2/json"
proxmox_node         = "pve"
proxmox_token_secret = "00000000-0000-0000-0000-000000000000"

iso_file     = "local:iso/debian-13.0.0-amd64-netinst.iso"
iso_checksum = "sha256:0000000000000000000000000000000000000000000000000000000000000000"

vm_storage = "local-lvm"
bridge     = "vmbr0"

packer_password = "change-me"
