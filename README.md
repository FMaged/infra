# infra

My first repo. A place to keep infrastructure code and notes.

## Getting started

Nothing to run yet. Add files as they are needed and describe them here.

## Secrets

Every infra secret lives in one KeePassXC database, `infra.kdbx`, outside the repo
and apart from any personal database. Only `scripts/secrets.sh` reads it; Terraform,
Packer and Ansible get what they need from environment variables.

- Database: `~/.infra-secrets/infra.kdbx` (override with `INFRA_KDBX`).
- Key file: `~/.ssh/infra.keyx` (override with `INFRA_KDBX_KEYFILE`). Opening the
  database needs both the key file and the password. Keep a second copy of the key
  file away from the database, and back up the database with your other backups:
  without it the GitLab server can't be rebuilt.
- Needs `keepassxc-cli` (from the `keepassxc` package) and `jq`.

Entries (group/title), and what `secrets.sh` exports from them:

| Entry | Username | Password | Attachment | Exported as |
|-------|----------|----------|------------|-------------|
| `proxmox/packer-token` | token id, `packer@pve!build` | token secret | | `PKR_VAR_proxmox_token_id`, `PKR_VAR_proxmox_token_secret` |
| `proxmox/terraform-token` | token id, `terraform@pve!tf` | token secret | | `TF_VAR_proxmox_api_token` (`<id>=<secret>`) |
| `proxmox/snippet-ssh-key` | SSH user on the Proxmox node | | `id_ed25519` | `TF_VAR_proxmox_ssh_username`, `TF_VAR_proxmox_ssh_key_path` |
| `ssh/ansible` | `ansible` | | `ansible_ed25519` | `ANSIBLE_PRIVATE_KEY_FILE` |
| `backup/age-key` | public key `age1...` | | `bootstrap-state.agekey` | `AGE_RECIPIENT` |
| `devel/<host>` | `devel` | the VM's `devel` password | | not exported |

Load them into the current shell (it asks for the database password once):

```sh
source scripts/secrets.sh
```

A missing entry is a warning, not an error. Key files are written to a private
temp folder that is removed when the shell exits; `infra_secrets_clear` removes
them and unsets the variables sooner.

After an apply, `scripts/save-devel-passwords.sh <env>` adds or updates
`devel/<host>` for every VM of that Terraform env (`--dry-run` shows what it
would do).

## The bootstrap stack (the GitLab server)

`terraform/envs/bootstrap` creates the GitLab server VM. Its state is a local file,
so GitLab can be rebuilt while GitLab is down. That file holds the `devel`
passwords in clear text, so back it up encrypted after every apply.

Before the first apply, replace the placeholder values in `terraform.tfvars` and
`servers.auto.tfvars`.

Once, on the workstation:

1. Install age: `sudo apt install age`.
2. Make the age key outside the repo (`age-keygen -o bootstrap-state.agekey`) and
   keep it only in `infra.kdbx`: attach the file to `backup/age-key`, put its public
   key (`age1...`) in the Username field, then delete the file from disk.
3. Choose a backup folder outside the repo.

Every run:

```sh
source scripts/secrets.sh   # from the repo root
cd terraform/envs/bootstrap
umask 077   # the state and plan files get mode 0600: they hold the passwords
terraform init
terraform plan -out=plan.cache
terraform apply plan.cache && rm plan.cache

# Save each new devel password in infra.kdbx as devel/<host>.
../../../scripts/save-devel-passwords.sh bootstrap

# Encrypted state backup (AGE_RECIPIENT comes from secrets.sh).
./backup-state.sh <backup-folder>
```

To restore the state, export the age key from `infra.kdbx` into a file, use it,
and delete it again:

```sh
keepassxc-cli attachment-export -k ~/.ssh/infra.keyx ~/.infra-secrets/infra.kdbx \
  backup/age-key bootstrap-state.agekey <key-file>
age -d -i <key-file> -o terraform.tfstate <backup>.tfstate.age
rm <key-file>
```

The apply also writes `ansible/inventory/bootstrap/hosts.yml`, which is git-ignored.
