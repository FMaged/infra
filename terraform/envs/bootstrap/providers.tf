provider "proxmox" {
  endpoint  = var.proxmox_endpoint
  api_token = var.proxmox_api_token
  insecure  = var.proxmox_insecure

  # Snippets can't be uploaded through the API, only over SSH to the node.
  ssh {
    username    = var.proxmox_ssh_username
    agent       = false
    private_key = file(pathexpand(var.proxmox_ssh_key_path))

    dynamic "node" {
      for_each = var.proxmox_node_address == null ? [] : [1]
      content {
        name    = var.node_name
        address = var.proxmox_node_address
      }
    }
  }
}
