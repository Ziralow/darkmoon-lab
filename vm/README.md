# Déploiement Samba AD dans VMware

Deux VM Debian 13 forment le domaine de test Aurore. Le contrôleur d’annuaire fournit Active Directory, DNS et Kerberos. Le serveur membre héberge les partages de démonstration. Le service Docker existant reste le point d’entrée pour les participants.

## Réseau et machines

Crée deux VM Debian 13 minimales, avec le même réseau VMware privé de type host-only. Choisis un sous-réseau disponible sur le poste, hors des plages déjà utilisées par le LAN ou Docker. Cette fiche prend `192.168.77.0/24` comme exemple. Utilise des adresses hors de la plage DHCP du réseau VMware.

| Rôle | Nom d’hôte | Adresse de l’exemple |
| --- | --- | --- |
| Contrôleur de domaine | `dc-01.aurore.test` | `192.168.77.10/24` |
| Serveur de fichiers membre | `fs-01.aurore.test` | `192.168.77.20/24` |

Prévois 2 vCPU, 2 Gio de RAM et 16 Gio de disque par VM comme point de départ. Installe Debian depuis [l’image officielle](https://www.debian.org/distrib/) correspondant à l’architecture de l’hôte. Une interface NAT temporaire permet de télécharger Debian et ses paquets. Garde l’interface privée pour le trafic du domaine. Les deux VM doivent avoir l’heure synchronisée à quelques secondes près.

Dans VMware, vérifie que les deux machines apparaissent comme démarrées. Si l’édition installée expose `vmrun`, la commande `vmrun list` affiche les VM en cours d’exécution. Accède aux consoles des invités pour exécuter leur provisionnement.

## Provisionner les invités

Dans chaque VM, depuis un compte habilité à utiliser `sudo`, récupère le dépôt :

```sh
sudo apt-get update
sudo apt-get install -y git ca-certificates
git clone https://github.com/Ziralow/darkmoon-lab.git
cd darkmoon-lab
```

Si tu utilises directement une console root, retire `sudo` des commandes. Remplace les adresses de l’exemple si tu as choisi une autre plage.

Sur le contrôleur de domaine :

```sh
sudo bash vm/provision-dc.sh 192.168.77.10
```

Sur le serveur membre, après le démarrage du domaine :

```sh
sudo bash vm/provision-member.sh 192.168.77.10 192.168.77.20
```

Le provisionnement du contrôleur configure Samba et le DNS du domaine. Le serveur membre utilise ce DNS pour joindre le domaine. Entre les mots de passe dans la console des invités lorsqu’ils sont demandés.

## Démonstration

Le scénario vérifie trois états pour Nora : accès à Tickets seul, ajout temporaire d’un accès de lecture à Archives, puis retour à l’accès à Tickets seul. Les observations produites par Samba servent de preuves. Pour l’oral, conserve les sorties avec la date UTC et l’identité de test utilisée.

1. Sur `fs-01`, vérifie l’état initial avec `bash vm/verifier-acces.sh refuse`. Entre le mot de passe du compte de test Nora.
2. Sur `dc-01`, ajoute le groupe du support au groupe de lecture des archives avec `sudo samba-tool group addmembers DL-Archives GG-Support`.
3. Sur `fs-01`, relève le résultat avec `bash vm/verifier-acces.sh autorise`.
4. Sur `dc-01`, retire ce lien avec `sudo samba-tool group removemembers DL-Archives GG-Support`.
5. Sur `fs-01`, vérifie le retour au périmètre prévu avec `bash vm/verifier-acces.sh refuse`.

Sur le contrôleur, `sudo samba-tool group listmembers DL-Archives` permet de relever l’appartenance à chaque phase. Le script de vérification demande un nouveau ticket Kerberos à chaque invocation pour observer les droits de la phase courante. Une erreur DNS ou Kerberos est signalée comme un échec de vérification.

Les sorties horodatées et les états de groupe peuvent alimenter la chaîne principale du CTF. Les épreuves qui s’appuient sur les GPO Windows ou les journaux Windows restent des dossiers fictifs tant qu’une VM Windows membre n’a pas produit les pièces correspondantes.
