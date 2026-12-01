# Rapport qualité — Réserve

## Périmètre et bilan initial

Intervention du **1er décembre 2026** sur le projet existant, centrée sur l'architecture Feature First demandée, avec vérification des comportements déjà présents. Le domaine, l'identité visuelle française et les fonctionnalités utiles sont conservés.

L'audit initial a porté sur les 23 fichiers Dart applicatifs, les tests, les imports, les dépendances, les scripts, les manifestes, la configuration Gradle, le canal Kotlin et la documentation. Le projet proposait déjà : CRUD, validation, recherche/filtres, bilan, SQLite v1, `ChangeNotifier`, export/import JSON transactionnel et sélecteur Android. Aucun écran ne contenait de requête SQL.

Les écarts concrets étaient l'organisation par couches à la racine de `lib/`, le thème sous `app/`, l'ouverture et le schéma SQLite dans le repository métier, les écrans sous `ui/pages/`, les tests hors de `unit/` et `widget/`, ainsi qu'un fichier de messages isolé de quelques lignes. La recherche ne neutralisait pas les espaces multiples. La première exécution de l'analyse a signalé deux références non résolues à `debugDefaultTargetPlatformOverride` dans le test de sélecteur ; ce fichier empêchait aussi la compilation de la suite.

Le dépôt contenait déjà de nombreuses modifications locales, suppressions et fichiers non suivis. Elles ont servi de point de départ ; aucun reset, checkout destructif, commit ou push n'a été réalisé. Les suppressions visibles depuis HEAD ne sont donc pas toutes attribuables à cette intervention.

Le plan annoncé puis réalisé : regrouper le métier `pantry`, extraire la configuration SQLite, renommer les écrans, adapter les imports et tests, vérifier les données existantes, puis documenter et compiler.

## Architecture et nettoyage réalisés

- `main.dart` initialise et injecte le stockage ; `app.dart` configure l'application et maîtrise le cycle de vie.
- `core/database/` porte l'ouverture, le schéma, la version, les pilotes et l'ordonnancement des accès ; le repository garde les requêtes métier.
- `core/theme/` et `core/platform/` accueillent le thème et le sélecteur de documents.
- `features/pantry/` regroupe modèles, repositories, contrôleur, écrans, widgets et codec de sauvegarde.
- Les modèles `FoodLot`, `PantrySummary` et `BackupPreview` restent typés et indépendants de Flutter/SQLite.
- Les quatre écrans portent des noms métier en `*_screen.dart`, avec des classes correspondantes.
- `test/unit/` et `test/widget/` séparent les tests ; le fake reste dans `test/support/`.
- `notice.dart` et `feedback.dart` sont réunis dans `pantry_feedback.dart`. Leurs comportements sont conservés.
- Les anciens chemins déplacés et leurs dossiers devenus vides sont retirés. Aucun dossier vide ni couche supplémentaire n'est créé.
- Les fabriques de pilotes, même petites, sont nécessaires à l'import conditionnel natif/Web. `shared/`, `routing/`, `assets/` et `ios/` ne sont pas créés artificiellement.

L'[arborescence réelle et le tableau des déplacements](ARCHITECTURE.md) recensent les chemins avant/après. Aucun fichier fonctionnel n'a été supprimé sans remplacement. Les ressources Web `sqlite3.wasm` et `sqflite_sw.js`, le code natif et les captures historiques sont conservés. Les dépendances déclarées et leurs versions n'ont pas été changées pendant cette intervention : aucune dépendance ajoutée ou supprimée.

## Comportements corrigés et vérifiés

La recherche normalise désormais les espaces multiples dans les noms, lieux, notes et requêtes en plus de la casse et des accents courants. Un test couvre `  CRÈME   fraîche  `, le lieu sans accent, une requête blanche et la combinaison avec le statut.

Le test de sélecteur utilise `TargetPlatformVariant.only(TargetPlatform.android)`. La première correction de son import révélait une seconde erreur : le nettoyage par `addTearDown` intervenait après la vérification des invariants Flutter. La variante officielle gère le cycle de vie de la plateforme avant cette vérification ; les assertions d'annulation et d'import confirmé sont conservées.

