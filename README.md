# Clothify

Projet TP2 MIAGE — EMSI : application Flutter Web de catalogue et de gestion de vêtements. Le périmètre comprend l’authentification, le catalogue, les détails, le panier, le profil et l’ajout de vêtements avec classification d’image locale.

## Fonctionnalités

- Connexion Firebase Authentication et vérification du profil Firestore correspondant au même UID.
- Catalogue Firestore, détails d’un vêtement et panier personnel avec ajout, retrait et total calculé.
- Lecture et mise à jour des informations de profil, changement facultatif de mot de passe via Firebase Auth et déconnexion.
- Téléversement Cloudinary, classification Top-1 en six catégories par ONNX Runtime Web, puis création Firestore après validation du formulaire.
- Grille responsive et thème Luxury Minimalist avec Playfair Display pour les titres et Inter pour l’interface.

Application web uniquement. La grille complète est défilable. Le mot de passe existant n’est jamais récupéré ni enregistré : le champ du profil est un champ facultatif, vide et masqué destiné à définir un nouveau mot de passe.

## Démonstration en ligne

URL de prévisualisation Firebase : [ouvrir Clothify](https://clothify-tp2-itsghali--professeur-2m6vz734.web.app/), canal `professeur`, actif jusqu’au 11 décembre 2026.

**État vérifié le 4 décembre 2026 :** la prévisualisation affiche l’écran Login. L’URL Firebase Hosting permanente `https://clothify-tp2-itsghali.web.app/` répond « Site Not Found ». Cette publication ne déploie ni ne modifie Firebase Hosting; la prévisualisation temporaire peut expirer sans avertissement après sa date limite.

## Prérequis Windows

- Windows 10 ou 11, Git et Google Chrome.
- Flutter 3.50.1 ou version compatible; Dart est fourni avec Flutter.
- Node.js 24.12 ou plus récent et npm.
- Java disponible dans `PATH` pour Firebase Emulator Suite.

Depuis la racine du dépôt :

```powershell
flutter pub get
```

### Exécuter l’application

`flutter run -d chrome` démarre l’application contre le projet Firebase configuré dans `lib/firebase_options.dart`; ce n’est **pas** un mode émulateur. N’utilisez pas les comptes de démonstration ni des données réelles sans autorisation et sans vérifier la configuration active.

Pour lancer la démo IA sous Windows, ouvrir PowerShell dans le dossier `Clothify` et lancer :

```powershell
.\run-ai-demo.bat
```

Le lanceur réutilise les fichiers IA locaux s’ils correspondent aux empreintes SHA-256 approuvées. Sur un clone neuf, il télécharge sans authentification l’asset `clothify-ai-fp32-v1.zip` de la [release publique](https://github.com/itsghali/Clothify-TP2/releases/tag/clothify-ai-fp32-v1). Il vérifie d’abord l’empreinte SHA-256 de l’archive, puis celles du modèle et des fichiers ONNX Runtime Web 1.20.1 extraits. GitHub CLI et une connexion GitHub ne sont pas requis. Un dossier de résultats vérifié peut aussi être fourni avec `.\run-ai-demo.bat 'C:\path\to\accepted-results'`.

Le lanceur utilise la configuration client Cloudinary existante par défaut et ne demande aucune saisie; `CLOUDINARY_CLOUD_NAME` et `CLOUDINARY_UPLOAD_PRESET` peuvent la remplacer. Ces valeurs publiques ne sont pas des secrets d’administration. Le navigateur envoie directement les uploads au preset unsigned. Les limites de fichier côté Flutter ne remplacent pas les restrictions côté fournisseur; celles du preset n’ont pas été vérifiées et peuvent exposer le compte à des uploads ou à une consommation de quota non souhaités.

Les options Firebase Web sont des paramètres clients, pas des identifiants Admin. La sécurité des opérations dépend notamment des règles Firestore. Une vérification en lecture seule effectuée pendant P4-S1 a trouvé une différence entre les règles Firestore actives et `firestore.rules` du dépôt; la validation de création de vêtements en production est moins stricte. Aucune règle déployée n’a été modifiée. Ne considérez pas le fichier du dépôt comme preuve de parité avec la production.

## Tests

Vérifications Flutter :

```powershell
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
flutter build web
```

Tests Firestore et navigateur isolés :

```powershell
.\run-security-tests.bat
npm --prefix security-tests run test:e2e
```

La première commande lance les tests de règles Firestore dans l’émulateur; la seconde démarre les émulateurs Auth et Firestore, construit l’entrée Web `lib/main_emulator.dart` et exécute Playwright. Le test exige le projet fixe `demo-clothify`, Auth `127.0.0.1:9099` et Firestore `127.0.0.1:8080`; il échoue si ces paramètres ne correspondent pas. La configuration de test n’a pas de repli vers Firebase de production et le navigateur bloque les requêtes vers des origines externes. Les données Auth/Firestore sont éphémères et propres au test.

Test navigateur IA (optionnel; nécessite le dossier local de résultats approuvé) :

```powershell
$env:CLOTHIFY_AI_ASSET_DIR = 'C:\path\to\accepted-results'
npm --prefix security-tests run test:ai-browser
```

Ce scénario vérifie le modèle approuvé dans Chromium, fournit une réponse de modèle invalide lors de la première tentative pour faire échouer la création réelle de session ONNX, puis contrôle la nouvelle tentative et une classification réussie. Il n’utilise ni Firebase ni Cloudinary.

## Modèle IA et limites

- Modèle FP32 : [`dima806/clothes_image_detection`](https://huggingface.co/dima806/clothes_image_detection/tree/649dbb348805d6b711a6da28dc58531259280b77), révision `649dbb348805d6b711a6da28dc58531259280b77`, licence Apache-2.0.
- Base du modèle : [Google ViT Base Patch16 224](https://huggingface.co/google/vit-base-patch16-224-in21k), licence Apache-2.0.
- Runtime Web : ONNX Runtime Web 1.20.1, licence MIT; exécution WASM locale au navigateur.
- Prétraitement : image redimensionnée en 224 × 224 RGB, canaux normalisés par `2 × pixel/255 − 1`. Les probabilités des 15 classes sont regroupées dans six catégories; la meilleure catégorie agrégée est retenue (Top-1), sans seuil de confiance.
- Benchmark Clothify : 60 images annotées avec une aide IA, 10 par catégorie, en attente de revue humaine. Le modèle a classé correctement 41/60 images, soit 68,3 %. Short a obtenu 1/10 et Robe 3/10. Les autres catégories totalisent 37/40. Les résultats décrivent cet échantillon.
- Taille et mesures locales : modèle de 343 399 811 octets; transfert cumulé des ressources locales du test Chromium de 355 116 745 octets; initialisation et première inférence observées à 1,982 s; inférences chaudes de 0,819 à 0,867 s sur trois exécutions. Ces mesures dépendent de l’environnement et ne sont pas une mesure du téléchargement réseau de première visite. La mesure de mémoire JavaScript était d’environ 10 Mo avant et après le test; elle n’inclut pas la mémoire linéaire WASM ni la mémoire totale du processus.
- Le test de récupération Chromium a injecté une réponse ONNX invalide, provoqué l’échec de création de session et vérifié la nouvelle tentative réussie avec le modèle réel. Une panne WASM native pendant `run`, les performances mobiles et la mémoire totale ne sont pas couvertes par ces mesures. Le formulaire conserve l’image déjà téléversée lors d’un échec de classification et empêche l’enregistrement tant que la classification n’a pas réussi; des tests widget vérifient le chemin de retry.

## Ressources et licences

- Playfair Display et Inter sont distribuées avec leurs fichiers de licence SIL Open Font License (OFL) dans [`assets/fonts`](./assets/fonts).
- Les 60 images du benchmark proviennent de Wikimedia Commons. Le fichier [`image-provenance.csv`](./benchmarks/classification/image-provenance.csv) donne, pour chaque image, la catégorie, la source, la licence, le lien de licence, l’auteur/crédit et les empreintes. Les licences du corpus sont mixtes (CC0, CC BY et CC BY-SA); respecter la licence et l’attribution de chaque ligne. Les fichiers image ne sont pas inclus dans le dépôt.
- Les visuels du catalogue sont servis depuis Cloudinary et ne sont pas redistribués dans ce dépôt. Leur source et leur licence individuelle ne sont pas documentées; les droits restent à établir avant toute réutilisation ou redistribution. Aucune image Cloudinary existante n’a été supprimée ou modifiée pour cette publication.

Les ressources externes sont autorisées par le sujet TP2 à condition d’être comprises et attribuées. L’étudiant doit pouvoir expliquer les choix et les contributions de l’IA; cette exigence académique n’est pas démontrée par les tests automatisés.

## Démonstration

Deux comptes de démonstration sont prévus pour l’évaluation du TP :

| Compte | Login (email) | Mot de passe |
| --- | --- | --- |
| User 1 | `user1@example.com` | Clothify2026A! |
| User 2 | `user2@example.com` | Clothify2026B! |

Ces identifiants publics sont réservés aux tests et à la démonstration académique. N’y stockez aucune donnée personnelle ou confidentielle. Les comptes étant partagés, leur mot de passe ou leurs données peuvent être modifiés par d’autres utilisateurs.

Parcours de démonstration : connexion, catalogue, détail, ajout/retrait au panier et vérification du total, profil, déconnexion, puis ajout d’un vêtement si le preset Cloudinary et les ressources IA sont configurés.

## Opérations CRUD

| Opération | Exemple |
| --- | --- |
| Create | Créer une entrée de panier ou un vêtement classifié. |
| Read | Lire catalogue, détail, panier et profil. |
| Update | Modifier les informations personnelles; le mot de passe est modifié séparément dans Firebase Auth. |
| Delete | Retirer une entrée ciblée du panier. |

## Sécurité et livraison

Ce dépôt public contient les options Firebase Web destinées au client et les identifiants des deux comptes de démonstration, mais pas d’identifiants Admin. Aucune règle de production, aucun compte de démonstration et aucun paramètre Cloudinary n’ont été modifiés. Les restrictions effectives du preset Cloudinary n’ont pas pu être confirmées; les règles Firestore actives diffèrent du fichier du dépôt. Les dépendances de test Node présentaient 13 avis npm de sévérité modérée et aucun avis haut ou critique au moment du contrôle; les mises à jour compatibles ont été appliquées, mais ces avis résiduels restent à examiner.

Le suivi de traçabilité du sujet, des décisions de conception, des résultats et des limites se trouve dans [`PLAN.md`](./PLAN.md). L’état P4-S1 demeure **Awaiting Validation**; ce dépôt ne déclare ni acceptation finale, ni fusion, ni déploiement, ni remise du TP.
