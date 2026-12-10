terraform {
  required_version = ">= 1.10.0" # 1.10: ephemeral variables, for the API token

  # No backend block: this stack keeps local state, so GitLab can be rebuilt while GitLab is down (D12).

  required_providers {
    proxmox = {
      source  = "bpg/proxmox"
      version = "= 0.125.2"
    }
    random = {
      source  = "hashicorp/random"
      version = "= 3.9.1"
    }
    local = {
      source  = "hashicorp/local"
      version = "= 2.9.1"
    }
  }
}
