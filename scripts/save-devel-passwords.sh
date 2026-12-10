#!/usr/bin/env bash
# Saves the devel password of every VM in a Terraform env as devel/<host> in infra.kdbx
# (D8, D14). Run after an apply; a second run only rewrites the same values.
# Usage: save-devel-passwords.sh [--dry-run] ENV
# INFRA_KDBX and INFRA_KDBX_KEYFILE override the paths, as in secrets.sh.
set -euo pipefail

usage() { printf 'Usage: %s [--dry-run] ENV\n' "${0##*/}" >&2; }
die() { printf '%s: %s\n' "${0##*/}" "$1" >&2; exit "${2:-1}"; }

dry=0
while [[ $# -gt 0 ]]; do
  case "$1" in
    --dry-run) dry=1 ;;
    -h | --help) usage; exit 0 ;;
    -*) usage; die "unknown option: $1" 2 ;;
    *) break ;;
  esac
  shift
done
[[ $# -eq 1 ]] || { usage; exit 2; }
[[ "$1" =~ ^[a-z0-9_-]+$ ]] || die "not an env name: $1" 2

repo=$(cd "$(dirname "$0")/.." && pwd -P)
envdir="$repo/terraform/envs/$1"
db="${INFRA_KDBX:-$HOME/.infra-secrets/infra.kdbx}"
key="${INFRA_KDBX_KEYFILE:-$HOME/.ssh/infra.keyx}"

[[ -d "$envdir" ]] || die "no env at $envdir"
[[ -f "$key" ]] || die "no key file at $key (set INFRA_KDBX_KEYFILE)"
[[ -f "$db" ]] || die "no database at $db (set INFRA_KDBX)"
for tool in keepassxc-cli terraform jq; do
  command -v "$tool" >/dev/null || die "$tool is not installed"
done

json=$(terraform -chdir="$envdir" output -json devel_password) ||
  die "could not read devel_password from $envdir (applied yet?)"
pairs=$(jq -r 'to_entries[] | "\(.key)\t\(.value)"' <<<"$json") ||
  die "devel_password is not a map of hostname to password"
[[ -n "$pairs" ]] || { printf 'no servers in %s: nothing to save\n' "$1" >&2; exit 0; }

read -rsp 'infra.kdbx password: ' pw
printf '\n' >&2
printf '%s\n' "$pw" | keepassxc-cli ls -q -k "$key" "$db" devel >/dev/null 2>&1 ||
  die "could not open $db (wrong password or key file), or it has no devel group"

# kp COMMAND ENTRY [OPTION...]: runs keepassxc-cli on the database and one entry.
kp() {
  local cmd=$1 entry=$2
  shift 2
  keepassxc-cli "$cmd" -q -k "$key" "$@" "$db" "$entry"
}

while IFS=$'\t' read -r host pass; do
  entry="devel/$host"
  if current=$(printf '%s\n' "$pw" | kp show "$entry" -a Password 2>/dev/null); then
    if [[ "$current" == "$pass" ]]; then
      printf '%s: up to date\n' "$entry" >&2
      continue
    fi
    action=edit
  else
    action=add
  fi
  if [[ "$dry" == 1 ]]; then
    printf 'would: %s %s\n' "$action" "$entry" >&2
    continue
  fi
  # -p reads the entry's password from stdin, after the database password.
  printf '%s\n%s\n' "$pw" "$pass" | kp "$action" "$entry" -u devel -p >/dev/null ||
    die "could not $action $entry"
  printf '%s: %s\n' "$entry" "$([[ $action == add ]] && echo added || echo updated)" >&2
done <<<"$pairs"
