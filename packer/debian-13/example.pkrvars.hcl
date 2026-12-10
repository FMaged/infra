# Copy to local.pkrvars.hcl (git-ignored), fill in, and pass it to every command:
#   packer build -var-file=local.pkrvars.hcl packer/debian-13
# Or set the secret as PKR_VAR_proxmox_token_secret instead.
proxmox_url          = "https://pve.example.lan:8006/api2/json"
proxmox_node         = "pve"
proxmox_token_secret = "00000000-0000-0000-0000-000000000000"

# From https://cdimage.debian.org/debian-cd/current/amd64/iso-cd/ and its SHA256SUMS.
iso_url      = "https://cdimage.debian.org/debian-cd/current/amd64/iso-cd/debian-13.X.Y-amd64-netinst.iso"
iso_checksum = "sha256:0000000000000000000000000000000000000000000000000000000000000000"

vm_storage = "local-lvm"
bridge     = "vmbr0"
