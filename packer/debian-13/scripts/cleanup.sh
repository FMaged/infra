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

# Pin the renderer: if netplan is ever installed, cloud-init would switch to it
# and the /etc/network/interfaces setup below would no longer apply.
log "limiting cloud-init to the Proxmox datasources and the eni renderer"
cat >/etc/cloud/cloud.cfg.d/99-proxmox.cfg <<'EOF'
datasource_list: [ NoCloud, ConfigDrive ]
system_info:
  network:
    renderers: [ eni ]
EOF

# The installer wrote a DHCP stanza for the build NIC. Clones get their network
# from cloud-init (interfaces.d/50-cloud-init, which also defines lo); two stanzas
# for one interface break ifup.
log "leaving only the source line in /etc/network/interfaces"
cat >/etc/network/interfaces <<'EOF'
# The network of this host is written by cloud-init to /etc/network/interfaces.d/.
source /etc/network/interfaces.d/*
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
rm -f /var/lib/systemd/random-seed /var/lib/systemd/credential.secret

# Also the DHCP config cloud-init wrote on the build VM's own boot. By name:
# `clean --configs network` (25.1) only knows 50-cloud-init.cfg, Debian writes 50-cloud-init.
log "resetting cloud-init"
cloud-init clean --logs --seed
rm -f /etc/network/interfaces.d/50-cloud-init

# The persistent journal holds the build's logins and sits in a folder named
# after the build VM's machine-id, so it goes whole, with journald stopped.
log "clearing logs and history"
systemctl stop systemd-journald.socket systemd-journald-dev-log.socket systemd-journald.service
rm -rf /var/log/journal/*
find /var/log -type f -exec truncate -s 0 {} +
rm -f /root/.bash_history
rm -rf /var/tmp/*

# Last, because Packer is logged in as packer. --force deletes it while the SSH
# session is still open; the script keeps running as root.
log "deleting the build user"
rm -f /etc/sudoers.d/packer
userdel --force --remove packer

log "done"
