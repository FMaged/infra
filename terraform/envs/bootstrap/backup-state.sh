#!/usr/bin/env bash
# Encrypts this stack's local state with age into a folder outside the repo (D12).
# Run after every apply: the state holds the devel passwords in clear text (D8).
set -euo pipefail

usage() {
  echo "usage: AGE_RECIPIENT=age1... $0 <backup-dir>" >&2
  exit 2
}

[[ $# -eq 1 ]] || usage
[[ -n "${AGE_RECIPIENT:-}" ]] || usage
command -v age >/dev/null || { echo "age is not installed (apt install age)" >&2; exit 1; }

here=$(cd "$(dirname "$0")" && pwd)
state="$here/terraform.tfstate"
[[ -f "$state" ]] || { echo "no state at $state: nothing to back up" >&2; exit 1; }

[[ -d "$1" ]] || { echo "backup dir $1 does not exist" >&2; exit 1; }
dir=$(cd "$1" && pwd -P)
repo=$(cd "$here" && git rev-parse --show-toplevel)
case "$dir/" in
  "$repo"/*) echo "backup dir $dir is inside the repo; pick one outside it" >&2; exit 1 ;;
esac

out="$dir/bootstrap-$(date +%Y-%m-%d-%H%M%S).tfstate.age"
umask 077
age -r "$AGE_RECIPIENT" -o "$out" "$state"
echo "$out"
