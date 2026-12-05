# Clothify — TP2 MIAGE

Clothify est une application e-commerce de vêtements développée avec Flutter Web dans le cadre du TP2 MIAGE à l'EMSI. Elle intègre une intelligence artificielle permettant de classifier automatiquement les vêtements à partir de leurs images.

## Fonctionnalités

- Authentification et gestion des sessions.
- Consultation du catalogue de vêtements.
- Affichage des détails d'un vêtement.
- Gestion du panier et calcul du prix total.
- Consultation et modification du profil utilisateur.
- Modification du mot de passe.
- Ajout de vêtements avec classification automatique par IA.
- Interface responsive adaptée aux ordinateurs, tablettes et smartphones.

## Technologies utilisées

| Technologie | Utilisation |
|---|---|
| Flutter / Dart | Interface Web |
| Provider | Gestion des états |
| Firebase Authentication | Authentification |
| Cloud Firestore | Base de données |
| Cloudinary | Stockage des images |
| ONNX Runtime Web | Exécution du modèle IA |
| GitHub Actions | Tests automatisés |

## Démonstration en ligne

[Accéder à Clothify](https://clothify-tp2-itsghali--professeur-2m6vz734.web.app/)

Le lien de prévisualisation Firebase est actif jusqu'au 4 janvier 2027 à 13 h 22 (heure du Maroc).

### Comptes de test

| Login | Mot de passe |
|---|---|
| user1@example.com | Clothify2026A! |
| user2@example.com | Clothify2026B! |

Ces comptes sont exclusivement destinés à la démonstration.

## Installation et lancement

### Prérequis

- Git
- Flutter SDK 3.50.1 ou version compatible
- Google Chrome
- Windows 10 ou 11

### Lancement

```powershell
git clone https://github.com/itsghali/Clothify-TP2.git
cd Clothify-TP2
.\run-ai-demo.bat
```

Le lanceur télécharge automatiquement les ressources IA nécessaires, vérifie leur intégrité et démarre l'application dans Chrome avec les configurations Firebase et Cloudinary existantes.

Aucune configuration manuelle de Firebase, Cloudinary ou du modèle IA n'est nécessaire.

## Interactions avec la base de données

| Opération CRUD | Fonctionnalités |
|---|---|
| Create | Ajout d'un vêtement ou d'un article au panier |
| Read | Consultation du catalogue, du panier et du profil |
| Update | Modification du profil utilisateur |
| Delete | Suppression d'un article du panier |

La modification du mot de passe est gérée séparément par Firebase Authentication.

## Intelligence artificielle

La classification des vêtements repose sur un modèle Vision Transformer (ViT) exécuté directement dans le navigateur avec ONNX Runtime Web.

**Pipeline de classification :**

1. Sélection d'une image.
2. Téléversement vers Cloudinary.
3. Prétraitement de l'image.
4. Classification automatique.
5. Attribution de la catégorie prédite.
6. Enregistrement dans Firestore après validation.

**Catégories :** Pantalon, Short, Haut, Veste, Robe et Jupe.

| Indicateur | Valeur |
|---|---|
| Format du modèle | ONNX FP32 |
| Taille du modèle | 343,4 Mo |
| Images de benchmark | 60 |
| Prédictions correctes | 41/60 |
| Accuracy observée | 68,3 % |

Ces résultats correspondent à l'échantillon évalué et ne garantissent pas la même précision sur toutes les images.

[Release du modèle IA](https://github.com/itsghali/Clothify-TP2/releases/tag/clothify-ai-fp32-v1)

## Tests et qualité du code

```powershell
flutter analyze
flutter test
flutter build web
```

- Tests Flutter : 15/15 réussis.
- Tests Firestore sur émulateur : 5/5 réussis.
- Compilation Web : réussie.
- GitHub Actions : workflows validés.

[Consulter les résultats des tests](https://github.com/itsghali/Clothify-TP2/actions)

## Sécurité et limites

- Les configurations Firebase Web et Cloudinary sont destinées au client.
- Les comptes de démonstration sont publics.
- La conformité des règles Firestore déployées et les restrictions du preset Cloudinary restent à vérifier.
- Les droits de réutilisation des images du catalogue restent à établir.

## Sources et licences

- [Modèle de classification — dima806](https://huggingface.co/dima806/clothes_image_detection) — Apache 2.0.
- [ONNX Runtime](https://github.com/microsoft/onnxruntime) — MIT.
- Images du benchmark : Wikimedia Commons, licences et attributions dans le fichier de provenance.
- Polices : Playfair Display et Inter — SIL Open Font License.

## Auteur

**Ghali Alami Louati**

EMSI — Ingénierie informatique, Intelligence Artificielle et Data Science.

Projet académique — TP2 MIAGE.
