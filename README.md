# Réserve — garde-manger hors ligne

**Moins oublier. Mieux cuisiner.** Réserve aide les étudiants et petits foyers à retrouver leurs aliments et à utiliser en priorité les lots dont la date approche. On ajoute une quantité, un emplacement et la date de l'emballage, puis on suit ce qui a été consommé ou jeté. L'application démarre vide, sans compte ni connexion.

## Lancer le projet

Sur le Mac de développement, Flutter **3.47.9 stable** et Dart **3.13.7** sont installés dans `~/development/flutter`. Le SDK Android **36**, les Build Tools **36.0.0**, les outils de commande, l'émulateur et le NDK **28.2.13676358** sont installés dans `~/Library/Android/sdk`. Java vient d'Android Studio. Les SDK sont en dehors du dépôt et ne doivent pas être committés.

Ouvrir un nouveau terminal, ou charger la configuration ajoutée au profil zsh :

```sh
source ~/.zprofile
flutter --version
flutter doctor -v
```

Depuis la racine du projet :

```sh
./tool/flutterw pub get
./tool/flutterw devices
./tool/flutterw run -d <identifiant-android>
```

Pour le navigateur :

```sh
./tool/flutterw run -d chrome
```

Pour servir la compilation Web avec ses ressources locales : `./tool/run_web`, puis ouvrir `http://127.0.0.1:8090`. Android reste la cible du livrable ; la base Web est indépendante de celle du téléphone.

### À quoi servent les SDK ?

- **Flutter** fournit les widgets, le moteur d'affichage, les commandes de compilation, l'analyseur et les tests.
- **Dart**, inclus dans Flutter, est le langage du projet et son compilateur. Il ne faut pas installer une autre version de Dart séparément pour cette application.
- **Le SDK Android** fournit la plateforme et les outils nécessaires pour produire un APK. `adb` sert à communiquer avec un téléphone ou un émulateur ; il ne remplace pas le SDK complet.
- **Java et Gradle** compilent la partie Android, notamment le sélecteur de documents écrit en Kotlin. Gradle est fourni par le wrapper du projet ; Java est celui d'Android Studio.

`tool/flutterw` choisit Flutter depuis `FLUTTER_ROOT`, le `PATH` ou `~/development/flutter`. Il configure les SDK et les caches locaux s'ils sont disponibles, puis lance Flutter depuis la racine du projet. Les autres scripts réutilisent cette configuration. Il ne dépend plus d'un SDK sous `/tmp`.

