# Architecture de Réserve

## Organisation Feature First

Le domaine est le garde-manger personnel. Ses modèles, son état, ses écrans et ses requêtes sont regroupés dans `lib/features/pantry/`. La configuration technique de l'application reste dans `core/`. Le projet possède une seule fonctionnalité métier ; la sauvegarde en fait partie car elle transporte les mêmes lots et utilise le même contrôleur.

```text
lib/
├── main.dart
├── app.dart
├── core/
│   ├── database/
│   │   ├── app_database.dart
│   │   └── platform/
│   │       ├── database_native.dart
│   │       └── database_web.dart
│   ├── platform/
│   │   └── document_service.dart
│   └── theme/
│       └── app_theme.dart
└── features/
    └── pantry/
        ├── models/
        │   ├── food_lot.dart
        │   ├── pantry_summary.dart
        │   └── backup_preview.dart
        ├── repositories/
        │   ├── lot_repository.dart
        │   └── sqlite_lot_repository.dart
        ├── controllers/
        │   └── pantry_controller.dart
        ├── screens/
        │   ├── pantry_screen.dart
        │   ├── lot_detail_screen.dart
        │   ├── lot_form_screen.dart
        │   └── backup_screen.dart
        ├── widgets/
        │   ├── lot_card.dart
        │   ├── expiry_tag.dart
        │   ├── place_presentation.dart
        │   ├── summary_view.dart
        │   └── pantry_feedback.dart
        └── services/
            └── backup_codec.dart

test/
├── unit/
│   ├── models/
│   │   ├── food_lot_test.dart
│   │   └── pantry_summary_test.dart
│   ├── controllers/pantry_controller_test.dart
│   ├── repositories/sqlite_lot_repository_test.dart
│   └── services/
│       ├── backup_codec_test.dart
│       └── document_service_test.dart
├── widget/pantry_flow_test.dart
└── support/fake_lot_repository.dart
```

## Responsabilités et dépendances

| Emplacement | Responsabilité | Dépendances |
|---|---|---|
| `main.dart` | Initialise Flutter, choisit le pilote par import conditionnel et injecte le repository. | Assemblage de l'application et du stockage |
| `app.dart` | Configure MaterialApp, le français et le thème ; possède le contrôleur, le timer et la fermeture du repository. | Contrat du repository, contrôleur, écran racine et thème |
| `core/database/` | Chemin `reserve.db`, ouverture paresseuse, schéma v1, création de table/index, sérialisation des accès et fermeture. | `sqflite`, `path`, pilote Web seulement dans sa fabrique |
| `core/platform/` | Dialogue avec le sélecteur Android ; ne connaît aucun modèle métier. | Canal Flutter `MethodChannel` |
| `core/theme/` | Identité Material 3, couleurs, champs et messages. | Flutter |
| `features/pantry/models/` | Données immuables, validations, sérialisation et indicateurs métier. | Dart et modèles |
| `features/pantry/repositories/` | Contrat injectable ; requêtes paramétrées, lecture et fusion atomique des lots. | Modèles, `AppDatabase`, `sqflite` dans l'implémentation |
| `features/pantry/controllers/` | `ChangeNotifier`, états, opérations asynchrones, recherche, filtres, indicateurs, préparation des sauvegardes. | Modèles, contrat du repository, codec et Flutter foundation |
| `features/pantry/screens/` | Présentation, navigation, saisie, confirmations et retours utilisateur. | Contrôleur, modèles, widgets et sélecteur de documents pour la sauvegarde |
| `features/pantry/widgets/` | Affichage des lots, échéances, lieux, bilan et retours visuels. | Flutter et modèles |
| `features/pantry/services/` | Encodage et validation du format JSON Réserve v1. | Dart et `FoodLot` |

Le contrat `LotRepository` est conservé car il permet l'injection d'un fake et les tests d'erreurs. Aucun use case ou conteneur d'injection supplémentaire n'est nécessaire. `shared/` attendra un composant utilisé par plusieurs fonctionnalités ; `routing/` attendra un besoin de navigation plus complexe. Les fabriques de pilotes sont volontairement petites : l'import conditionnel évite de charger le pilote Web dans une application native.

## Circulation des données

```mermaid
flowchart LR
    UI[Écrans] -->|FoodLot, identifiants, actions| State[PantryController]
    State -->|FoodLot| Contract[LotRepository]
    Contract --> SQL[SqliteLotRepository]
    SQL --> DB[AppDatabase]
    DB --> Disk[(SQLite)]
    Disk -->|lignes| SQL
    SQL -->|FoodLot| State
    State -->|modèles et notifyListeners| UI
```

Aucun écran ne lit une table, ne reçoit un `Database` ou n'importe `sqflite`. Le contrôleur ne dépend pas de `BuildContext`, du pilote ou de `AppDatabase`. Les modèles ne connaissent ni Flutter ni le stockage. Le seul accès technique direct depuis un écran est le sélecteur de documents, pour ouvrir ou enregistrer un texte ; le codec et la fusion des lots passent par le contrôleur.

### Exemple : enregistrer un lot

1. `LotFormScreen` valide la saisie et construit un `FoodLot`. L'identifiant et la création sont conservés à l'édition.
2. `PantryController.save` passe à `busy`, puis appelle `LotRepository.save`.
3. `SqliteLotRepository` demande un accès à `AppDatabase`, qui ouvre la base si nécessaire et ordonne les opérations.
4. Le repository écrit une ligne avec les paramètres fournis par `FoodLot.toMap`.
5. Après réussite, le contrôleur remplace son instantané, recalcule son état et notifie les vues. `PantrySummary` calcule le bilan depuis les lots réellement chargés.
6. Après échec, les données en mémoire restent inchangées ; le formulaire conserve la saisie et affiche une erreur.

