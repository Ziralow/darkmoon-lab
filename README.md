# Darkmoon Lab

Mini-lab de cybersécurité ESI2-CIR, année 2026–2027.

Après plusieurs échecs de connexion, une connexion réussit et un paramètre du service est modifié. À partir de journaux HTTP et d’audit fictifs, le participant doit identifier le compte concerné, l’heure de la connexion réussie et le paramètre modifié.

## Lancer le lab

Démarre Docker Desktop, puis exécute ces commandes dans un terminal.

```bash
git clone https://github.com/Ziralow/darkmoon-lab.git
cd darkmoon-lab
docker compose up -d --build
```

Ouvre [la page du lab](http://127.0.0.1:8765). Elle donne les consignes et permet de télécharger les journaux. Le port est publié sur l’interface locale de ton poste.

Pour arrêter le lab, exécute `docker compose down` dans le même dossier.

## Présentation orale

Explique ce que chaque journal enregistre, puis montre comment l’identifiant de session relie la connexion à la modification de configuration. Termine par une mesure défensive, par exemple une alerte sur plusieurs échecs suivis d’une connexion réussie pour le même compte.

DarkMoon Community v1.7.0 sert de référence pour discuter de la vérification des preuves dans un rapport de sécurité automatisé. Le conteneur du lab sert uniquement la page et les journaux de l’exercice. [Notes de version de DarkMoon](https://github.com/ASCIT31/Dark-Moon/releases/tag/v1.7.0)
