# Recette manuelle — Réserve

## Statut au 1er décembre 2026

Le 1er décembre, la recette a utilisé une instance temporaire de l’émulateur Android 16 (API 36, ARM64), lancée avec `-read-only -no-snapshot`. Le mode avion était actif. L’APK du 5 novembre était déjà installé. La commande `adb install -r` a mis à jour l’application sans effacer sa base. L’empreinte SHA-256 du paquet installé après mise à jour correspond à celle du [nouvel APK de livraison](apk-current-sha256.txt).

| Vérification sur l’APK actuel | Résultat observé |
|---|---|
| Mise à jour avec un inventaire existant | La fiche « Yaourts nature bio » du 5 novembre conserve sa quantité de 3 et son statut Consommé. Le formulaire de modification reprend ces valeurs. [Fiche](screenshots/03-fiche.png) et [formulaire](screenshots/04-formulaire.png). |
| Création par le formulaire | Le formulaire vide puis une quantité nulle provoquent des erreurs. Après correction, le lot « Riz recette » de 2 pièces apparaît dans l’[inventaire](screenshots/01-inventaire.png). |
| Modification, recherche et filtres | Le lot a été renommé « Riz bio ». La recherche `RIZ  bio` combinée à « Sous 3 jours » le retrouve. « Date dépassée » l’exclut et « Voir tous les lots » le réaffiche. |
| Bilan hors ligne | L’écran compte 0 lot en stock et 1 consommé, soit 100 % des lots terminés. [Bilan](screenshots/02-bilan.png). |
| Export par le sélecteur système | Le fichier enregistré dans Téléchargements contient le lot attendu, sa quantité de 3 et son identifiant `5e8277f15296bc4d2627c3cd90066a18`. |
| Annulation et confirmation | L’annulation d’un import conserve le lot. Annuler la suppression le conserve également. La confirmer affiche l’état de réserve vide. |
| Restauration et réimport | L’aperçu annonce 1 ajout après suppression et 0 lors du second import. Après arrêt forcé et relance, la fiche du lot restauré affiche toujours 3 pièces et le statut Consommé. [Aperçu](screenshots/05-restauration.png). |

Les tests de widgets vérifient les interactions dans Flutter. La vérification ci-dessus utilise le sélecteur de documents et SQLite de l’APK release. Les captures historiques restent dans `docs/android/captures/`.

## Préconditions

- Téléphone Android 7.0+ ou émulateur Android disponible, avec mode avion activé.
- Installer `build/app/outputs/flutter-apk/app-release.apk` avec `adb install -r` pour conserver les données existantes. Ne pas désinstaller l'application pour une mise à jour.
- Exporter d'abord tout inventaire personnel. Utiliser un appareil ou profil de test pour les créations et suppressions de cette recette.
- Noter la date du jour ; les échéances ci-dessous sont relatives à cette date.
- Préparer un dossier local accessible au sélecteur de documents, sans dépendance au cloud.

## Parcours principal

Ce tableau donne le parcours complet à reproduire. Les résultats effectivement observés sur la version actuelle figurent ci-dessus. Les exemples de noms et de dates peuvent varier.

| Étape | Action | Résultat attendu |
|---|---|---|
| 1 | Lancer Réserve. | Interface française, inventaire disponible après le chargement. |
| 2 | Sur un inventaire de test vide, observer l'accueil. Avec des données existantes, les noter sans les effacer. | État vide explicite et ajout accessible, ou lots existants conservés. |
| 3 | Ouvrir Ajouter ; enregistrer sans nom ni date, puis essayer une quantité de 0. | Messages de validation ; aucune ligne créée. |
| 4 | Créer « Yaourts nature », 4 pièces, Réfrigérateur, date dans 2 jours. | Confirmation d'ajout, retour à l'inventaire. |
| 5 | Rechercher la nouvelle carte dans la liste. | Nom, quantité, emplacement et échéance corrects. |
| 6 | Ouvrir la fiche. | Informations complètes et actions Modifier/Supprimer accessibles. |
| 7 | Modifier le nom en « Yaourts bio » et la quantité en 3. | Formulaire prérempli ; confirmation de modification. |
| 8 | Vérifier la fiche puis la liste. | Nouvelles valeurs ; création conservée et date de modification actualisée. |
| 9 | Rechercher `  YAOURTS   bio  ` puis un mot absent. | Première recherche : lot retrouvé malgré casse/espaces ; seconde : aucun résultat, sans état de base vide. |
| 10 | Avec `yaourts` recherché, choisir Sous 3 jours puis Date dépassée. | Lot inclus puis exclu ; recherche et filtre combinés. |
| 11 | Toucher Voir tous les lots, puis effacer une recherche avec sa croix. | Recherche vide et tous les lots affichés ; navigation et filtres restent utilisables. |
| 12 | Créer « Riz », 500 g, Placard, date dans 30 jours. Ouvrir sa fiche, Supprimer, Annuler. | Riz toujours présent. |
| 13 | Supprimer le riz en confirmant. | Confirmation visuelle et disparition de la liste et du bilan. |
| 14 | Marquer les yaourts consommés, noter leur identifiant dans un export JSON, puis forcer l'arrêt de Réserve. | Application complètement arrêtée ; aucun effacement de ses données. |
| 15 | Relancer Réserve. | L'inventaire se recharge depuis SQLite. |
| 16 | Choisir Consommés et ouvrir les yaourts. | Nom et quantité modifiés conservés ; identifiant exporté identique ; riz absent. |
| 17 | Ouvrir Bilan. | Dans l'inventaire de test isolé : 0 en stock, 1 consommé, 0 jeté, 100 % des lots terminés consommés. Le bilan ne dépend pas du filtre. |
| 18 | Toujours en mode avion, créer puis modifier et supprimer un lot de test. | CRUD, recherche et bilan opérationnels sans réseau. |
| 19 | Ouvrir Sauvegardes : enregistrer le JSON localement, sélectionner le fichier, annuler l'aperçu, recommencer et confirmer deux imports. | Annulation sans changement ; confirmations sans doublon. Le sélecteur système fonctionne hors connexion. |