## SQLite et compatibilité

Le chemin, le nom `reserve.db`, la version **1**, les colonnes, l'index et le format des dates sont conservés. Une réorganisation des fichiers Dart ne nécessite aucune migration de données. Le test « une base v1 existante est conservée après la réorganisation » construit indépendamment le schéma historique, y insère un lot et vérifie lecture, modification et réouverture depuis une nouvelle instance.

`AppDatabase.run` sérialise chaque opération, fermeture comprise. Une erreur remonte à l'appelant sans bloquer la file. La fermeture attend les écritures déjà demandées ; un accès ultérieur peut rouvrir le fichier. Les requêtes métier restent dans `SqliteLotRepository`.

Toute future évolution du schéma devra augmenter `schemaVersion`, ajouter une migration non destructive et un test depuis le schéma précédent. Aucune suppression de base ni migration fictive n'est ajoutée ici.

## Import et gestion d'état

L'import comporte validation complète, aperçu sans écriture et confirmation. `BackupCodec` vérifie le format v1, la taille, les modèles et les identifiants uniques. SQLite fusionne dans une transaction : un lot absent est ajouté ; un lot présent est remplacé seulement par une modification strictement plus récente. Une exception annule toute la transaction. Le repository retourne les lots relus dans cette transaction ; le contrôleur utilise ce résultat réel.

Les lectures exposent `loading`, `empty`, `success` et `error`. Les écritures ont un indicateur `busy` distinct et refusent les opérations concurrentes. Recherche et filtre se combinent ; la recherche neutralise la casse, les accents courants et les espaces superflus. Le bilan reste global et ignore les filtres visuels.

`ReserveApp` observe le retour au premier plan et actualise les échéances chaque minute sans requête SQL. À sa destruction : retrait de l'observateur, arrêt du timer, libération du contrôleur et fermeture asynchrone du repository avec traitement d'erreur. Un contrôleur libéré n'émet plus de notification. Les contrôleurs de saisie sont libérés dans leurs écrans et les retours asynchrones vérifient `mounted`.

## Déplacements réalisés

Les chemins de départ ci-dessous décrivent l'état local trouvé au début de cette intervention ; certaines modifications existaient déjà par rapport à HEAD.

| Ancien emplacement | Emplacement final |
|---|---|
| `lib/app/reserve_app.dart` | `lib/app.dart` |
| `lib/app/app_theme.dart` | `lib/core/theme/app_theme.dart` |
| `lib/models/*.dart` | `lib/features/pantry/models/` |
| `lib/controllers/pantry_controller.dart` | `lib/features/pantry/controllers/pantry_controller.dart` |
| `lib/repositories/lot_repository.dart` | `lib/features/pantry/repositories/lot_repository.dart` |
| `lib/repositories/sqlite_lot_repository.dart` | `lib/features/pantry/repositories/sqlite_lot_repository.dart` ; ouverture extraite dans `core/database/app_database.dart` |
| `lib/repositories/platform/repository_native.dart` | `lib/core/database/platform/database_native.dart` |
| `lib/repositories/platform/repository_web.dart` | `lib/core/database/platform/database_web.dart` |
| `lib/services/document_service.dart` | `lib/core/platform/document_service.dart` |
| `lib/services/backup_codec.dart` | `lib/features/pantry/services/backup_codec.dart` |
| `lib/ui/pages/home_page.dart` | `lib/features/pantry/screens/pantry_screen.dart` ; `PantryScreen` |
| `lib/ui/pages/detail_page.dart` | `lib/features/pantry/screens/lot_detail_screen.dart` ; `LotDetailScreen` |
| `lib/ui/pages/form_page.dart` | `lib/features/pantry/screens/lot_form_screen.dart` ; `LotFormScreen` |
| `lib/ui/pages/backup_page.dart` | `lib/features/pantry/screens/backup_screen.dart` ; `BackupScreen` |
| `lib/ui/widgets/notice.dart` et `feedback.dart` | Réunis dans `lib/features/pantry/widgets/pantry_feedback.dart` |
| Autres fichiers `lib/ui/widgets/*.dart` | `lib/features/pantry/widgets/` |
| `test/models/`, `controllers/`, `repositories/`, `services/` | Sous `test/unit/` |
| `test/ui/pantry_flow_test.dart` | `test/widget/pantry_flow_test.dart` |

Tous les imports ont été adaptés, y compris l'import conditionnel et les références des tests. Les anciens dossiers devenus vides ont été retirés. Aucun modèle, parcours, actif Web ou ressource native n'a été supprimé. Les fonctions de messages et les états vides/erreurs sont réunis pour éviter un fichier isolé de quelques lignes sans créer de composant générique supplémentaire. Aucune dépendance n'a été ajoutée ou supprimée pendant cette intervention.

## Compromis

La liste et son tri en mémoire conviennent à un garde-manger personnel ; une pagination demanderait un besoin produit distinct. Le schéma de l'unique application est centralisé dans `core/database/` et connaît sa table métier ; extraire un système de migrations par fonctionnalité n'apporte rien à cette taille. Le bilan compte des lots, sans mélanger grammes et pièces. L'export est manuel et en clair, avec résolution de conflit par date : il ne remplace pas une synchronisation distribuée.
