# Break-glass password for devel, one per VM (D5, D8). Only the hash goes to Ansible.
resource "random_password" "devel" {
  length  = 24
  special = true
  # Characters at the same place on most keyboard layouts, for typing on the noVNC console.
  override_special = "-_.,+="
}
