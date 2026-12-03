#!/usr/bin/env bash
set -euo pipefail

# shellcheck source=vm/commun.sh
. "$(dirname "${BASH_SOURCE[0]}")/commun.sh"

[[ $# -eq 2 ]] || fail "Usage : sudo bash vm/provision-member.sh IP_PRIVEE_DC IP_PRIVEE_MEMBRE"
dc_ip=$1
member_ip=$2
check_vm "$member_ip"
check_ip "$dc_ip"
[[ $dc_ip != "$member_ip" ]] || fail "Les adresses du contrôleur et du membre doivent être distinctes."
[[ ! -e /var/lib/samba/private/sam.ldb ]] || fail "Cette machine héberge déjà un contrôleur Samba."

apt-get update
DEBIAN_FRONTEND=noninteractive apt-get install -y samba winbind libnss-winbind krb5-user smbclient bind9-dnsutils

configure_hostname fs-01 "$member_ip"
dig @"$dc_ip" +short +time=2 +tries=2 _ldap._tcp.aurore.test SRV |
    grep -F 'dc-01.aurore.test.' >/dev/null || fail "Le DNS du contrôleur Samba ne répond pas sur $dc_ip."
configure_dns "$dc_ip"

backup /etc/krb5.conf
cat > /etc/krb5.conf <<'KRB'
[libdefaults]
    default_realm = AURORE.TEST
    dns_lookup_kdc = true
    rdns = false
KRB

backup /etc/samba/smb.conf
cat > /etc/samba/smb.conf <<EOF_CONF
[global]
    netbios name = FS-01
    workgroup = AURORE
    realm = AURORE.TEST
    security = ADS
    server role = member server
    interfaces = lo $member_ip
    bind interfaces only = yes
    server min protocol = SMB2_02
    idmap config * : backend = tdb
    idmap config * : range = 3000-7999
    idmap config AURORE : backend = rid
    idmap config AURORE : range = 10000-999999

[Tickets]
    path = /srv/aurore/tickets
    valid users = @"AURORE\\DL-Tickets"
    read only = yes

[Archives]
    path = /srv/aurore/archives
    valid users = @"AURORE\\DL-Archives"
    read only = yes
EOF_CONF

testparm -s >/dev/null
install -d -m 0755 /srv/aurore/tickets /srv/aurore/archives
printf '%s\n' 'Données fictives du support Aurore.' > /srv/aurore/tickets/demonstration.txt
printf '%s\n' 'Données fictives du service archives Aurore.' > /srv/aurore/archives/demonstration.txt
chmod 0644 /srv/aurore/{tickets,archives}/demonstration.txt

backup /etc/nsswitch.conf
sed -i -E '/^(passwd|group):/ { /[[:space:]]winbind([[:space:]]|$)/! s/$/ winbind/; }' /etc/nsswitch.conf

if ! net ads testjoin >/dev/null 2>&1; then
    net ads join -U 'AURORE\Administrator'
fi

systemctl disable --now nmbd
systemctl enable --now winbind smbd
systemctl restart winbind smbd
net ads testjoin
wbinfo --name-to-sid 'AURORE\DL-Tickets'
wbinfo --name-to-sid 'AURORE\DL-Archives'

printf '%s\n' "Partages Tickets et Archives prêts sur fs-01.aurore.test."
