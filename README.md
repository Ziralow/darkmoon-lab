# CTF Active Directory — Qui a obtenu les droits ?

Mini-lab ESI2-CIR 2026–2027. Une modification autorisée des droits du support déclenche une alerte dans le domaine fictif Aurore. Reconstitue le changement, mesure ses effets et vérifie les correctifs à partir des pièces fournies.

## Lancer le lab

Depuis le dépôt, avec Docker Desktop démarré :

```sh
docker compose up -d --build
curl -fsS http://127.0.0.1:8765/
```

Sous Windows, utilise `curl.exe` si ton shell redirige `curl` vers PowerShell. Le port 8765 est accessible sur la boucle locale.

## Jouer au terminal

Suis l'adresse indiquée par le service. Chaque mission fournit ses pièces et le format attendu. Envoie ta réponse avec `curl --data-binary`, ce qui déclenche un POST. Une réponse correcte renvoie un flag et les adresses disponibles pour la suite. Conserve les flags et les lignes ou champs qui les justifient.

Le parcours comprend **8 épreuves principales et 4 bonus**. `curl` suffit pour récupérer les pièces. `jq`, `rg` ou `ConvertFrom-Json` dans PowerShell facilitent le recoupement des données. Dans le cadre d'un test à l'aveugle, joue à partir de la seule URL et garde le code du serveur fermé.

Les pièces sont des exports fictifs simplifiés. Le serveur distribue des fichiers et valide les réponses. Les données AD s'analysent hors ligne.

Arrêt : `docker compose down`.

## Références techniques

- [ANSSI — Administration sécurisée des SI reposant sur Active Directory](https://messervices.cyber.gouv.fr/guides/recommandations-pour-ladministration-securisee-des-si-reposant-sur-ad)
- [Microsoft Learn — Stratégie d’audit avancée](https://learn.microsoft.com/en-us/windows-server/identity/ad-ds/plan/security-best-practices/advanced-audit-policy-configuration)
- [Microsoft Learn — Stratégie de groupe résultante](https://learn.microsoft.com/en-us/powershell/module/grouppolicy/get-gpresultantsetofpolicy)

## Infrastructure Samba AD

Le [guide VMware](vm/README.md) décrit le provisionnement du domaine et du serveur de fichiers. Le service Docker continue de distribuer les pièces fictives du CTF pendant la mise en place de l’infrastructure.