## Sauvegarde : scénarios complémentaires

Scénarios à reproduire pour approfondir la recette. La restauration après suppression et l’absence de doublon ont aussi été vérifiées sur l’émulateur.

1. Exporter un lot, le modifier ensuite, importer l'ancien export : conserver la modification récente.
2. Supprimer un lot de test puis réimporter sa sauvegarde : restaurer son identité, sans créer de doublon après un second import.
3. Annuler les sélecteurs d'import et d'export : revenir à la page sans erreur ni mutation.
4. Activer le texte agrandi, ouvrir le clavier et parcourir formulaire/détail/sauvegarde : aucun débordement ; toutes les actions accessibles par défilement.

## Échec contrôlé : JSON malformé

- **Préconditions :** inventaire de test chargé, nombre de lots et bilan notés.
- **Étapes :** ouvrir Sauvegardes ; coller `{invalide` ; toucher Vérifier et importer.
- **Attendu :** erreur de format lisible, aucun aperçu ni écriture, inventaire et bilan conservés ; une sauvegarde valide reste importable ensuite.
- **Observé automatiquement :** le test widget « JSON invalide refusé sans changement » passe. Le test unitaire « import invalide ne déclenche aucune écriture » passe.
- **Observé sur Android actuel.** L’ouverture du fichier de test `reserve-invalide.json` via le sélecteur a affiché une erreur. La lecture ultérieure de l’export valide a permis de retrouver le lot.
- **Diagnostic :** `BackupCodec` rejette le document avant tout accès au repository.
- **Récupération :** remplacer le texte par un export valide, vérifier l'aperçu et confirmer.

## Échec contrôlé : repository indisponible

Scénario **exécuté automatiquement**, reproductible depuis la racine :

```sh
./tool/flutterw test test/unit/controllers/pantry_controller_test.dart --plain-name 'échec écriture et suppression conservent la mémoire'
./tool/flutterw test test/widget/pantry_flow_test.dart --plain-name 'échec écriture conserve le formulaire et permet une nouvelle tentative'
./tool/flutterw test test/unit/repositories/sqlite_lot_repository_test.dart --plain-name 'fusion atomique : erreur SQL annule aussi les premières lignes'
```

- **Préconditions :** fake configuré avec `failWrite = true`, ou trigger SQLite de test qui refuse une ligne de l'import.
- **Étapes :** enregistrer un lot ; pour le formulaire, conserver la saisie après erreur, rétablir `failWrite = false` et réessayer ; pour SQLite, importer deux lignes dont la seconde provoque une erreur.
- **Attendu :** erreur visible, aucun succès trompeur, mémoire conservée, formulaire conservé ; rollback intégral de l'import ; nouvelle écriture possible après l'échec.
- **Observé :** les trois tests passent dans la suite complète ; l'import rejeté laisse la base vide et une écriture ultérieure réussit.
- **Diagnostic :** l'erreur est propagée ; le contrôleur modifie son état métier seulement après persistance et la transaction annule les écritures partielles.
- **Récupération :** réessayer après rétablissement du stockage ; aucune suppression de base n'est nécessaire.

## Présentation orale — environ 4 minutes

| Temps | Démonstration |
|---|---|
| 0:00–0:30 | Besoin : retrouver les aliments et prioriser les échéances, sans compte ni réseau. |
| 0:30–1:30 | Création avec validation, détail, modification, annulation puis confirmation d'une suppression sur un lot de test. |
| 1:30–2:00 | Recherche, filtres combinés, bilan global et mise à jour après consommation. |
| 2:00–2:45 | Arrêt complet/redémarrage puis export/import JSON, aperçu et absence de doublon. |
| 2:45–3:30 | Architecture Feature First : écrans → ChangeNotifier → repository → SQLite. SQLite pour le hors-ligne ; contrat pour les tests ; absence de couches inutiles. |
| 3:30–4:00 | Résultats réels des tests et de l'analyse ; difficulté réelle : séparer le cycle de vie SQLite sans casser les bases v1 ni les imports atomiques. Montrer les tests de compatibilité et rollback. |
