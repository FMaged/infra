# shellcheck shell=bash
# Loads the infra secrets from infra.kdbx into this shell (D14). Source it, don't run it:
#   source scripts/secrets.sh
# INFRA_KDBX (default ~/.infra-secrets/infra.kdbx) and INFRA_KDBX_KEYFILE (default
# ~/.ssh/infra.keyx) override the paths. A missing entry is a warning, not an error.
# Key files go to a private temp folder that is removed when the shell exits; this
# replaces any EXIT trap the shell already had. infra_secrets_clear removes them sooner.

if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
  printf 'source this script instead: source %s\n' "$0" >&2
  exit 2
fi

infra_secrets_clear() {
  if [[ -n "${INFRA_SECRETS_DIR:-}" ]]; then
    rm -rf -- "${INFRA_SECRETS_DIR:?}"
  fi
  unset INFRA_SECRETS_DIR TF_VAR_proxmox_api_token TF_VAR_proxmox_ssh_username \
    TF_VAR_proxmox_ssh_key_path PKR_VAR_proxmox_token_id PKR_VAR_proxmox_token_secret \
    ANSIBLE_PRIVATE_KEY_FILE AGE_RECIPIENT INFRA_CA_KEY_FILE GITLAB_TLS_CERT_FILE \
    GITLAB_TLS_KEY_FILE GITLAB_ROOT_PASSWORD
  trap - EXIT
}

# Prints UserName and Password of an entry on two lines; fails if the entry is missing.
_infra_secrets_show() {
  printf '%s\n' "$_infra_pw" |
    keepassxc-cli show -q -k "$_infra_key" -a UserName -a Password "$_infra_db" "$1" 2>/dev/null
}

# Exports attachment $2 of entry $1 to the temp folder and prints its path.
_infra_secrets_attachment() {
  local out="$INFRA_SECRETS_DIR/$2"
  printf '%s\n' "$_infra_pw" |
    (umask 077 && keepassxc-cli attachment-export -q -k "$_infra_key" "$_infra_db" "$1" "$2" "$out") \
      >/dev/null 2>&1 || return 1
  chmod 600 "$out" && printf '%s\n' "$out"
}

_infra_secrets_warn() { printf 'secrets.sh: %s\n' "$1" >&2; }

_infra_secrets_main() {
  local _infra_db="${INFRA_KDBX:-$HOME/.infra-secrets/infra.kdbx}"
  local _infra_key="${INFRA_KDBX_KEYFILE:-$HOME/.ssh/infra.keyx}"
  local _infra_pw out path

  command -v keepassxc-cli >/dev/null || { _infra_secrets_warn "keepassxc-cli is not installed"; return 1; }
  [[ -f "$_infra_key" ]] || { _infra_secrets_warn "no key file at $_infra_key (set INFRA_KDBX_KEYFILE)"; return 1; }
  [[ -f "$_infra_db" ]] || { _infra_secrets_warn "no database at $_infra_db (set INFRA_KDBX)"; return 1; }

  read -rsp 'infra.kdbx password: ' _infra_pw || { printf '\n' >&2; return 1; }
  printf '\n' >&2
  if ! printf '%s\n' "$_infra_pw" | keepassxc-cli ls -q -k "$_infra_key" "$_infra_db" >/dev/null 2>&1; then
    _infra_secrets_warn "could not open $_infra_db: wrong password or key file"
    return 1
  fi

  # A second source starts from a clean slate instead of leaving the old folder behind.
  infra_secrets_clear
  INFRA_SECRETS_DIR=$(mktemp -d) || return 1
  export INFRA_SECRETS_DIR
  # shellcheck disable=SC2064 # expand the path now, so the trap works after an unset
  trap "rm -rf -- $(printf '%q' "$INFRA_SECRETS_DIR")" EXIT

  if out=$(_infra_secrets_show proxmox/terraform-token); then
    export TF_VAR_proxmox_api_token="${out%%$'\n'*}=${out#*$'\n'}"
  else
    _infra_secrets_warn "no proxmox/terraform-token: TF_VAR_proxmox_api_token not set"
  fi

  if out=$(_infra_secrets_show proxmox/packer-token); then
    export PKR_VAR_proxmox_token_id="${out%%$'\n'*}"
    export PKR_VAR_proxmox_token_secret="${out#*$'\n'}"
  else
    _infra_secrets_warn "no proxmox/packer-token: PKR_VAR_proxmox_token_* not set"
  fi

  if out=$(_infra_secrets_show proxmox/snippet-ssh-key) &&
    path=$(_infra_secrets_attachment proxmox/snippet-ssh-key id_ed25519); then
    export TF_VAR_proxmox_ssh_username="${out%%$'\n'*}"
    export TF_VAR_proxmox_ssh_key_path="$path"
  else
    _infra_secrets_warn "no proxmox/snippet-ssh-key with id_ed25519: TF_VAR_proxmox_ssh_* not set"
  fi

  if path=$(_infra_secrets_attachment ssh/ansible ansible_ed25519); then
    export ANSIBLE_PRIVATE_KEY_FILE="$path"
  else
    _infra_secrets_warn "no ssh/ansible with ansible_ed25519: ANSIBLE_PRIVATE_KEY_FILE not set"
  fi

  if out=$(_infra_secrets_show backup/age-key); then
    export AGE_RECIPIENT="${out%%$'\n'*}"
  else
    _infra_secrets_warn "no backup/age-key: AGE_RECIPIENT not set"
  fi

  if path=$(_infra_secrets_attachment pki/ca ca.key); then
    export INFRA_CA_KEY_FILE="$path"
  else
    _infra_secrets_warn "no pki/ca with ca.key: INFRA_CA_KEY_FILE not set"
  fi

  if path=$(_infra_secrets_attachment gitlab/tls gitlab.home.arpa.crt); then
    export GITLAB_TLS_CERT_FILE="$path"
  else
    _infra_secrets_warn "no gitlab/tls with gitlab.home.arpa.crt: GITLAB_TLS_CERT_FILE not set"
  fi
  if path=$(_infra_secrets_attachment gitlab/tls gitlab.home.arpa.key); then
    export GITLAB_TLS_KEY_FILE="$path"
  else
    _infra_secrets_warn "no gitlab/tls with gitlab.home.arpa.key: GITLAB_TLS_KEY_FILE not set"
  fi

  if out=$(_infra_secrets_show gitlab/root); then
    export GITLAB_ROOT_PASSWORD="${out#*$'\n'}"
  else
    _infra_secrets_warn "no gitlab/root: GITLAB_ROOT_PASSWORD not set"
  fi

  printf 'secrets.sh: loaded; key files in %s\n' "$INFRA_SECRETS_DIR" >&2
}

_infra_secrets_load() {
  local rc=0
  _infra_secrets_main || rc=$?
  unset -f _infra_secrets_main _infra_secrets_show _infra_secrets_attachment \
    _infra_secrets_warn _infra_secrets_load
  return "$rc"
}

_infra_secrets_load
