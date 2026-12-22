# Covoit'Campus

Application de covoiturage universitaire – SAE BUT Informatique, IUT de Bayonne.

## Prérequis

- Docker Desktop (lancé)
- Flutter 3.47 + Android Studio (émulateur)
- Git

## Démarrage rapide

Back-end (à la racine) :
```powershell
Copy-Item .env.example .env
Copy-Item backend/.env.example backend/.env
```
Mettre la même valeur dans `KEYCLOAK_CLIENT_SECRET` dans les deux `.env` (n'importe quelle longue chaîne), puis :
```powershell
docker compose up -d --build
docker compose exec app composer install
docker compose exec app php artisan key:generate
docker compose exec app php artisan migrate --seed
```
Le premier démarrage de Keycloak prend 1 à 2 minutes.
Sans `--seed`, aucun établissement n'est enregistré et toute connexion Keycloak est refusée.

| Service | Adresse |
|---|---|
| API | http://localhost:8000/api/v1/health |
| Keycloak | http://localhost:8080 (admin / admin) |
| phpMyAdmin | http://localhost:8081 (root / root) |
| Mails de test (Mailpit) | http://localhost:8025 |

Les e-mails partent par la file d'attente : le service `queue` les envoie tout seul. Après un changement dans le code PHP, le relancer avec `docker compose restart queue`.
Pour tester les notifications : `docker compose exec app php artisan notifications:essai test@etud.univ-pau.fr`, puis voir l'e-mail dans Mailpit.

Notifications push (facultatif, sans Firebase l'appli marche sans push) :
1. Dans le projet Firebase de l'équipe, télécharger la clé du compte de service et la poser dans `backend/storage/app/private/firebase.json` (jamais versionnée), puis mettre `FIREBASE_CREDENTIALS=storage/app/private/firebase.json` dans `backend/.env` et lancer `docker compose restart app queue`.
2. Copier `mobile/firebase.example.json` en `mobile/firebase.json`, le remplir avec les valeurs de l'appli Android du projet Firebase, puis lancer `flutter run --dart-define-from-file=firebase.json` sur un émulateur avec Google Play.
3. Se connecter dans l'appli, puis `notifications:essai` : la notification arrive sur l'émulateur et dans l'écran Notifications.

Pour tester l'API sans passer par Keycloak (en local seulement) :
```powershell
curl -X POST http://localhost:8000/api/v1/dev/login
```
La réponse contient un jeton à mettre dans l'en-tête `Authorization: Bearer <jeton>`.

Doc de l'API (générée par Scramble, en local) : http://localhost:8000/docs/api
Collection Postman : `docs/postman/CovoitCampus.postman_collection.json` (dans Postman : Import).
Importer aussi l'environnement `docs/postman/CovoitCampus.local.postman_environment.json` et le choisir en haut à droite : le code et le jeton y sont rangés.

Mobile (dans mobile/) :
```powershell
flutter pub get
flutter run
```
Sur l'émulateur Android, l'API est sur `http://10.0.2.2:8000`. Sur un vrai téléphone :
`flutter run --dart-define=API_BASE_URL=http://<IP du PC>:8000/api`

### Tester la connexion Keycloak

La page de connexion s'ouvre sur `http://localhost:8080`, qui désigne le téléphone et non le PC.
Le plus simple, sur l'émulateur comme sur un téléphone branché en USB, est de rediriger les deux ports
(à refaire à chaque branchement) :
```powershell
adb reverse tcp:8000 tcp:8000
adb reverse tcp:8080 tcp:8080
flutter run --dart-define=API_BASE_URL=http://localhost:8000/api
```
Le retour dans l'application se fait par le deep link `covoitcampus://auth`.

Les pages Keycloak utilisent le thème `docker/keycloak-themes/covoitcampus`. Il est actif d'office sur une
nouvelle installation. Si Keycloak a déjà été lancé avant l'ajout du thème, l'activer une fois :
```powershell
docker compose up -d keycloak
docker compose exec keycloak /opt/keycloak/bin/kcadm.sh update realms/covoitcampus -s loginTheme=covoitcampus --no-config --server http://localhost:8080 --realm master --user admin --password admin
```
(attendre que http://localhost:8080 réponde entre les deux commandes)

## Avant de pousser

```powershell
docker compose exec app php artisan test
docker compose exec app vendor/bin/pint
docker compose exec app vendor/bin/phpstan analyse --memory-limit=1G
```
Dans mobile/ : `dart format .`, `flutter analyze` et `flutter test`.

## Format des erreurs de l'API

Toutes les erreurs renvoient du JSON avec un message :
```json
{ "message": "Ressource introuvable." }
```
Pour les erreurs de saisie (422), le détail est donné champ par champ :
```json
{ "message": "Les données envoyées sont invalides.", "errors": { "places": ["..."] } }
```

## Règles de l'équipe

- On ne pousse jamais directement sur `develop` ni `main`.
- Une tâche Trello = une branche `feature/<n° carte>-<sujet>` (ex. `feature/ts04-docker-ci`).
- Commits : `type(portée): description` (ex. `feat(back): ajouter la réservation`).
- Une Pull Request vers `develop`, relue par un coéquipier, CI verte, puis **Squash and merge**.
