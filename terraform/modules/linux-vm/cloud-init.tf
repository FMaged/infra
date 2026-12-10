resource "proxmox_virtual_environment_file" "user_data" {
  content_type = "snippets"
  datastore_id = var.snippet_datastore_id
  node_name    = var.node_name

  source_raw {
    # No devel password or hash in here (D7): only ansible is created at first boot.
    data = templatefile("${path.module}/user-data.yaml.tftpl", {
      hostname     = var.name
      ansible_keys = var.ansible_ssh_public_keys
    })
    file_name = "${var.name}-user-data.yaml"
  }
}