Sur une autre machine, installer Flutter stable compatible avec Dart 3.12+ (Flutter 3.47+ pour l'environnement de ce projet), Android Studio et le SDK Android, puis lancer `flutter pub get` et `flutter doctor -v`. Le plugin Flutter d'un éditeur ne remplace pas le SDK. Voir l'[installation officielle Flutter](https://docs.flutter.dev/install/manual) et la [configuration Android](https://docs.flutter.dev/platform-integration/android/setup).

## Fonctionnalités

- CRUD complet : ajout, fiche, modification et suppression après confirmation.
- Validation du nom, de la quantité, de la date, de l'unité et des longueurs.
- Recherche par aliment, note ou lieu, insensible aux accents courants ; filtres de statut et d'échéance.
- Bilan global : lots par emplacement, dates proches/dépassées, consommés/jetés et part consommée.
- Onglet **Courses** : saisir un article ou toucher **Ajouter aux courses** sur une fiche aliment. Cocher un article le classe dans **Achetés** ; le décocher le remet dans **À acheter**. La croix le retire de la liste sans toucher au stock.
- Persistance SQLite après fermeture et redémarrage, sans réseau.
- Export/import JSON versionné avec aperçu, confirmation et fusion atomique sans doublon.
- Interface Material 3 en français ; chargement, inventaire vide, absence de résultats et erreurs visibles. En cas d'échec d'enregistrement, le formulaire conserve la saisie.

Le sélecteur de fichiers Android utilise le système sans permission générale de stockage. Le copier-coller JSON reste disponible dans le navigateur. Aucune donnée de démonstration n'est insérée dans la base distribuée.

## Architecture

L'architecture **Feature First** regroupe le métier du garde-manger dans `features/pantry/`. Les modèles typés circulent entre les écrans, le contrôleur et le repository. Aucun écran ne connaît SQLite.

```mermaid
flowchart LR
    Screen[Écrans et widgets] -->|FoodLot, actions| Controller[PantryController : ChangeNotifier]
    Controller -->|FoodLot| Contract[LotRepository]
    Contract --> Repository[SqliteLotRepository]
    Repository --> Database[AppDatabase : ouverture et schéma v2]
    Database --> SQLite[(reserve.db)]
    Controller -->|état, modèles, notifyListeners| Screen
```

```text
lib/
├── main.dart                         Initialisation et injection du pilote
├── app.dart                          MaterialApp et cycle de vie
├── core/
│   ├── database/
│   │   ├── app_database.dart          Connexion, schéma et accès ordonnés
│   │   └── platform/                 Pilotes natif et Web
│   ├── platform/document_service.dart Canal de documents Android
│   └── theme/app_theme.dart          Material 3
└── features/pantry/
    ├── models/                       FoodLot, PantrySummary, BackupPreview
    ├── repositories/                 Contrat et requêtes sur les lots
    ├── controllers/                  État, recherche, filtres et actions
    ├── screens/                      Inventaire, détail, formulaire, sauvegarde
    ├── widgets/                      Présentation métier réutilisable
    └── services/backup_codec.dart     Format JSON propre à Réserve

test/
├── unit/                             Modèles, contrôleur, SQLite et services
├── widget/                           Parcours utilisateur
└── support/                          Repository de test et lots synthétiques
```

`AppDatabase` centralise l'ouverture, le chemin, la version et la création du schéma. `SqliteLotRepository` conserve les requêtes CRUD et la fusion transactionnelle. Le contrôleur dépend du contrat `LotRepository`, sans importer le pilote. Il actualise son inventaire uniquement après une écriture réussie et expose des instantanés non modifiables. Le bilan global est calculé dans `PantrySummary`, indépendamment de la recherche.

`FoodLot` possède un identifiant aléatoire stable, un nom, une quantité entière, une unité, un emplacement et un statut typés, une date d'échéance, des notes et les dates de création/modification. Les conversions structurées sont communes à SQLite et au JSON. La création est conservée à l'édition ; la modification est actualisée sans reculer si l'horloge de l'appareil a changé.

Une seule fonctionnalité métier justifie l'absence de `shared/`. La navigation directe avec `MaterialPageRoute` suffit aux quatre écrans ; aucun dossier `routing/` n'est créé. Les petites fabriques de pilotes ont une responsabilité concrète : isoler le code Web via un import conditionnel. Les ressources d'icône sont natives ; aucun dossier `assets/` vide n'est ajouté. iOS reste hors des plateformes actuellement fournies.

Le [guide d'architecture](docs/ARCHITECTURE.md) détaille les responsabilités, le cycle de vie et le plan des déplacements. La [recette manuelle](docs/manual-testing.md) et le [rapport qualité](docs/quality-report.md) distinguent les preuves actuelles des vérifications sur appareil restant à exécuter.

### Choix techniques

| Choix | Justification |
|---|---|
| **SQLite, `sqflite` et `path`** | Données disponibles hors ligne. Le schéma v2 ajoute la table des courses sans modifier les lots existants. |
| **`ChangeNotifier` et `ListenableBuilder`** | Un inventaire partagé entre quelques écrans suffit à ce mécanisme Flutter. Le contrôleur est créé une seule fois puis libéré avec ses ressources. |
| **Repository injectable** | Le contrôleur dépend d'un contrat, sans connaître le pilote. Les tests simulent les erreurs ou utilisent une vraie base temporaire. |
| **`flutter_localizations`** | Interface et composants Material en français, sans ressource distante au démarrage. |
| **JSON v1 et canal Kotlin** | Sauvegarde transférable sans serveur ; sélecteur Android natif sans package de fichiers supplémentaire. |
| **Pilotes SQLite Web et FFI** | `sqflite_common_ffi_web` permet l'aperçu navigateur ; `sqflite_common_ffi` permet les tests sur disque. `sqlite3` est une dépendance transitive de ces pilotes, sans déclaration directe redondante. |

### Limites assumées

L'inventaire est chargé en mémoire, ce qui convient à un garde-manger personnel. Le bilan compte des **lots**, pas un poids mélangeant pièces et grammes. Les sauvegardes sont en clair, manuelles et sans synchronisation ; une ancienne sauvegarde peut réintroduire un lot supprimé. La résolution des conflits suppose des horloges correctes. Les dates saisies sont des repères de rangement, pas une évaluation de sécurité alimentaire. iOS et une application Windows native ne sont pas fournis.

## Sauvegarde et restauration

`BackupCodec` valide tout le fichier avant toute écriture : application Réserve, version 1, identifiants uniques, champs valides et limite de **2 Mo UTF-8 / 5 000 lots**. Un aperçu annonce les ajouts et modifications. L'utilisateur peut annuler.

À identifiant égal, seule une version strictement plus récente remplace le lot. La fusion SQLite est transactionnelle : une erreur annule l'ensemble. Réimporter le même fichier ne crée aucun doublon. Le format JSON reste en v1 : il sauvegarde les lots, pas la liste de courses. Un import ne modifie pas les courses de l’appareil.

## Vérifications

```sh
./tool/flutterw analyze --no-pub
./tool/flutterw test --no-pub --reporter expanded
./tool/flutterw test --coverage
./tool/flutterw build apk --debug --no-pub
./tool/flutterw build web --no-web-resources-cdn --no-pub
```

Les tests couvrent les règles métier et le bilan, les états du contrôleur, les erreurs de lecture/écriture, les imports invalides et idempotents, la cohérence avec le disque, la persistance et le rollback SQLite, la fermeture pendant une écriture et le canal de documents Android. Les tests de widgets couvrent le CRUD, les confirmations, la conservation de saisie après erreur, les imports, le bilan et un petit écran avec texte agrandi.

Vérifications du 1er décembre 2026 après réorganisation : **aucune anomalie à l’analyse**, **42 tests réussis**, **768/835 lignes instrumentées couvertes (91,98 %)**, APK release et Web compilés. La signature personnelle v2 et l’alignement de l’APK ont été vérifiés. Les journaux sont conservés dans [flutter-analyze.txt](docs/flutter-analyze.txt), [flutter-test.txt](docs/flutter-test.txt), [flutter-coverage.txt](docs/flutter-coverage.txt), [flutter-doctor.txt](docs/flutter-doctor.txt), [build-apk.txt](docs/build-apk.txt) et [build-web.txt](docs/build-web.txt). Le [rapport qualité](docs/quality-report.md) détaille les limites de ces preuves.

### Recette manuelle à reproduire sur Android

Utiliser un téléphone ou un émulateur, activer le mode avion et garder les données d'essai séparées de son inventaire personnel.

| Étape | Action et résultat attendu |
|---|---|
| Validation | Enregistrer sans nom ni date : messages de validation, aucune création. Refuser aussi une quantité de 0. |
| Création | Ajouter « Yaourts nature », 4 pièces, Réfrigérateur, date dans deux jours. Retrouver le lot puis ouvrir sa fiche. |
| Modification | Renommer en « Yaourts bio », quantité 3. La fiche puis la liste affichent les nouvelles valeurs. |
| Recherche/filtre | Rechercher `yaourt` avec Sous 3 jours : le lot apparaît. Date dépassée doit l'exclure. |
| Bilan | Ajouter « Riz », 500 g, Placard, date dans un mois. Consommer les yaourts : 1 en stock, 1 consommé, 0 jeté, 100 % des lots terminés consommés. |
| Suppression | Supprimer le riz : Annuler le conserve ; confirmer le retire. |
| Persistance | Forcer l'arrêt puis relancer : riz absent, yaourts accessibles via Consommés, bilan conservé. |
| Sauvegarde | Exporter un fichier JSON, le sélectionner, annuler l'aperçu puis confirmer deux fois : aucun doublon. |
| Conflit | Exporter un lot, le modifier puis importer l'ancien fichier : la modification récente reste conservée. Supprimer puis importer restaure le lot. |
| Lisibilité | Tester clavier ouvert, texte agrandi, largeur de 360 px et nom long : actions accessibles par défilement. |

**Échec contrôlé :** dans Sauvegardes, coller `{invalide` et toucher « Vérifier et importer ». Une erreur doit apparaître, sans dialogue de confirmation ni modification. Relancer puis vérifier le même inventaire. Réessayer avec un export valide : l'import doit réussir. Les tests SQLite simulent aussi une erreur au milieu d'une transaction pour prouver le rollback.

## Livraison et preuves

**[Télécharger l'APK Android signé v1.0.0](https://github.com/NicolasBellina/reserve-flutter/releases/download/v1.0.0/reserve-1.0.0.apk)** · [Release](https://github.com/NicolasBellina/reserve-flutter/releases/tag/v1.0.0)

L'APK de la livraison initiale cible Android 7.0 / API 24 minimum. Sur Windows, il s'installe dans un émulateur Android d'Android Studio ; sur téléphone, transférer puis ouvrir le fichier. Les instructions de reconstruction signée sont dans [LIVRAISON.md](docs/LIVRAISON.md).

Les captures et preuves Android du **5 novembre 2026** correspondent à l'APK publié à cette date. Le nettoyage actuel possède ses propres résultats d'analyse, tests et compilation ; il ne constitue pas une nouvelle recette manuelle de cet ancien APK. Les fichiers [signature](docs/apk-signature.txt), [alignement](docs/apk-alignement.txt), [environnement Android](docs/android/environnement.json), [session](docs/android/session.txt) et [export vérifié](docs/android/export-verifie.json) restent les preuves de la livraison initiale.

Le **1er décembre 2026**, la mise à jour vers l’APK actuel a conservé le lot de test de la première livraison. Les captures suivantes proviennent de cette version sur l’émulateur Android 16 en mode avion. [Recette et résultats](docs/manual-testing.md).

<img src="docs/screenshots/03-fiche.png" alt="Fiche du lot conservé après mise à jour" width="250"> <img src="docs/screenshots/05-restauration.png" alt="Aperçu de restauration du fichier JSON sur Android" width="250">


Préparer une démonstration : besoin, création/modification/recherche/suppression, persistance, bilan, export/import hors connexion, puis architecture et limites. Une difficulté à expliquer est la fusion répétée ou partiellement invalide : identifiants stables, validation complète et transaction évitent doublons et imports partiels.

Les clés, mots de passe, bases, SDK et caches sont exclus de Git. `build/`, `.dart_tool/`, `.idea/` et `.private/` ne font pas partie du code à rendre. L'APK signé est joint à une release, sans clé privée.
