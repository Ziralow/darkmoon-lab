#!/usr/bin/env bash

fail() {
    printf '%s\n' "$*" >&2
    exit 1
}

check_vm() {
    local address=$1
    [[ $EUID -eq 0 ]] || fail "Exécute ce script avec sudo dans la VM."
    # shellcheck source=/dev/null
    . /etc/os-release
    [[ $ID == debian && $VERSION_ID == 13 ]] || fail "Ce script cible Debian 13."
    [[ $(ps -p 1 -o comm=) == systemd ]] || fail "Un invité Debian démarré avec systemd est nécessaire."
    ( : </dev/tty ) 2>/dev/null || fail "Ouvre une console interactive pour saisir les mots de passe."
    [[ ! -L /etc/resolv.conf ]] || fail "Utilise la configuration DNS standard d'une Debian minimale (/etc/resolv.conf doit être un fichier ordinaire)."
    check_ip "$address"
    ip -o -4 addr show scope global | awk '{ split($4, ip, "/"); print ip[1] }' |
        grep -Fx "$address" >/dev/null || fail "Attribue d’abord l’adresse $address à l’interface privée de cette VM."
}

check_ip() {
    local address=$1
    local octet
    [[ $address =~ ^[0-9]{1,3}(\.[0-9]{1,3}){3}$ ]] || fail "Adresse IPv4 invalide : $address"
    local -a octets
    IFS=. read -r -a octets <<< "$address"
    for octet in "${octets[@]}"; do
        [[ $octet == 0 || $octet != 0* ]] && (( 10#$octet <= 255 )) ||
            fail "Adresse IPv4 invalide : $address"
    done
}

backup() {
    local path=$1
    if [[ -f $path && ! -e $path.avant-aurore ]]; then
        cp -a -- "$path" "$path.avant-aurore"
    fi
}

configure_hostname() {
    local name=$1 address=$2
    hostnamectl set-hostname "$name"
    backup /etc/hosts
    sed -i '/^127\.0\.1\.1[[:space:]]/d; /# aurore-lab$/d' /etc/hosts
    printf '%s %s.aurore.test %s # aurore-lab\n' "$address" "$name" "$name" >> /etc/hosts
}

configure_dns() {
    local address=$1
    backup /etc/resolv.conf
    printf 'search aurore.test\nnameserver %s\n' "$address" > /etc/resolv.conf
}
