# Installer et reconstruire Réserve

## APK fourni

Fichier : `livraison/reserve-1.0.0.apk`. Version 1.0.0 (code 1), identifiant `fr.nicolasbellina.reserve`, Android 7.0 / API 24 minimum. APK universel ARM 32 bits, ARM64 et x86_64. La signature v2 a été vérifiée par apksigner ; le certificat est propre au projet et n'est pas celui du debug. L'empreinte du fichier est dans `livraison/SHA256SUMS`.

Transférer l'APK sur le téléphone, l'ouvrir, autoriser ponctuellement l'installation depuis l'application qui ouvre le fichier si Android le demande, puis lancer Réserve. Avec un téléphone de développement connecté :

```sh
adb install -r livraison/reserve-1.0.0.apk
```

L'APK livré a été installé et exécuté sur un émulateur Android 16 ARM64. Le sélecteur natif, les fichiers, les erreurs et la persistance après arrêt forcé ont été vérifiés hors connexion ; les [captures et journaux Android](android/) sont conservés. Sur Windows, installer cet APK dans un émulateur Android d'Android Studio ou le transférer sur un téléphone Android. Un APK ne s'installe pas sur iPhone.

## Compilation après réorganisation — 1er décembre 2026

Le code actuel a été compilé avec `./tool/flutterw build apk --release`. Le nouvel APK est disponible dans `build/app/outputs/flutter-apk/app-release.apk` : Réserve 1.0.0 (code 1), `fr.nicolasbellina.reserve`, API minimale 24 et cible 36. La clé personnelle existante est réutilisée ; aucun secret n'a été remplacé ou publié.

La signature v2 est valide et l'alignement est correct : [signature actuelle](apk-signature-current.txt), [alignement actuel](apk-alignement-current.txt), [SHA-256 actuel](apk-current-sha256.txt), [journal de compilation](build-apk.txt). Le fichier de `livraison/` et la release déjà publiée ne sont pas remplacés par cette compilation locale. La [recette Android du 1er décembre](manual-testing.md) et ses [captures](screenshots/) documentent la mise à jour sur l’émulateur API 36 en mode avion.

## Reconstruire sur ce Mac

```sh
./tool/flutterw pub get
./tool/flutterw analyze
./tool/flutterw test
./tool/build_apk
```

Le script utilise, s'ils existent, le SDK Android et le cache Gradle de `../.tools`, ainsi que le Java d'Android Studio. Sur une autre machine, installer Flutter 3.47+ et Android Studio/SDK, configurer les licences avec les outils officiels, puis fournir sa propre signature.

La clé générée pour cette livraison se trouve dans `.private/reserve-release.p12`. Les paramètres dans `android/key.properties` sont privés, exclus du dépôt et lisibles seulement par le propriétaire sur ce Mac. **Sauvegarder ces deux fichiers séparément** pour pouvoir signer les mises à jour. Ne pas les transmettre au professeur, les publier ou les ajouter à Git.

## Autre machine : nouvelle clé personnelle

```sh
mkdir -p .private
keytool -genkeypair -v -keystore .private/reserve-release.p12 -storetype PKCS12 -alias reserve -keyalg RSA -keysize 3072 -validity 10000
```

L'outil demande les informations et le mot de passe sans les placer dans le code source. Créer localement `android/key.properties` :

```properties
storeFile=../.private/reserve-release.p12
storePassword=<mot-de-passe-local>
keyAlias=reserve
keyPassword=<mot-de-passe-local>
```

Ces valeurs sont des emplacements à compléter, pas des identifiants fournis. Une clé différente ne permet pas de mettre à jour l'APK déjà installé ; il faudrait désinstaller l'ancien APK, ce qui efface sa base. Exporter ses données avant toute désinstallation.

## Rendu

Transmettre le dépôt source, l'APK en pièce jointe et les documents/captures de docs. Les caches, le SDK et build ne font pas partie du rendu. L'APK est volontairement ignoré par Git et distribué comme pièce jointe de la [release v1.0.0 du dépôt public](https://github.com/NicolasBellina/reserve-flutter/releases/tag/v1.0.0). Le même fichier reste disponible dans le dossier livraison local. Les clés et les outils du Mac ne font pas partie de cette publication.
