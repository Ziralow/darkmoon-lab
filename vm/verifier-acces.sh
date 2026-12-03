#!/usr/bin/env bash
# Vérifie les accès de lecture du compte de test avec un nouveau ticket Kerberos.
set -euo pipefail

case "${1:-}" in
  autorise|refuse) archive_expected="$1" ;;
  *) printf 'Usage : %s {autorise|refuse}\n' "${0##*/}" >&2; exit 2 ;;
esac
for tool in kinit kdestroy smbclient; do
  command -v "$tool" >/dev/null || {
    printf 'Commande manquante : %s\n' "$tool" >&2
    exit 2
  }
done

cache_dir=$(mktemp -d)
export KRB5CCNAME="FILE:$cache_dir/ticket"
cleanup() {
  kdestroy 2>/dev/null || true
  rm -f -- "$cache_dir/ticket"
  rmdir -- "$cache_dir"
}
trap cleanup EXIT
kinit nora@AURORE.TEST

check_share() {
  local share=$1 expected=$2 output actual
  if output=$(smbclient "//fs-01.aurore.test/$share" --use-kerberos=required -N -c 'ls' 2>&1); then
    actual=autorise
  elif [[ $output == *NT_STATUS_ACCESS_DENIED* ]]; then
    actual=refuse
  else
    printf '%s : vérification impossible\n%s\n' "$share" "$output" >&2
    return 1
  fi
  printf '%s %s %s %s\n' "$(date -u +%FT%TZ)" nora "$share" "$actual"
  if [[ $actual != "$expected" ]]; then
    printf '%s : résultat attendu %s\n' "$share" "$expected" >&2
    return 1
  fi
}

check_share Tickets autorise
check_share Archives "$archive_expected"
