# IDESIR

Ce dépôt rassemble des scripts et personnalisations utilisés par l'association
[IDESIR](https://idesir.bzh/), ainsi qu'une configuration Docker Compose pour
restaurer une copie isolée de ses services : WordPress, LimeSurvey et Metabase.
Les données, identifiants et sauvegardes ne sont pas inclus.

## Getting started : démarrer une copie isolée

Ces instructions ciblent une machine Linux avec Docker Engine et Docker Compose
**2.30 ou plus récent** (`env_file.format: raw`). L'accès au démon Docker donne
des droits importants sur la machine. Ne pas utiliser cette procédure directement
sur le serveur de production.

**Le dépôt seul ne suffit pas** : il faut une sauvegarde cohérente et restaurable,
les fichiers de configuration privés et les références exactes des images
compatibles, obtenus séparément par un canal privé. Les images et données
d'exemple ne permettent pas de reconstituer le site. La restauration complète
et les parcours métier doivent encore être validés.

### 1. Récupérer le code et configurer l'environnement

```sh
git clone https://github.com/Thomega35/idesir_new.git
cd idesir_new
test -e .env || cp .env.dist .env
chmod 600 .env
```

Modifier `.env` sans écraser un fichier existant :

- `IDESIR_DATA_DIR` : chemin absolu vers le répertoire privé préparé à l'étape 2 ;
- `IDESIR_MYSQL_IMAGE`, `IDESIR_WORDPRESS_IMAGE`, `IDESIR_LIMESURVEY_IMAGE` et
  `IDESIR_METABASE_IMAGE` : images accessibles et compatibles avec la sauvegarde ;
- `IDESIR_WORDPRESS_HOST`, `IDESIR_SURVEY_HOST` et `IDESIR_METABASE_HOST` :
  hôtes à renseigner uniquement si l'activation ultérieure de Traefik est
  envisagée. Ne pas utiliser Traefik pour ce test isolé.

Ne pas ajouter `.env`, les fichiers de données ou les identifiants à Git.

### 2. Préparer les données privées

Sur un stockage privé disposant de suffisamment d'espace, fournir la structure
suivante dans `IDESIR_DATA_DIR` :

```text
env/
  wordpress_bdd.env  wordpress.env
  limesurvey_bdd.env limesurvey.env
  metabase_bdd.env
mysql/
  wordpress.sql.gz limesurvey.sql.gz metabase.sql.gz
wordpress/
  html/ wp-content/ .htaccess
limesurvey/
  html/
metabase/
  metabase.db.mv.db csv.metabase-driver.jar ...
```

Les trois fichiers `*_bdd.env` doivent contenir les paramètres attendus par
l'image MySQL choisie, notamment `MYSQL_ROOT_PASSWORD`, `MYSQL_DATABASE`,
`MYSQL_USER` et `MYSQL_PASSWORD`. `wordpress.env` doit fournir les paramètres
`WORDPRESS_DB_HOST`, `WORDPRESS_DB_NAME`, `WORDPRESS_DB_USER` et
`WORDPRESS_DB_PASSWORD` ; `limesurvey.env` ceux attendus par son image,
notamment `DB_TYPE`, `DB_HOST`, `DB_NAME`, `DB_USERNAME` et `DB_PASSWORD`.
Les hôtes de base sont respectivement `wordpress_bdd` et `limesurvey_bdd` ;
les bases, utilisateurs et mots de passe doivent correspondre aux exports.

Les archives SQL doivent être compatibles avec l'initialisation de l'image
MySQL et ne pas restaurer les comptes système de production. Les répertoires
applicatifs et les données Metabase proviennent de la sauvegarde ; la base H2
Metabase est distincte de `metabase_bdd` et doit être copiée de manière
cohérente. Protéger ces fichiers et vérifier leurs propriétaires et droits
d'accès pour les utilisateurs des images, sans les rendre publics.

`scripts/prepare-restore.py.dist` illustre la préparation depuis un format de
sauvegarde particulier, mais contient encore des chemins, noms de volume et
bases fictifs : il doit être adapté et audité avant utilisation. Ne pas le
lancer tel quel sur des données réelles.

### 3. Vérifier l'isolement et démarrer

Choisir un nom de projet Docker **inutilisé**. L'exemple ci-dessous utilise
`idesir-test` ; vérifier qu'aucun conteneur, réseau ou volume existant ne lui
appartient. Si nécessaire, choisir un autre nom et le remplacer dans toutes les
commandes suivantes :

```sh
docker compose -p idesir-test ps -a
docker network ls --filter label=com.docker.compose.project=idesir-test
docker volume ls --filter label=com.docker.compose.project=idesir-test
docker compose -p idesir-test config --quiet
```

Les exports SQL ne sont importés automatiquement que lors de la première
initialisation de volumes MySQL vides. Ne pas réutiliser ni supprimer des
volumes existants pour forcer une restauration.

Par défaut, Compose ne publie aucun port. Pour consulter la copie **depuis la
machine elle-même uniquement**, créer un complément temporaire :

```sh
export IDESIR_LOCAL_OVERRIDE="$(mktemp)"
cat > "$IDESIR_LOCAL_OVERRIDE" <<'YAML'
services:
  wordpress:
    ports: ["127.0.0.1:18081:80"]
  limesurvey:
    ports: ["127.0.0.1:18082:8080"]
  metabase:
    ports: ["127.0.0.1:18083:3000"]
YAML

docker compose -p idesir-test -f compose.yaml -f "$IDESIR_LOCAL_OVERRIDE" config --quiet
docker compose -p idesir-test -f compose.yaml -f "$IDESIR_LOCAL_OVERRIDE" up -d
docker compose -p idesir-test ps
```

Les ports doivent être disponibles et accessibles uniquement aux personnes
autorisées sur la machine. Ouvrir ensuite `http://127.0.0.1:18081` pour
WordPress, `http://127.0.0.1:18082` pour LimeSurvey et
`http://127.0.0.1:18083` pour Metabase. Sur une machine distante, utiliser un
tunnel SSH vers ses ports locaux plutôt que de les publier sur Internet.

Vérifier les URL et les redirections avant de saisir des identifiants : les
données restaurées peuvent encore référencer le site réel. Les connexions,
paiements, courriels, questionnaires et tableaux nécessitent des tests
spécifiques ; une page accessible ne prouve pas leur bon fonctionnement.
Le réseau Compose est interne et le complément Traefik n'est pas activé.

Pour arrêter les services sans supprimer leurs données :

```sh
docker compose -p idesir-test stop
```

### 4. Avant toute mise en production

Ce Compose est destiné à une copie isolée, pas à une bascule automatique.
Vérifier une restauration complète, les sauvegardes, les accès, les
compatibilités, les URL et les intégrations métier avant de définir séparément
une procédure de mise en production. Ne pas connecter une copie de données
sensibles à Traefik sans décision et sécurisation explicites.

## À faire

Les contrôles automatisés couvrent une partie des scripts et des notifications,
mais ne remplacent pas une restauration réelle ni les tests métier. La
sauvegarde automatique est planifiée ; sa première exécution réelle et la
restauration complète restent à vérifier.

- [ ] [Externaliser la configuration des scripts locaux](https://github.com/Thomega35/idesir_new/issues/1),
      préserver les originaux privés et tester l'équivalence des modèles.
- [ ] [Protéger la configuration des scripts privilégiés du VPS](https://github.com/Thomega35/idesir_new/issues/2)
      avec une configuration déclarative minimale appartenant à root.
- [ ] [Valider les sauvegardes et une restauration complète](https://github.com/Thomega35/idesir_new/issues/3),
      y compris la première exécution et la copie hors site.
- [ ] [Créer et intégrer une campagne HelloAsso de dons libres](https://github.com/Thomega35/idesir_new/issues/4),
      après validation par l'association.
- [ ] [Vérifier les synchronisations Google Sheets et les accès MySQL](https://github.com/Thomega35/idesir_new/issues/5)
      avant toute restriction.
- [ ] [Préparer la migration, les certificats et le retour arrière](https://github.com/Thomega35/idesir_new/issues/6)
      sans exposition ni bascule avant accord explicite.
- [ ] [Valider les notifications métier et étudier LimeSurvey](https://github.com/Thomega35/idesir_new/issues/7).
- [ ] [Tester les parcours métier sur une copie isolée](https://github.com/Thomega35/idesir_new/issues/8),
      notamment les connexions, questionnaires et tableaux Metabase.

## Fichiers publics et configuration locale

Les fichiers `.dist` restants sont des **modèles anonymisés**, pas une
configuration de production. Les hôtes, chemins, images, comptes et
identifiants d'exemple doivent être remplacés et vérifiés avant utilisation.
Les fichiers locaux sensibles restent ignorés par Git et doivent être fournis
séparément par un canal privé.

Les fichiers Compose sont partagés directement. Sur une copie neuve, copier
`.env.dist` en `.env` puis renseigner les chemins, hôtes et images ; les
identifiants des services restent dans les fichiers privés sous
`$IDESIR_DATA_DIR/env/`. Ne pas écraser un `.env` existant. Vérifier la
configuration avec `docker compose config --quiet` sans démarrer les services.
Le fichier `compose.traefik.yaml` ne doit pas être activé pendant les tests
isolés : il rend les services accessibles par Traefik.

Les modèles de sauvegarde et de migration ont été adaptés à des valeurs
fictives. Ils peuvent arrêter des services, exporter des données sensibles ou
modifier des comptes : ne pas les exécuter sur un serveur réel sans audit,
configuration adaptée et test de restauration. `access.ipynb.dist` est un
exemple générique et ne contient aucun appel à un compte réel.

Le modèle de migration historique lit `DB_HOST`, `DB_USER`, `DB_PASSWORD`,
`DB_NAME`, `GOOGLE_SHEET_ID`, `GOOGLE_SHEET_NAME`, `WORDPRESS_URL`,
`WORDPRESS_NONCE` et `WORDPRESS_COOKIE` dans l'environnement. Le notebook
utilise `WORDPRESS_URL`, `WORDPRESS_USER` et `WORDPRESS_APP_PASSWORD`. Ces
valeurs doivent rester privées et ne doivent pas être ajoutées au dépôt.

## Scripts Google Apps Script

Les modèles `gsheets_to_metabase.js.dist` et `wordpress_to_sheet.js.dist`
utilisent les propriétés de script suivantes :

- `DB_HOST`, `DB_PORT`, `DB_NAME`, `DB_USER` et `DB_PASSWORD` ;
- pour Metabase, `DB_TABLE_NAME` ;
- pour WordPress, `PROFILE_URL_BASE`, l'URL de base des profils avec son
  séparateur final.

Les propriétés de script sont accessibles aux personnes autorisées à modifier
le projet : limiter cet accès et ne pas enregistrer d'identifiants dans Git.
Le modèle WordPress utilise ces propriétés pour JDBC et n'exporte pas les
condensats de mots de passe. Sa sortie diffère donc du script historique.

## Licences des fichiers tiers

- `themes/members-grid.php.dist` adapte un modèle du plugin Ultimate Member et
  est distribué sous GPL-3.0 ; voir [la licence](LICENSES/GPL-3.0.txt).
- `functions.php.dist` comprend une fonction de Meathanjay issue de
  [Stack Overflow](https://stackoverflow.com/a/36721167) et est distribué sous
  [CC BY-SA 4.0](LICENSES/CC-BY-SA-4.0.txt). Son destinataire de notification
  a été remplacé par l'adresse administrateur configurée dans WordPress.

## Vérifications

La CI teste les scripts, modèles et notifications avec des données fictives, sans
contacter les services de production. Elle ne lance pas le test d'intégration
Restic, qui dépend d'une image locale spécifique, et ne valide pas les paiements
ou les parcours métier complets.
