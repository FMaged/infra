# PLACEHOLDERS: the address, gateway and DNS are examples. Set the real ones before
# the first apply (T3.7). The size is the minimum GitLab recommends.
servers = {
  gitlab = {
    cores        = 4
    memory_mb    = 8192
    disk_size_gb = 100
    ipv4_address = "192.168.10.10/24"
    ipv4_gateway = "192.168.10.1"
    dns_servers  = ["192.168.10.1"]
    groups       = ["docker_hosts"]
  }
}
