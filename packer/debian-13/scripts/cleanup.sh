#!/usr/bin/env bash
# Last provisioner of the golden image build (D10). Leaves no login account, key
# or machine identity in the template. It deletes the packer user it runs as, so
# it runs only on the build VM, as root, with skip_clean and expect_disconnect.
set -euo pipefail

log() { printf 'cleanup: %s\n' "$1" >&2; }

[ "$(id -u)" -eq 0 ] || { log "must run as root"; exit 1; }
id packer >/dev/null 2>&1 || { log "no packer user: not on a build VM, stopping"; exit 1; }

log "removing unused packages and the apt cache"
export DEBIAN_FRONTEND=noninteractive
apt-get -y autoremove --purge
apt-get clean
rm -rf /var/lib/apt/lists/*

log "limiting cloud-init to the Proxmox datasources"
printf 'datasource_list: [ NoCloud, ConfigDrive ]\n' >/etc/cloud/cloud.cfg.d/99-datasource.cfg

# The installer wrote a DHCP stanza for the build NIC. Clones get their network
# from cloud-init (interfaces.d/50-cloud-init); two stanzas for one NIC break ifup.
log "leaving only loopback in /etc/network/interfaces"
cat >/etc/network/interfaces <<'EOF'
# The network of this host is written by cloud-init to /etc/network/interfaces.d/.
source /etc/network/interfaces.d/*

auto lo
iface lo inet loopback
EOF
rm -f /var/lib/dhcp/*.leases /var/lib/dhcpcd/*.lease

log "locking root"
passwd -l root

log "removing SSH host keys (cloud-init makes new ones at first boot)"
rm -f /etc/ssh/ssh_host_*

log "clearing the machine identity"
truncate -s 0 /etc/machine-id
rm -f /var/lib/dbus/machine-id
ln -s /etc/machine-id /var/lib/dbus/machine-id

log "resetting cloud-init"
cloud-init clean --logs --seed

log "clearing logs and history"
find /var/log -type f -exec truncate -s 0 {} +
rm -f /root/.bash_history
rm -rf /var/tmp/*

# Last, because Packer is logged in as packer. --force deletes it while the SSH
# session is still open; the script keeps running as root.
log "deleting the build user"
rm -f /etc/sudoers.d/packer
userdel --force --remove packer

log "done"
