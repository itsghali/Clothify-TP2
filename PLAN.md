# Clothify — PLAN.md · P0-S1

**Requirements & Planning — Done.** Revue de conception acceptée. Quatre documents consolidés et vérifiés à la racine Clothify. P1-S1, P1-S2, P2-S1 et P2-S2 sont acceptés, fusionnés et clôturés. Les quatre critères du profil sont vérifiés sur la branche P2-S3. [Suivi de la validation P2-S3](https://github.com/itsghali/Clothify/issues/6). Couverture de conception **25/25**, critères fonctionnels vérifiés **22/25**.

Source unique de consolidation, [Orchestrer le développement agile](chatgpt-conversation://6b0ee70c-3aac-83ea-9523-021d9b7d8282). Repères dans le chat : sujet TP2 `816d83a7-a793-46ed-a97a-fd73a6789029`, revue finale `67cab399-39e3-4da1-b641-e5c3f91abcfc`, acceptation `e6a1030c-7783-4ce3-8708-85ed292996c2`. Le TP2 est repris ci-dessous depuis sa transcription, avec normalisation des sauts de ligne, des échappements Markdown et des apostrophes corrompues. Le libellé des critères est conservé.

## Sujet TP2 — Introduction, barème et rendu

> TP2
>
> MIAGE - EMSI
>
> **1 Introduction**
>
> L’objectif de ce second TP consiste à développer une application qui propose des vêtements à acheter.
>
> Dans le fonctionnement actuel des entreprises, celle-ci définissent le plus souvent, dans le cadre du développement d’une application, une version MVP (Minimum viable product Produit minimum viable). Le MVP est la version d’un produit qui permet d’obtenir un maximum de retours client avec un minimum d’effort.
>
> Nous allons donc appliquer ce système et définir un MVP.
>
> En parallèle, énormément d’entreprises passent aux méthodologies agiles et la rédaction de User Story. Nous allons donc appliquer ce formalisme pour exprimer les différents besoins. Chaque User Story composant le MVP sera préfixé de [MVP] dans son titre.
>
> **2 Barème de notation et modalité de rendu**
>
> En cas développement de la version MVP 100% fonctionnelle, une note de 12/20 minimum sera attribuée. Celle-ci pourra augmenter au maximum de 4 points pour la partie IA, de 2 points pour la qualité du code et également de deux autres points en fonction du design de l’application.
>
> **Pour résumer :**
>
> | Activité | Notation |
> | --- | --- |
> | MVP 100% fonctionnel | 12/20 |
> | US#6 : IA | Jusqu’à 4 points |
> | Qualité du code | Jusqu’à 2 points |
> | Design de l’application | Jusqu’à 2 points |
>
> A noter qu’il est autorisé de récupérer toutes les ressources possibles sur internet, mais celles-ci devront être appropriées et comprises par l’étudiant. Un point d’attention sera effectué sur le code source et il serait dommage de retrouver exactement le même code dans deux projets différents.
>
> Le TP devra être rendu au plus tard dimanche 06 Décembre à 23h59.
>
> Il est attendu de votre part un mail à l’adresse mathieu.miollan@gmail.com avec un lien vers votre repository GIT.
>
> Dans le readme, merci d’indiquer deux utilisateurs (login/password). Si vous souhaitez rajouter des informations, n’hésitez pas (exemple : images utilisées pour l’IA, fonctionnalités réalisées/non réalisées).

## Développement — Matrice de traçabilité des exigences

Le TP2 distingue **22 critères MVP** (US#1 à US#5) et **3 critères bonus IA** (US#6). Les six critères US#1 ont été vérifiés localement en P1-S2. Les preuves et l’état du sprint sont suivis dans l’issue GitHub.

### US#1 : [MVP] Interface de login

> En tant qu’utilisateur, je souhaite pouvoir me connecter à l’application afin d’accéder à la page suivante.

| ID | Source TP2 | Critère du professeur | Sprint | Décisions | Preuve attendue |
| --- | --- | --- | --- | --- | --- |
| AC-1.1 | §3.1 · US#1 · AC#1 | Au lancement de l’application, une interface de login composée d’un headerBar qui contient le nom de l’application, de deux champs et d’un bouton m’est proposée | P1-S2 | DEC-F01, DEC-F03, DEC-D03, DEC-D04 | Relancer Flutter Web et constater l’en-tête Clothify, deux champs et un bouton. |
| AC-1.2 | §3.1 · US#1 · AC#2 | Les deux champs de saisie sont : Login et Password | P1-S2 | DEC-F01, DEC-D04 | Vérifier les libellés exacts Login et Password. |
| AC-1.3 | §3.1 · US#1 · AC#3 | Le champ de saisie du password est obfusqué | P1-S2 | DEC-F12, DEC-D04 | Saisir le mot de passe et confirmer son masquage. |
| AC-1.4 | §3.1 · US#1 · AC#4 | Le label du bouton est : Se connecter | P1-S2 | DEC-D04 | Vérifier le libellé exact « Se connecter ». |
| AC-1.5 | §3.1 · US#1 · AC#5 | Au clic sur le bouton « Se connecter », une vérification en base est réalisée. Si l’utilisateur existe, celui-ci est redirigé sur la page suivante. Si celui-ci n’existe pas, à minima un log est affiché dans la console et l’application reste fonctionnelle | P1-S2 | DEC-F02, DEC-F12, DEC-T02, DEC-T09 | Essayer un compte valide avec profil en base, un compte Auth sans profil et des identifiants invalides. Vérifier redirection, maintien sur Login et log console non sensible. |
| AC-1.6 | §3.1 · US#1 · AC#6 | Au clic sur le bouton « Se connecter » avec les deux champs vides, l’application doit rester fonctionnelle | P1-S2 | DEC-F12, DEC-T09 | Cliquer avec les deux champs vides. Vérifier que l’interface reste utilisable. |

### US#2 : [MVP] Liste des vêtements

> En tant qu’utilisateur connecté, je souhaite voir la liste des vêtements afin de choisir celles où je veux acheter.

| ID | Source TP2 | Critère du professeur | Sprint | Décisions | Preuve attendue |
| --- | --- | --- | --- | --- | --- |
| AC-2.1 | §3.2 · US#2 · AC#1 | Une fois connecté, l’utilisateur arrive sur cette page composée du contenu principal et d’une BottomNavigationBar composée de trois entrées et leurs icones correspondantes : Acheter, Panier et Profil | P2-S1 | DEC-F02, DEC-T10, DEC-D05 | Se connecter et constater Acheter, Panier et Profil avec leurs icônes dans la BottomNavigationBar. |
| AC-2.2 | §3.2 · US#2 · AC#2 | La page actuelle est la page Acheter. Son icone et son texte sont d’une couleur différente des autres entrées | P2-S1 | DEC-D01, DEC-D04 | Vérifier la couleur distincte du texte et de l’icône Acheter. |
| AC-2.3 | §3.2 · US#2 · AC#3 | Une liste déroulante de tous les vêtements m’est proposé à l’écran | P2-S1 | DEC-D04, DEC-D05 | Défiler jusqu’au dernier vêtement de la collection, sur écran étroit et large. |
| AC-2.4 | §3.2 · US#2 · AC#4 | Chaque vêtement affiche les informations suivantes :<br>- Une image<br>- Un titre<br>- La taille<br>- Le prix | P2-S1 | DEC-F07, DEC-F09, DEC-D04 | Vérifier image, titre, taille et prix de chaque carte. |
| AC-2.5 | §3.2 · US#2 · AC#5 | Au clic sur une entrée de la liste, le détail est affiché (voir US#3) | P2-S1 | DEC-T10, DEC-D04 | Cliquer sur une carte et comparer le détail au vêtement choisi. |
| AC-2.6 | §3.2 · US#2 · AC#6 | Cette liste de vêtements est récupérée de la base de données | P2-S1 | DEC-T01, DEC-T02, DEC-T07 | Charger des données Firestore et constater dans l’interface une modification contrôlée du jeu de démonstration. |

### US#3 : [MVP] Détail d’un vêtement

> En tant qu’utilisateur connecté, je souhaite voir le détail d’un vêtement afin de pouvoir vérifier si elle me convient et l’ajouter dans mon panier

| ID | Source TP2 | Critère du professeur | Sprint | Décisions | Preuve attendue |
| --- | --- | --- | --- | --- | --- |
| AC-3.1 | §3.3 · US#3 · AC#1 | La page de détail est composée des informations suivantes :<br>- Une image<br>- Un titre<br>- Une catégorie (Pantalon, Short, Haut, &)<br>- La taille<br>- La marque<br>- Le prix | P2-S1 | DEC-F07, DEC-F08, DEC-F09, DEC-D04 | Comparer les six informations du détail à l’enregistrement catalogue. |
| AC-3.2 | §3.3 · US#3 · AC#2 | La page est également composée d’un bouton « Retour » pour retourner à la liste des vêtements et d’un bouton « Ajouter au panier », ajoutant le vêtement dans le panier de l’utilisateur (ajout en base) | P2-S1 | DEC-F05, DEC-T01, DEC-T02, DEC-D04 | Vérifier le retour à la liste, puis l’ajout et la création réelle dans le panier du bon UID. |

### US#4 : [MVP] Le panier

> En tant qu’utilisateur connecté, je souhaite voir mon panier afin de le vérifier avant achat

| ID | Source TP2 | Critère du professeur | Sprint | Décisions | Preuve attendue |
| --- | --- | --- | --- | --- | --- |
| AC-4.1 | §3.4 · US#4 · AC#1 | Au clic sur le bouton « Panier », la liste des vêtements du panier de l’utilisateur est affichée avec les informations suivantes :<br>- Une image<br>- Un titre<br>- La taille<br>- Le prix | P2-S2 | DEC-F05, DEC-T01, DEC-T02, DEC-T07 | Ouvrir le panier du compte connecté. Vérifier isolation, doublons et les quatre informations de chaque article. |
| AC-4.2 | §3.4 · US#4 · AC#2 | Un total général est affiché à l’utilisateur (somme de tous les vêtements du panier) | P2-S2 | DEC-F05, DEC-F06, DEC-F07, DEC-T01 | Comparer la somme au total affiché, avec doublons et panier vide à 0 DH. |
| AC-4.3 | §3.4 · US#4 · AC#3 | A droite de chaque vêtement, une croix permet à l’utilisateur de retirer un produit. Au clic sur celle-ci, le produit est retiré de la liste et le total général mis à jour | P2-S2 | DEC-F05, DEC-T01, DEC-T02 | Cliquer sur la croix à droite. Vérifier suppression d’une seule entrée en base et recalcul du total. |
| AC-4.4 | §3.4 · US#4 · AC#4 | Aucun autre bouton d’action n’est présent sur la page (pas de paiement pour le moment) | P2-S2 | DEC-F06, DEC-D04 | Examiner le panier rempli et vide. Les seules actions dans le contenu sont les croix présentes sur les articles. |

### US#5 : [MVP] Profil utilisateur

> En tant qu’utilisateur connecté, je souhaite accéder aux informations de mon profil afin d’en vérifier l’exactitude et de les modifier au besoin

| ID | Source TP2 | Critère du professeur | Sprint | Décisions | Preuve attendue |
| --- | --- | --- | --- | --- | --- |
| AC-5.1 | §3.5 · US#5 · AC#1 | Au clic sur le bouton « Profil », les informations de l’utilisateur s’affichent (récupérées en base de données) | P2-S3 | DEC-T01, DEC-T02, DEC-T07 | Ouvrir Profil avec les deux comptes à tour de rôle. Comparer à leurs documents Firestore. |
| AC-5.2 | §3.5 · US#5 · AC#2 | Les informations sont :<br>- Le login (readonly)<br>- Le password (offusqué)<br>- L’anniversaire<br>- L’adresse<br>- Le code postal (affiche le clavier numérique et n-accepte que les chiffres)<br>- La ville | P2-S3 | DEC-F04, DEC-F12, DEC-T01 | Vérifier six champs, login verrouillé, champ nouveau Password masqué, date, clavier numérique demandé et rejet des caractères non numériques dans le code postal. |
| AC-5.3 | §3.5 · US#5 · AC#3 | Un bouton « Valider » permet de sauvegarder les données (en base de données) | P2-S3 | DEC-F04, DEC-F12, DEC-T01, DEC-T02, DEC-T09 | Sauvegarder, recharger et vérifier Firestore. Si nouveau mot de passe saisi, vérifier le changement dans Auth et couvrir la réauthentification. |
| AC-5.4 | §3.5 · US#5 · AC#4 | Un bouton « Se déconnecter » permet de revenir à la page de login | P2-S3 | DEC-F03, DEC-T07, DEC-T10 | Se déconnecter, vérifier le retour à Login, puis l’inaccessibilité des pages privées via retour navigateur. |

### US#6 : Ajouter un nouveau vêtement

> En tant qu’utilisateur connecté, je souhaite pouvoir ajouter un nouveau vêtement à partir de mon profil.

| ID | Source TP2 | Critère du professeur | Sprint | Décisions | Preuve attendue |
| --- | --- | --- | --- | --- | --- |
| AC-6.1 | §3.6 · US#6 · AC#1 | Sur mon profil, j’ai un bouton me permettant d’ajouter un nouveau vêtement | P3-S2 | DEC-T10, DEC-D04 | Depuis Profil, cliquer sur le bouton d’ajout et ouvrir le formulaire. |
| AC-6.2 | §3.6 · US#6 · AC#2 | Au clic sur ce bouton, un formulaire s’affiche me permettant de saisir les informations<br>suivantes :<br>- Une image<br>- Un titre<br>- Une catégorie (Pantalon, Short, Haut, &) : Ce champ est non éditable et doit être automatiquement défini quand l’image est uploadée<br>- La taille<br>- La marque<br>- Le prix (affiche le clavier numérique et n-accepte que les chiffres) | P3-S2 | DEC-F07, DEC-F08, DEC-F09, DEC-F10, DEC-F11, DEC-F12, DEC-T03, DEC-T05 | Vérifier six champs, upload, catégorie automatique en lecture seule, taille choisie et filtrage numérique du prix. Vérifier la nouvelle classification après remplacement d’image. |
| AC-6.3 | §3.6 · US#6 · AC#3 | Un bouton « Valider » permet de sauvegarder les données (en base de données) | P3-S2 | DEC-F11, DEC-F12, DEC-T01, DEC-T02, DEC-T04 | Valider, vérifier le document et son URL en base et constater le vêtement dans le catalogue. Essayer aussi un formulaire incomplet. |

**Traçabilité des sources.** Les cellules « Source TP2 » renvoient à la section, à l’US et au numéro d’acceptance criterion du sujet original fourni par le professeur. Sa transcription est reproduite plus haut; aucun PDF ou URL source distinct n’a été fourni. Les critères décrivent les exigences professorales; les décisions de conception restent dans le registre ci-dessous et ne sont pas présentées comme des exigences du professeur.

**Interprétations et décisions liées aux critères.** Ces choix sont distincts des exigences professorales. Aucun n’est proposé à la suppression; ils sont conservés conformément aux arbitrages approuvés.

| Décision approuvée | Critère(s) lié(s) | Complexité, bénéfice et impact examinés | Traitement |
| --- | --- | --- | --- |
| DEC-F04 — garder le champ de changement de mot de passe vide, facultatif et masqué; ne jamais lire ni stocker le mot de passe existant | AC-5.2, AC-5.3 | Complexité faible dans Firebase Auth; évite l’exposition d’un secret non récupérable et autorise un changement explicite. Le champ ne révèle pas le mot de passe actuel, ce qui diffère potentiellement de la lecture littérale du sujet. | Conserver. L’acceptation de cette interprétation par le professeur reste à confirmer. |
| DEC-D04, DEC-D05 — présenter tous les vêtements dans une grille complète et défilable | AC-2.3 | La grille réutilise le catalogue et ses mises en page responsive; elle permet de parcourir la collection sans ajouter un contrôle distinct. Le terme « liste déroulante » peut toutefois désigner un autre format. | Conserver. Documenter et confirmer l’interprétation si le format est contesté. |
| DEC-F07 — exprimer les prix en MAD/DH et utiliser des entiers positifs | AC-4.2, AC-6.2 | L’affichage cohérent du prix et du total est simple; la monnaie locale facilite la démonstration. Le TP2 ne spécifie ni monnaie, ni contrainte d’entier. | Conserver comme décision produit; ne pas l’attribuer au professeur. |
| DEC-F08 — classifier six catégories | AC-3.1, AC-6.2 | Le regroupement des 15 classes du modèle en six catégories ajoute une étape de mapping, mais couvre davantage de types de vêtements que les exemples partiels du sujet. Il influe sur la qualité de prédiction. | Conserver comme périmètre IA approuvé; le TP2 ne fixe pas une liste exhaustive de six catégories. |

Le parcours CRUD à démontrer sur Firestore couvre **Create** (panier, vêtement), **Read** (catalogue, panier, profil), **Update** (profil) et **Delete** (entrée de panier). La mise à jour du mot de passe relève de Firebase Auth. Objectif de note 20/20.

## Exigences académiques et de remise — distinctes des 25 critères fonctionnels

| ID | Source TP2 | Exigence professorale | Preuve / état |
| --- | --- | --- | --- |
| ACAD-01 | §1, §3 | Appliquer le MVP et les User Stories; préfixer les US qui composent le MVP par `[MVP]`. | US#1 à US#5 sont marquées `[MVP]`; US#6 est séparée comme bonus IA. **PASS documentaire.** |
| ACAD-02 | §2, « Pour résumer » | Respecter le barème : MVP fonctionnel 12/20 minimum, IA jusqu’à 4, qualité du code jusqu’à 2, design jusqu’à 2. | Barème conservé; l’estimation de note est indicative et ne remplace pas l’évaluation du professeur. |
| ACAD-03 | §2, paragraphe sur les ressources | Les ressources Internet sont permises si elles sont appropriées et comprises; éviter de retrouver exactement le même code dans deux projets. | Sources et licences sont consignées lorsqu’elles sont connues. Provenance des images du catalogue incomplète; l’originalité inter-projets et l’explication orale doivent être arbitrées/démontrées par l’étudiant. **PARTIAL.** |
| ACAD-04 | §2, échéance | Remettre le TP au plus tard dimanche 6 décembre à 23 h 59. | Échéance enregistrée; la remise n’est ni effectuée ni vérifiée. **PENDING.** |
| ACAD-05 | §2, consigne de remise | Envoyer un courriel à `mathieu.miollan@gmail.com` contenant un lien vers le dépôt Git. | Dépôt privé; accès du professeur non vérifié. Aucun courriel envoyé; remise soumise à un accord humain distinct. **PENDING.** |
| ACAD-06 | §2, consigne README | Indiquer dans le README deux utilisateurs (login/password). | Section présente dans README. Les identifiants sont des comptes de démonstration partagés; leur portée et l’accès du professeur au dépôt privé doivent être vérifiés avant la remise. **PARTIAL.** |
| ACAD-07 | §2, exemple d’informations facultatives | Indiquer, si utile, les images IA et les fonctionnalités réalisées ou non réalisées. | README décrit le fonctionnement, les limites IA, les licences et les risques connus. **PASS documentaire**, sous réserve des limites d’ACAD-03. |

## Registre des 38 décisions

La revue initiale avait approuvé 37 décisions et laissé DEC-T05 **AGREED_IN_PRINCIPLE**. Le 3 décembre 2026, l’orchestrateur a approuvé DEC-T05 pour la démonstration TP2 et autorisé le démarrage de P3-S2. La révision Web-only approuvée dans le message `43a0e335-10a3-4f2a-bde2-107a66be91a7` prévaut sur les propositions multiplateformes antérieures. La validation conditionnelle de DEC-T05 figure dans le message `3ba86cc4-2d15-4272-8350-d1dcf3aad29f`.

### Exigences fonctionnelles

| Décision | Statut | Règle retenue |
| --- | --- | --- |
| DEC-F01 | APPROVED | Authentification par adresse email avec le libellé imposé « Login ». |
| DEC-F02 | APPROVED | Firebase Auth, puis vérifier le profil Firestore sous le même UID avant d’ouvrir Acheter. Profil absent après authentification : fermer la session, conserver l’écran Login et journaliser un code non sensible. Échec d’identifiants : log console et message générique. |
| DEC-F03 | APPROVED | Nouvelle connexion à chaque lancement. Session conservée pendant la navigation de cette instance. Au logout, vider l’état en mémoire et empêcher le retour aux pages privées. |
| DEC-F04 | APPROVED | Champ de nouveau mot de passe facultatif, vide au départ et masqué. Modification réelle dans Firebase Auth avec réauthentification si exigée. Mot de passe existant jamais récupéré ou journalisé. Sauvegarde personnelle dans Firestore et résultat explicite en cas de succès partiel entre les deux services. |
| DEC-F05 | APPROVED | Doublons autorisés avec une entrée distincte par ajout. La croix supprime une seule entrée. |
| DEC-F06 | APPROVED | Panier vide informatif, total 0 DH, BottomNavigationBar conservée, aucun bouton d’action supplémentaire. |
| DEC-F07 | APPROVED | Prix en MAD, entiers strictement positifs, affichés au format « 299 DH ». Total en entiers. |
| DEC-F08 | APPROVED | Six catégories : Pantalon, Short, Haut, Veste, Robe, Jupe. |
| DEC-F09 | APPROVED | Haut et Veste : XS, S, M, L, XL, XXL. Pantalon, Short, Robe et Jupe : 34, 36, 38, 40, 42, 44, 46, 48. Taille choisie par l’utilisateur après prédiction, stockée en chaîne. Réinitialiser la sélection au changement d’image. |
| DEC-F10 | APPROVED | Top-1 parmi les six catégories, sans seuil de confiance par image. Les erreurs techniques bloquent la sauvegarde, permettent de réessayer et gardent l’application utilisable. |
| DEC-F11 | APPROVED | Upload Cloudinary automatique à la sélection, puis classification automatique sur succès, éventuellement depuis les octets locaux. Catégorie en lecture seule, validation bloquée pendant les traitements, résultat d’une ancienne image ignoré. Création Firestore au clic sur Valider. |
| DEC-F12 | APPROVED | Login email valide et Password non vide. Profil avec naissance non future, adresse et ville non vides, code postal composé de chiffres, nouveau mot de passe facultatif selon la politique Auth. Ajout exige image uploadée, titre, catégorie classée, taille compatible, marque, prix entier positif et saisie numérique. |
| DEC-F13 | APPROVED | Deux comptes de démo fictifs et paniers initiaux vides. Profils à Casablanca, Gauthier (20060) et Derb Omar (20080). Douze vêtements, deux par catégorie, avec marque et image Cloudinary. Comptes et données à provisionner et vérifier. |

### Architecture et technique

| Décision | Statut | Règle retenue |
| --- | --- | --- |
| DEC-T01 | APPROVED | Firestore `users`, `clothes`, sous-collection `cartItems` par UID, référence `clothingId`, total calculé dynamiquement. Identité et mot de passe dans Firebase Auth. |
| DEC-T02 | APPROVED | Moindre privilège, isolation par UID, champs et références validés, opérations strictement autorisées par ressource, Firebase Emulator Suite. |
| DEC-T03 | APPROVED | Cloudinary gratuit envisagé, HTTPS avec preset unsigned restrictif, JPG/JPEG/PNG/WebP et 5 Mo contrôlés côté Flutter. ID générés, pas d’écrasement, aucun secret client. Risque de consommation externe du quota accepté au stade de la conception. |
| DEC-T04 | APPROVED | Delete Token temporaire pour les images abandonnées ou remplacées lorsque possible. Garder l’image pour réessayer après un échec IA ou Firestore. Nettoyage manuel du reste après vérification des références Firestore, sans changement de schéma. |
| DEC-T05 | APPROVED | Pour la démonstration TP2, modèle FP32 `dima806/clothes_image_detection` (ViT), export ONNX et exécution locale dans le navigateur. Regroupement de 15 à 6 classes par somme des probabilités puis Top-1. Le benchmark local atteint 68,3 % (41/60). La revue humaine des annotations et le premier chargement sur le réseau de démonstration restent à vérifier. |
| DEC-T06 | APPROVED | 60 images distinctes et annotées manuellement, 10 par catégorie. Comparer modèle original et ONNX, sans entraînement initial. Relation aux critères et mesures dans la section Tests et preuves. |
| DEC-T07 | APPROVED | `setState` pour navigation, formulaires, upload et classification. `AuthProvider`, `ClothingProvider` et `CartProvider` avec ChangeNotifier et MultiProvider. Réinitialiser les états personnels à la déconnexion. |
| DEC-T08 | APPROVED | Flutter Web exclusivement, ordinateurs, tablettes et mobiles via navigateur. Android, iOS, Windows, macOS et Linux natifs hors périmètre. Benchmark IA Web. |
| DEC-T09 | APPROVED | Online-first. Gérer repos initial, chargement, succès, vide et erreur. Messages français, délais et nouvelles tentatives contrôlés, doubles clics bloqués, saisie préservée. Journaux sans données sensibles. |
| DEC-T10 | APPROVED | Architecture légère en quatre responsabilités : présentation, état, services et modèles. Quatre services, trois Providers, Navigator Flutter, accès direct aux services gérés. |

#### Données et permissions

| Chemin | Contrat | Droits applicatifs |
| --- | --- | --- |
| `users/{uid}` | UID Auth, `login` immuable, `birthday` Timestamp avec convention UTC, `address`, `postalCode` et `city` en chaînes. Le code postal préserve les zéros initiaux. | Lecture et modification du profil propre. Création via provisionnement contrôlé, suppression interdite côté application. Champs additionnels refusés. |
| `clothes/{clothingId}` | `imageUrl` HTTPS du Cloudinary Clothify, `title`, `category`, `size`, `brand`, `price` entier positif. | Lecture et création par utilisateurs authentifiés avec profil Clothify. Modification et suppression interdites côté application. |
| `users/{uid}/cartItems/{cartItemId}` | `clothingId` vers un vêtement existant. Une entrée par ajout, prix et total dérivés du catalogue. | Lecture, création et suppression pour le propriétaire. Modification et accès croisé interdits. |

Refuser les accès anonymes aux données. Firestore contrôle les types, valeurs, champs, tailles et références, en complément de la validation Flutter. Tester les droits autorisés et les refus avec les deux UID dans Firebase Emulator. Firebase Auth est la source des mots de passe. Les logs excluent mots de passe, secrets, jetons et données personnelles.

#### Flux Web et hébergement

Flutter/Dart → présentation (`Navigator`, écrans, widgets, thèmes) → état partagé → services (`AuthService`, `FirestoreService`, `CloudinaryService`, `ClassificationService`) → Firebase Auth, Cloud Firestore, Cloudinary et Runtime ONNX local si validé. Modèles transversaux `UserProfile`, `Clothing` et `CartItem`. Hébergement statique prévu sur Firebase Hosting après autorisation humaine. Aucun serveur applicatif personnalisé.

Flux IA prévu : fichier validé côté client → upload Cloudinary → prédiction locale → taille choisie → création Firestore. Utiliser le Delete Token temporaire pour tenter d’enlever un upload abandonné. Conserver les images liées à un document confirmé. Une écriture dont l’état est incertain doit être vérifiée avant de réessayer ou de nettoyer son image. La confirmation suit l’écriture effective.

Restreindre le preset unsigned et surveiller l’usage. La limite de 5 Mo dans Flutter ne protège que le parcours dans l’application. Vérifier les restrictions effectives et la disponibilité du Delete Token dans la configuration choisie. Toute évolution vers un upload signé ou un service supplémentaire demande un arbitrage.

### Méthode et livraison

| Décision | Statut | Règle retenue |
| --- | --- | --- |
| DEC-E01 | APPROVED | GitHub Project Clothify, 5 milestones, 9 issues de sprint. Statuts Backlog, Todo, In Progress, Testing, Awaiting Validation, Done, Blocked. Vues Development Board, Sprint Overview, Roadmap, Human Validation, Blocked Items. Chaque issue suit LEARN/BUILD/TEST/REVIEW, critères, dépendances, preuves et acceptation. |
| DEC-E02 | APPROVED | GitHub Actions sur le périmètre Web. `ci.yml` automatique (format, analyse, tests, build Web), `security.yml` automatique (Emulator), `project-sync.yml` automatique (statuts), `deploy-web.yml` manuel (Firebase Hosting après accord). Benchmark IA en P3-S1. Moindre privilège, secrets via Actions, permissions et quotas à vérifier. |
| DEC-E03 | APPROVED | GitHub Flow, main protégée, une branche par sprint, Conventional Commits, commits et pushs intermédiaires automatisables dans le mandat, PR et Merge Commit après accord humain, sans auto-merge. |
| DEC-E04 | APPROVED | Matrice des 25 critères, six niveaux de vérification, Emulator, tests manuels et de régression, preuves et Definition of Done. |
| DEC-E05 | APPROVED | Human Acceptance Gate, progression, résultat technique et acceptation distincts. Autorisations explicites pour démarrer, accepter, merger si applicable et clôturer. Accords groupables si nommés. Nouvelle validation après modification. |
| DEC-E06 | APPROVED | Balanced & Adaptive Engineering, autonomie L1 à L4 liée au risque et à l’apprentissage, protocole BUILD, blocages explicites. Voir [AGENTS.md](AGENTS.md). |
| DEC-E07 | APPROVED | LEARN et REVIEW obligatoires, trois profondeurs pédagogiques, exercices, Knowledge Check, Learning Acceptance Gate, revue par sévérité et documentation minimale. Voir [AGENTS.md](AGENTS.md). |
| DEC-E08 | APPROVED | 5 phases, 9 sprints du 2 au 6 décembre 2026, 21 h estimées. Priorité MVP, IA sur preuve de faisabilité, marge de remise et contingence. |
| DEC-E09 | APPROVED | 25 critères et démonstration des CRUD, compréhension du code, sources et licences vérifiées, usage IA transparent, simulation de soutenance, README à deux comptes vérifiés à terme, Academic Compliance Gate et accord de remise. L’orchestrateur confirme que l’usage de l’IA est autorisé, avec obligation de comprendre les contributions. |

### Design

| Décision | Statut | Règle retenue |
| --- | --- | --- |
| DEC-D01 | APPROVED | Luxury Minimalist, noir, ivoire et beige, Light Mode, Material 3 personnalisé, couleurs centralisées dans ThemeData. Contraste cible WCAG AA. Texte et icône actifs distincts. |
| DEC-D02 | APPROVED | Playfair Display pour titres et Inter pour interface, polices locales, ThemeData/TextTheme, échelle responsive et respect de l’agrandissement du texte. |
| DEC-D03 | APPROVED | Luxury Wordmark, « Everyday Elegance », versions principale et horizontale, favicon Web, assets locaux et composant BrandLogo, sans animation. |
| DEC-D04 | APPROVED | Six maquettes conceptuelles : Login, Acheter, Détail, Panier, Profil et Ajout intelligent depuis Profil. Navigation inférieure, grille défilable, formulaires minimalistes et SnackBars. États de chargement, vide, erreur et confirmation. |
| DEC-D05 | APPROVED | LayoutBuilder et composants Flutter natifs. 2 colonnes sous 600 px, 3 à partir de 600 px et sous 1024 px, 4 à partir de 1024 px. Contenu plafonné à 1440 px. BottomNavigationBar permanente sur la navigation principale authentifiée à toutes les largeurs. |
| DEC-D06 | APPROVED | Design System léger, tokens centralisés pour couleurs, texte, espacements base 4 px, rayons et breakpoints. Material 3 et composants réutilisables. États interactifs et Visual Quality Gate en P4-S1. |

Cartes catalogue au ratio 4:5. Images de détail aux proportions préservées. Boutons d’au moins 48 px logiques, icônes Material, ombres légères, interface française avec libellés imposés et slogan conservés. Réutiliser les composants de navigation, cartes, champs et retours chargement/vide/erreur. Vérifier clavier, focus visible, contraste, libellés accessibles et redimensionnement du texte.

## Planning — 21 h estimées

5 phases, 9 sprints. Dates prévisionnelles en décembre 2026, heures locales de Casablanca. Les 21 h constituent une estimation optimiste.

| Sprint | Objectif | Date | Charge estimée |
| --- | --- | --- | ---: |
| P0-S1 | Requirements & Planning, consolidation, vérification documentaire | 2 déc. | 1 h |
| P1-S1 | Foundation, configuration Flutter Web et Firebase, GitHub et vérifications de faisabilité CI | 2–3 déc. | 3 h |
| P1-S2 | Authentification et vérification du profil | 3 déc. | 2 h |
| P2-S1 | Catalogue et détail | 4 déc. | 2 h |
| P2-S2 | Panier | 4 déc. | 2 h |
| P2-S3 | Profil | 4 déc. | 2 h |
| P3-S1 | Faisabilité IA et benchmark Web | 5 déc. | 3 h |
| P3-S2 | Intégration IA si P3-S1 et DEC-T05 validés | 5 déc. | 3 h |
| P4-S1 | Audit final, conformité académique et livraison | 6 déc. | 3 h |
| **Total** | | | **21 h** |

MVP cible le 4 décembre avec 22 critères vérifiés et acceptés. Bonus IA le 5 décembre sous réserve du benchmark. Remise cible le 6 décembre avant 18 h. Échéance officielle dimanche 6 décembre 2026 à 23 h 59. La contingence priorise le MVP et réduit d’abord les optimisations, détails décoratifs et automatisations facultatifs. Modèle plus léger ou report du bonus IA après arbitrage. Conserver les critères MVP, la sécurité essentielle, les tests et les validations humaines.

## Risques et dépendances ouvertes

| Risque ou dépendance | Niveau | Action / preuve attendue |
| --- | --- | --- |
| Compréhension et attribution des contributions IA | À vérifier en revue | Expliquer les changements, vérifier la compréhension avec le Knowledge Check et consigner les sources et licences applicables. |
| Délai court et configuration Firebase | Élevé | Prioriser le MVP. Vérifier la configuration Web, l’accès et le provisionnement lors des sprints autorisés. |
| ONNX Web, opérateurs, poids, mémoire, latence, précision | Élevé | Exécuter le benchmark P3-S1 dans le navigateur cible, décider de DEC-T05 avec preuves et accord humain. |
| Accès Firestore entre utilisateurs et validation du schéma | Moyen | Emulator, commandes de test reproductibles, deuxième UID, rejet des écritures et références invalides. |
| Cloudinary unsigned, images orphelines et contournement des contrôles Flutter | Moyen | Vérifier le preset, la taille côté application, le Delete Token et les références étape par étape. Surveiller l’usage du quota. |
| Quotas, conditions et coût effectif | Moyen | Vérifier les offres retenues de Firebase (Auth, Firestore, Hosting), Cloudinary et GitHub Actions/Projects avant configuration et démo. Objectif 0 DH. |
| Permissions GitHub, protection de main et workflows | Moyen | Dépôt privé et accès Projects vérifiés. GitHub refuse la protection native de main avec l’offre actuelle. Conserver le passage par PR et l’accord humain. Solde Actions, automatisation du tableau et accès de déploiement restent à vérifier. |
| Licences du modèle, de son export, des images, du dataset, des polices et dépendances | À vérifier | Vérifier droits de réutilisation et redistribution, consigner provenance et attributions, retirer les ressources sans autorisation adaptée. |
| Interprétation de « liste déroulante » | À vérifier à l’acceptation | Montrer la collection Firestore complète et défilable aux tailles prévues. Arbitrer la présentation si le professeur impose une forme précise. |

## Tests et preuves

| Niveau | Scénarios et preuves prévues |
| --- | --- |
| Unitaire | Modèles, validateurs, catégories et tailles, total panier, doublons, regroupement 15 → 6. |
| Provider | Connexion et profil absent, catalogue et rafraîchissement, panier et changement de compte, états asynchrones. |
| Widget | Libellés, masquage, formulaire numérique, navigation, actions et états. Contrôle des tailles d’écran et du clavier. |
| Sécurité et IA | Emulator : Auth/profil, accès anonyme et croisé, schéma, référence absente, droits CRUD. Cloudinary : format, taille, échec, retry, nettoyage. P3-S1 : benchmark et compatibilité Flutter Web. |
| Intégration | Parcours login → lecture catalogue → détail → création/suppression panier → modification profil → logout, puis upload/classification/sauvegarde si validés. Cas d’erreur réseau et absence de fuites entre comptes. Régression du MVP après intégration IA. |
| Acceptation humaine | Exécuter les scénarios de la matrice, démontrer les 4 CRUD, les deux comptes, l’accessibilité et le rendu. Relever résultat et preuve par critère. |

**Benchmark DEC-T05/T06.** Constituer 60 images autorisées, 10 par catégorie, avec annotations et répartition conservées. Comparer original et ONNX sur les mêmes images. Consigner révision du modèle, mapping des labels, configuration navigateur, Top-1 global et par catégorie, matrice de confusion, latence, poids, mémoire et taux de succès technique. Vérifier une prédiction dans les six catégories sur toutes les images valides, l’exécution locale et l’absence de crash sur l’échantillon. Accuracy indicative ≥ 60 % sur l’ensemble, sans seuil de confiance par image. Mesurer les effets d’une éventuelle quantification. En cas d’incompatibilité, de poids ou de latence inacceptable, ou de résultat insuffisant, soumettre le compromis ou un modèle plus léger à l’orchestrateur.

**Visual Quality Gate.** En P4-S1, vérifier les maquettes, la palette, la typographie, les espacements, les composants, l’identité, le responsive, le contraste, les états et l’absence de débordement. Largeurs en pixels logiques : 320, 390, 599, 600, 768, 1023, 1024, 1440 et 1920. Vérifier la grille 2/3/4 colonnes, la navigation, le clavier, le focus, le zoom et la lisibilité.

**Definition of Done d’un sprint de développement.** Critères implémentés, format/analyse et build Web, vérifications automatisées, régressions et tests manuels applicables, revue, preuves dans l’issue/PR, entrée append-only, acceptation humaine, merge autorisé si applicable et clôture explicite. Consigner tout écart, résultat incertain ou contrôle non exécuté. Les tests applicatifs suivent les sprints concernés. Le benchmark FP32 accepté a été exécuté sur 60 images et atteint 68,3 % (41/60); sa précision générale n’est pas établie. Les droits des images du catalogue, les règles de production et le preset Cloudinary demeurent des contrôles ouverts.

## Human Acceptance Gate — P0-S1

| Livrable ou validation | État |
| --- | --- |
| Analyse, revue des décisions, architecture, planning, stratégie de tests, maquettes et Design System | Conception approuvée |
| Quatre fichiers et cohérence de leur contenu | Vérifiés dans le dossier Clothify |
| Consolidation à la racine du projet | Terminée. Les quatre copies concordaient avec le lot vérifié avant mise à jour des statuts locaux |
| Vérification technique de P0-S1 | Vérification documentaire locale terminée. 0/25 critères fonctionnels exécutés |
| Human Acceptance | Accepted — `ACCEPT P0-S1`, 2 décembre 2026 |
| Clôture de P0-S1 | Done — `CLOSE P0-S1`, 2 décembre 2026 |
| P1-S1 | Done. [Rapport de clôture](https://github.com/itsghali/Clothify/issues/2) |
| P1-S2 | [Authentification et preuves](https://github.com/itsghali/Clothify/issues/3) |

1. Ouvrir les quatre documents dans le dossier Clothify. Relire les responsables et autorisations dans AGENTS.md, l’entrée d’intégration à la fin du CHANGELOG.md et l’état du projet dans le README.md.
2. Relire les 25 lignes contre le TP2, vérifier 37 décisions approuvées et DEC-T05 conditionnelle, comparer les neuf charges, les dates, le périmètre Web et le budget cible. Confirmer les limites académiques et techniques ouvertes. Examiner les deux comptes prévus sans les déclarer opérationnels.
3. L’orchestrateur a prononcé `ACCEPT P0-S1`, puis `CLOSE P0-S1`, le 2 décembre 2026. L’orchestrateur a ensuite prononcé `START P1-S1`.

**Academic Compliance Gate — P4-S1.** Vérifier le barème et la traçabilité, lancer l’application depuis un clone après configuration, démontrer les critères et les quatre CRUD, vérifier deux connexions de démo et actualiser le README. Confirmer les licences, les attributions, la politique IA et la capacité de l’étudiant à expliquer le code lors d’une simulation. Vérifier l’accès du professeur au dépôt. Après accord humain de remise, l’étudiant transmet le lien Git selon la consigne citée plus haut.