Les données SQLite ne sont pas migrées car le schéma n'a pas changé : nom `reserve.db`, version 1, table, index et sérialisation identiques. Un nouveau test crée indépendamment le schéma historique, insère un lot, le relit et le modifie via le repository actuel, puis le retrouve depuis une nouvelle instance. Les tests existants vérifient persistance après réouverture, rollback, fusion idempotente et fermeture pendant une écriture.

## Analyse statique et formatage

Commandes réellement exécutées avec le SDK local, depuis la racine :

| Commande | Résultat | Preuve |
|---|---|---|
| `./tool/flutterw --version` | Flutter 3.47.9 stable, Dart 3.13.7 | [Version](flutter-version.txt) |
| `./tool/flutterw doctor -v` | Outils Android et licences disponibles ; Xcode incomplet et CocoaPods absent | [Doctor](flutter-doctor.txt) |
| `./tool/flutterw pub get` | Dépendances résolues ; 16 versions plus récentes signalées, sans mise à jour imposée | [Résolution](flutter-pub-get.txt) |
| `dart format .` via le binaire du SDK local | 31 fichiers Dart formatés/vérifiés | [Formatage](dart-format.txt) |
| `./tool/flutterw analyze` | **No issues found** | [Analyse](flutter-analyze.txt) |

Le premier appel à Flutter dans le bac à sable a échoué car le SDK doit écrire dans son cache hors du dépôt. Les commandes ont ensuite été exécutées avec l'accès nécessaire. Aucune règle d'analyse n'a été désactivée pour contourner une erreur.

## Tests automatisés et couverture

| Commande | Résultat | Preuve |
|---|---|---|
| `./tool/flutterw test --reporter expanded` | **42 tests réussis : 33 unitaires et 9 widgets** | [Tests](flutter-test.txt) |
| `./tool/flutterw test --coverage --reporter expanded` | **42 tests réussis** | [Tests avec couverture](flutter-coverage.txt) |
| Agrégation `LH`/`LF` de `coverage/lcov.info` | **768/835 lignes instrumentées, soit 91,98 %** | Fichier LCOV généré localement, exclu de Git |

La couverture correspond aux fichiers instrumentés par Flutter, pas à une mesure du code Kotlin ou de l'ensemble des configurations natives. Les tests du canal Android utilisent un mock. Les messages `StateError` dans le journal sont les erreurs volontairement injectées pour tester la récupération.

Les tests couvrent les validations, la sérialisation, les dates, les identifiants, les états, la recherche, les filtres, les indicateurs globaux, le CRUD, les erreurs, les écritures concurrentes, la libération du contrôleur, le JSON, la fusion, le vrai stockage SQLite sur disque et les parcours utilisateur. Le scénario petit écran/texte agrandi fait partie des tests widgets.

## Compilation Android release

`./tool/flutterw build apk --release` a réussi. APK produit : **`build/app/outputs/flutter-apk/app-release.apk`**, environ 58 Mo. Métadonnées vérifiées avec `aapt` : nom Réserve, identifiant `fr.nicolasbellina.reserve`, version 1.0.0/code 1, API minimale 24 et cible 36.

