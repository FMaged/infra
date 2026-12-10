# infra

My first repo. A place to keep infrastructure code and notes.

## Getting started

Nothing to run yet. Add files as they are needed and describe them here.

## The bootstrap stack (the GitLab server)

`terraform/envs/bootstrap` creates the GitLab server VM. Its state is a local file,
so GitLab can be rebuilt while GitLab is down. That file holds the `devel`
passwords in clear text, so back it up encrypted after every apply.

Before the first apply, replace the placeholder values in `terraform.tfvars` and
`servers.auto.tfvars`.

Once, on the workstation:

1. Install age: `sudo apt install age`.
2. Make the age key: `age-keygen -o bootstrap-state.agekey`. Store the whole file
   in the password manager, then delete it from disk. Note its public key
   (`age1...`), which is all the backup needs.
3. Choose a backup folder outside the repo.

Every run:

```sh
cd terraform/envs/bootstrap
umask 077   # the state and plan files get mode 0600: they hold the passwords
export TF_VAR_proxmox_api_token='terraform@pve!tf=<secret>'   # from the password manager
terraform init
terraform plan -out=plan.cache
terraform apply plan.cache && rm plan.cache

# Save each new password in the password manager, under the host's name.
terraform output -json devel_password

# Encrypted state backup.
AGE_RECIPIENT=age1... ./backup-state.sh <backup-folder>
```

To restore the state, get the age key from the password manager into a file and run
`age -d -i <key-file> -o terraform.tfstate <backup>.tfstate.age`.

The apply also writes `ansible/inventory/bootstrap/hosts.yml`, which is git-ignored.
