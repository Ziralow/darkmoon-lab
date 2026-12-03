#!/usr/bin/env bash
set -euo pipefail

# shellcheck source=vm/commun.sh
. "$(dirname "${BASH_SOURCE[0]}")/commun.sh"

[[ $# -eq 1 ]] || fail "Usage : sudo bash vm/provision-dc.sh IP_PRIVEE_DC"
dc_ip=$1
check_vm "$dc_ip"
[[ ! -e /var/lib/samba/private/sam.ldb ]] ||
    fail "Un annuaire Samba est déjà présent. Utilise un instantané propre pour recommencer."

apt-get update
DEBIAN_FRONTEND=noninteractive apt-get install -y samba-ad-dc krb5-user smbclient bind9-dnsutils

configure_hostname dc-01 "$dc_ip"
systemctl disable --now smbd nmbd winbind
backup /etc/samba/smb.conf
[[ ! -e /etc/samba/smb.conf ]] || mv /etc/samba/smb.conf /etc/samba/smb.conf.avant-provisionnement

# Les réponses non sensibles passent par stdin. Samba lit le mot de passe depuis le terminal.
printf '%s\n' AURORE.TEST AURORE dc SAMBA_INTERNAL none |
    samba-tool domain provision --interactive --host-ip="$dc_ip" --use-rfc2307

sed -i "/^\[global\]/a\\\tinterfaces = lo $dc_ip\\n\\tbind interfaces only = yes" /etc/samba/smb.conf
backup /etc/krb5.conf
install -m 0644 /var/lib/samba/private/krb5.conf /etc/krb5.conf
configure_dns "$dc_ip"
systemctl unmask samba-ad-dc
systemctl enable --now samba-ad-dc

for query in _ldap._tcp.aurore.test _kerberos._udp.aurore.test; do
    for attempt in {1..15}; do
        if dig @"$dc_ip" +short +time=1 +tries=1 "$query" SRV | grep -F 'dc-01.aurore.test.' >/dev/null; then
            break
        fi
        (( attempt < 15 )) || fail "Aucun enregistrement SRV valide pour $query."
        sleep 1
    done
done

samba-tool group add GG-Support --group-scope=Global
samba-tool group add DL-Tickets --group-scope=Domain
samba-tool group add DL-Archives --group-scope=Domain
printf '%s\n' "Saisis maintenant un mot de passe distinct pour le compte de test Nora."
samba-tool user create nora
samba-tool group addmembers GG-Support nora
samba-tool group addmembers DL-Tickets GG-Support

printf '%s\n' "Domaine AURORE.TEST prêt. Tu peux joindre le serveur de fichiers."