- [Compilation](build-apk.txt).
- [Signature actuelle](apk-signature-current.txt) : vérification réussie, schéma v2, certificat personnel RSA 3072 bits, différent d'une clé debug.
- [Alignement actuel](apk-alignement-current.txt) : vérification réussie.
- [Empreinte SHA-256](apk-current-sha256.txt).
- [Permissions de l'APK](android-permissions-current.txt).

La clé personnelle et `android/key.properties` existants sont réutilisés sans remplacement. Ils ne sont ni affichés ni ajoutés au dépôt. L'APK de la livraison initiale et sa release distante restent inchangés. La configuration de signature et les instructions de reconstruction sont dans [LIVRAISON.md](LIVRAISON.md).

## Compilation Web

`./tool/flutterw build web --no-web-resources-cdn` a réussi : résultat dans `build/web/`, [journal](build-web.txt). L'import conditionnel du pilote Web compile avec les nouveaux chemins. Le compilateur signale une police Cupertino optionnelle absente ; le projet ne référence aucun `CupertinoIcons` et n'ajoute pas une dépendance uniquement pour cette notice. Aucune erreur de compilation n'en résulte. La compilation ne constitue pas un test d'exécution dans le navigateur.

## Vérification ciblée des fichiers privés et permissions

L'inventaire des fichiers suivis et non ignorés ne contient ni clé `.p12`/`.jks`/`.keystore`, ni `.private/`, ni `key.properties`, ni `local.properties`, ni `.env`. Une recherche ciblée de clés privées PEM/OpenSSH, identifiants AWS, tokens GitHub et clés Stripe live n'a trouvé aucune correspondance. Ce contrôle ciblé n'est pas une garantie d'absence de tout secret possible.

`.gitignore` exclut explicitement les fichiers Android locaux et `.env`/`.env.*`, avec exception pour `.env.example`, en complément des exclusions des clés, bases, SDK/caches, IDE, builds et couverture. `pubspec.lock` est conservé.

Le manifeste release ne demande ni Internet, ni stockage général, ni caméra, ni localisation. L'APK contient seulement la permission interne de receiver générée par AndroidX. Les manifestes debug/profile gardent Internet pour les outils Flutter. Le sélecteur Kotlin passe par Storage Access Framework et limite les documents à 2 Mo. Les journaux d'erreur Dart indiquent le type d'exception sans afficher l'inventaire.

## Recette sur appareil et limites

`./tool/flutterw devices` ne détecte que macOS et Chrome : [appareils](flutter-devices.txt). Aucun nouvel essai manuel Android ni capture de cette version n'a été réalisé. Les captures et exports du 5 novembre 2026 sont conservés dans `docs/android/` avec leur provenance ; ils ne sont pas présentés comme une validation de cette refactorisation. Aucun dossier `screenshots/` vide ni capture artificielle n'est créé.

La [recette manuelle](manual-testing.md) contient les 19 étapes du parcours principal, deux échecs contrôlés, les préconditions, résultats attendus, preuves automatisées et vérifications Android restantes, ainsi qu'une présentation orale de quatre minutes.

Restent à vérifier sur appareil : mise à jour de l'APK sans perte de la base réelle, CRUD en mode avion, arrêt forcé/redémarrage, sélecteur système et export/import de fichiers, lisibilité avec clavier et texte agrandi. iOS n'est pas fourni ; Xcode/CocoaPods sont incomplets sur cette machine. Doctor signale aussi plusieurs binaires adb, sans bloquer la compilation.

## Évaluation indicative du barème

Cette estimation est argumentée par le code et les preuves locales ; elle ne remplace pas l'évaluation pédagogique et ne valide pas les essais Android restants.

| Critère | Exigences et implémentation | Fichiers et preuves | Reste à vérifier | Estimation |
|---|---|---|---|---|
| Parcours métier et différenciation /5 | CRUD, recherche combinée aux filtres, bilan réel ; export/import JSON validé et transactionnel | `features/pantry/screens/`, contrôleur, codec ; tests unitaires/widgets | Sélecteur réel et parcours complet sur le nouvel APK | 4,5/5 |
| Persistance et robustesse /4 | SQLite v1, identifiants stables, dates, requêtes paramétrées, rollback, erreurs et accès ordonnés | `core/database/`, repository ; 6 tests SQLite sur disque | Redémarrage forcé et mise à jour sur la base de l'appareil | 3,5/4 |
| Architecture et justification /4 | Feature First, modèles purs, ChangeNotifier, contrat injectable, configuration centrale ; aucun SQL dans les vues | Arborescence et diagramme dans README/ARCHITECTURE ; imports et analyse vérifiés | Aucun écart identifié dans le périmètre demandé | 4/4 |
| Tests et qualité /3 | Minimum dépassé : 33 tests unitaires, 9 widgets, analyse sans anomalie, couverture mesurée | Journaux d'analyse, tests, couverture et compilations | Tests Kotlin natifs non automatisés | 3/3 |
| Expérience utilisateur /2 | Material 3 français, formulaire commun validé, états, confirmations, saisie conservée après erreur | Thème et écrans ; tests widget avec petit écran/texte agrandi | Recette visuelle et tactile sur Android actuel | 1,5/2 |
| Livraison et présentation /2 | APK signé vérifié, README, architecture, recette, présentation orale et preuves datées | APK local, signature, alignement, rapports | Captures et démonstration Android de la nouvelle compilation | 1,5/2 |
| **Total indicatif** | | | | **18/20** |
