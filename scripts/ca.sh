#!/usr/bin/env bash
# Our own small CA for LAN services (D26). Writes only into a new private temp folder
# and prints its path on stdout; attach the files to infra.kdbx, then delete the folder.
# Usage: ca.sh init
#        ca.sh sign HOSTNAME
#   init  a new CA: ca.key and ca.crt, valid 10 years.
#   sign  a server key and certificate for HOSTNAME, valid 397 days, signed with the
#         CA key in INFRA_CA_KEY_FILE (from secrets.sh) and the CA certificate in
#         pki/infra-ca.crt.
set -euo pipefail

usage() {
  printf 'Usage: %s init\n       %s sign HOSTNAME\n' "${0##*/}" "${0##*/}" >&2
}
die() { printf '%s: %s\n' "${0##*/}" "$1" >&2; exit "${2:-1}"; }

readonly ca_days=3650
# Clients such as Apple's refuse server certificates valid for more than 398 days.
readonly server_days=397

[[ $# -ge 1 ]] || { usage; exit 2; }
case "$1" in
  -h | --help) usage; exit 0 ;;
  init) [[ $# -eq 1 ]] || { usage; exit 2; } ;;
  sign)
    [[ $# -eq 2 ]] || { usage; exit 2; }
    [[ "$2" =~ ^[a-z0-9]([a-z0-9-]*[a-z0-9])?(\.[a-z0-9]([a-z0-9-]*[a-z0-9])?)+$ ]] ||
      die "not a fully qualified host name: $2" 2
    ;;
  *) usage; exit 2 ;;
esac
command -v openssl >/dev/null || die "openssl is not installed"

repo=$(cd "$(dirname "$0")/.." && pwd -P)
ca_cert="$repo/pki/infra-ca.crt"

if [[ "$1" == sign ]]; then
  ca_key="${INFRA_CA_KEY_FILE:-}"
  [[ -n "$ca_key" ]] || die "INFRA_CA_KEY_FILE is not set (source scripts/secrets.sh)"
  [[ -f "$ca_key" ]] || die "no CA key at $ca_key"
  [[ -f "$ca_cert" ]] || die "no CA certificate at $ca_cert (run init and commit it)"
  key_pub=$(openssl pkey -in "$ca_key" -pubout) || die "could not read the CA key $ca_key"
  cert_pub=$(openssl x509 -in "$ca_cert" -noout -pubkey) || die "could not read $ca_cert"
  [[ "$key_pub" == "$cert_pub" ]] || die "the CA key doesn't belong to $ca_cert"
fi

# Kept on success: it holds the result. Removed if anything fails.
out=$(umask 077 && mktemp -d)
trap 'rm -rf -- "$out"' EXIT
umask 077

if [[ "$1" == init ]]; then
  openssl genpkey -algorithm EC -pkeyopt ec_paramgen_curve:P-256 -out "$out/ca.key" ||
    die "could not make the CA key"
  openssl req -x509 -new -key "$out/ca.key" -out "$out/ca.crt" -days "$ca_days" \
    -subj "/CN=infra CA" \
    -addext "basicConstraints=critical,CA:TRUE,pathlen:0" \
    -addext "keyUsage=critical,keyCertSign,cRLSign" ||
    die "could not create the CA"
  chmod 644 "$out/ca.crt"
  printf 'ca.sh: CA made. Attach ca.key and ca.crt to pki/ca in infra.kdbx,\n' >&2
  printf 'ca.sh: copy ca.crt to %s and commit it, then delete the folder.\n' "$ca_cert" >&2
else
  host=$2
  openssl genpkey -algorithm EC -pkeyopt ec_paramgen_curve:P-256 -out "$out/$host.key" ||
    die "could not make the key for $host"
  openssl req -new -key "$out/$host.key" -out "$out/$host.csr" \
    -subj "/CN=$host" \
    -addext "basicConstraints=critical,CA:FALSE" \
    -addext "keyUsage=critical,digitalSignature" \
    -addext "extendedKeyUsage=serverAuth" \
    -addext "subjectAltName=DNS:$host" ||
    die "could not make the request for $host"
  # The request is made just above, so copying all its extensions copies only ours.
  # Its chatter on success is dropped; on failure it is shown.
  err=$(openssl x509 -req -in "$out/$host.csr" -out "$out/$host.crt" -days "$server_days" \
    -CA "$ca_cert" -CAkey "$ca_key" -copy_extensions copyall 2>&1) ||
    die "could not sign a certificate for $host: $err"
  rm -- "$out/$host.csr"
  openssl verify -CAfile "$ca_cert" "$out/$host.crt" >/dev/null ||
    die "the new certificate doesn't verify against $ca_cert"
  chmod 644 "$out/$host.crt"
  expiry=$(openssl x509 -in "$out/$host.crt" -noout -enddate) || die "could not read the expiry"
  printf 'ca.sh: %s.key and %s.crt made, %s.\n' "$host" "$host" "${expiry#notAfter=}" >&2
  printf 'ca.sh: attach both to its entry in infra.kdbx (gitlab/tls for GitLab), then delete the folder.\n' >&2
fi

trap - EXIT
printf '%s\n' "$out"
