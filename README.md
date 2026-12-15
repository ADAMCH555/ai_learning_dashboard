# AI Learning Dashboard

Application Flutter multiplateforme permettant de suivre les performances académiques, d'analyser les tendances par module et de recevoir des conseils pédagogiques en **simulation locale** ou en **prédiction ML via FastAPI**. Un **assistant de révision contextuel**, connecté à Gemini avec repli local, complète le suivi. Le mode local des recommandations, entièrement hors ligne, est activé par défaut.

## Interface et fonctionnalités

- Navigation latérale sur grand écran et barre de navigation inférieure sur mobile.
- Palette pédagogique claire/sombre : indigo pour les actions et statistiques,
  lavande pour les conseils IA, badges ambre, bleu et émeraude selon les résultats.
- Tableau de bord avec indicateurs réorganisés selon la largeur disponible.
- Profil des modules : radar des seuls modules notés, noms directs, seuil pointillé
  à **12/20**, infobulles avec la note et l'écart à la moyenne des modules notés.
- Moins de trois modules notés : barres horizontales, triées par note croissante.
  Les modules sans note figurent en bas avec le badge « Non évalué ».
- Badges du profil : priorité sous 12/20, consolidation de 12 à moins de 14,
  acquis à partir de 14 ; lien vers les recommandations du module le plus faible.
- Filtres par période et module dans **Statistiques** ; recherche dans **Mes modules**.
- Accès rapide au chat au-dessus du bouton d'ajout de note ; icônes de suppression rouges.

## Installation

```bash
flutter pub get
flutter run
```

### Serveur FastAPI (facultatif)

Utiliser **Python 3.11 ou 3.12** pour les dépendances du modèle exporté. Depuis la racine :

```bash
cd backend
python3.12 -m venv .venv
source .venv/bin/activate
python -m pip install -r requirements.txt
python -m uvicorn api:app --host 0.0.0.0 --port 8000 --reload
```

Sous Windows, activer l'environnement avec `.venv\Scripts\activate`.
Swagger : <http://localhost:8000/docs> ; état et métadonnées : <http://localhost:8000/health>.
`GET /health` renvoie HTTP 200 lorsque le serveur répond, indépendamment des
services IA : `status: "ok"` pour le serveur, `ml_available` pour le modèle
chargé et `gemini_configured` pour le client Gemini initialisé. Aucun appel
Gemini n'est effectué par ce diagnostic. Sans modèle ML, `model` et
`limitations` valent `null`, `metrics` vaut `{}` ; `/predict` renvoie toujours
503 et le chatbot reste utilisable.
Le modèle est chargé relativement à `api.py`, indépendamment du répertoire de lancement.
Un artefact absent ou illisible donne une réponse HTTP 503 et déclenche le repli Flutter.

Si `pip` renvoie `externally-managed-environment` malgré l'activation du `.venv`,
utiliser explicitement son interpréteur. Depuis `backend/` :

```bash
.venv/bin/python -m ensurepip --upgrade
.venv/bin/python -m pip install -r requirements.txt
.venv/bin/python -m uvicorn api:app --host 0.0.0.0 --port 8000 --reload
```

### Configuration réseau Flutter

- Android émulateur : `http://10.0.2.2:8000` par défaut.
- Linux, Windows, macOS, simulateur iOS et navigateur : `http://localhost:8000` par défaut.
- Téléphone physique : adresse LAN de l'ordinateur, sur le même réseau.

```bash
flutter run --dart-define=ML_API_URL=http://192.168.1.15:8000
```

Pour iOS/macOS, un nom local tel que `http://mon-ordinateur.local:8000` permet
d'utiliser l'autorisation réseau local configurée. Android autorise HTTP pour
cette API de démonstration. Une application web servie en HTTPS doit appeler une
API HTTPS pour éviter le blocage des contenus mixtes. Le serveur autorise les
origines CORS pour la démonstration web locale.

## Architecture

- `lib/models/` : modèles `LearningModule`, `Assessment` et `LearningRecommendation`.
- `lib/data/mock_data.dart` : données illustratives initiales.
- `lib/data/recommendation_engine.dart` : calcul des moyennes, tendances et recommandations explicables.
- `lib/providers/learning_provider.dart` : état applicatif et CRUD via `ChangeNotifier`.
- `lib/screens/` : navigation, tableau de bord, modules, formulaires, recommandations et statistiques.
- `lib/widgets/` : cartes de modules, badges de tendance et bannière de simulation.
- `lib/services/ml_prediction_service.dart` : client HTTP, délais d'attente, validation des réponses et repli par module.
- `lib/services/chatbot_service.dart` : contexte étudiant, conversation HTTP et repli hors ligne.
- `lib/screens/chatbot_screen.dart` : interface de discussion et suggestions adaptatives.
- `lib/widgets/global_action_fabs.dart` : boutons du chat et d'ajout d'évaluation.
- `lib/theme/app_palette.dart` : palette et thèmes clair/sombre.
- `backend/api.py` : API FastAPI (`GET /health`, `POST /predict`, `POST /chat`).
- `backend/requirements.txt` : dépendances de l'inférence.
- `backend/student_predictor.joblib` : export Colab fourni, copié depuis `note_predictor.joblib`.
- `backend/anonymized_student_assessments.csv` : jeu synthétique anonymisé fourni (2 000 lignes).
- `backend/test_api.py`, `test/ml_prediction_test.dart` et `test/chatbot_test.dart` :
  contrats API, prédictions, contexte du chat, navigation et replis.

L'état est partagé avec `Provider`. Chaque ajout, modification ou suppression de note déclenche `notifyListeners()` et met instantanément à jour les écrans concernés.
En mode ML, les modifications des notes ou des modules relancent les prédictions.
Les réponses obsolètes sont ignorées lors d'une nouvelle modification, d'un retour
au mode local ou de la destruction du provider.

## Règles de recommandation

- Une moyenne calculée avec aucune note produit l'état `N/A` et une priorité moyenne invitant à planifier un quiz diagnostique.
- Une seule note produit explicitement `Tendance indisponible`.
- À partir de deux notes, une variation strictement supérieure à `+0.25` indique une hausse, strictement inférieure à `-0.25` une baisse, sinon une tendance stable.
- Une moyenne inférieure à 10/20 produit une priorité forte.
- Une tendance descendante peut produire une priorité forte ou moyenne selon le coefficient.
- Les messages restent neutres et constructifs.

Le seuil visuel de validation du profil des modules est **12/20**. Les règles
historiques de recommandation conservent les seuils **10/13** décrits ci-dessus
et dans le contrat de prédiction ; ces deux notions sont distinctes.

## Section 9 — Modèle ML et architecture hybride

Dans **Recommandations**, activer « Prédiction IA » pour interroger
FastAPI. Désactiver ce sélecteur rétablit immédiatement les règles Dart.

### Modèle réellement fourni

- Algorithme : **Ridge Regression** (régression linéaire régularisée).
- Version scikit-learn de l'export : **1.6.1**, utilisée dans les dépendances
  plutôt que la version 1.5.2 du scénario initial.
- Données : **2 000 observations synthétiques anonymisées**.
- Cible : `next_score`, prochaine note sur 20.
- Variables, dans l'ordre : `average_score`, `last_score`, `trend_delta`,
  `total_minutes`, `assessment_count`, `coefficient`.
- Métriques enregistrées dans l'artefact Colab : **MAE = 0,682 point**, **R² = 0,963**.
  Elles sont disponibles dans `/health`, sans recalcul sur les notes de l'utilisateur.
  L'artefact ne documente pas le protocole de découpage entraînement/test.

Le CSV est conservé pour la traçabilité ; l'API ne réentraîne pas le modèle.
Les variables envoyées correspondent à la moyenne des notes, la dernière note
chronologique, la différence entre les deux dernières notes, la somme des durées,
le nombre de notes et le coefficient du module.

### Repli et transparence

- Moins de deux évaluations : simulation locale pour ce module, avec explication.
- Serveur absent, erreur HTTP, délai dépassé (3 secondes par requête) ou réponse
  invalide : simulation locale, sans bloquer les autres fonctionnalités.
- Les requêtes de prédiction des modules sont parallèles après `/health`.
- Les réponses valides restent utilisées même si un autre module échoue.
- Pendant le chargement, les recommandations locales restent visibles.
- Les cartes de recommandations affichent un badge simplifié **Simulation locale**
  ou **Modèle IA**, sans détails entre parenthèses. L'encart de métadonnées sous
  le sélecteur IA a été retiré ; les métriques et limites restent accessibles dans l'API.
- Le bouton « Actualiser les prédictions » permet de réessayer après le démarrage
  du serveur.

La sortie numérique est bornée à [0, 20]. Priorité forte sous 10 ; moyenne sous
13 ou si la prédiction est inférieure à la moyenne actuelle ; faible sinon.
L'estimation n'est ni une garantie ni une mesure des capacités de l'étudiant.
Les performances sur données synthétiques ne démontrent pas une généralisation
aux résultats réels. Cet outil sert uniquement d'aide à la révision, en complément
de l'avis d'un enseignant. En mode ML, seuls le nom du module et les indicateurs
agrégés sont transmis au serveur configuré.

## Démonstration

1. Démarrer FastAPI puis Flutter.
2. Ouvrir Recommandations : montrer le mode local par défaut.
3. Activer le mode ML : montrer les estimations et le badge « Modèle IA » ;
   consulter `/health` pour Ridge Regression, MAE/R² et les limites.
4. Vérifier le repli d'un module ayant moins de deux notes (Machine Learning dans
   les données initiales).
5. Arrêter FastAPI et cliquer sur Actualiser : vérifier la simulation locale.
6. Redémarrer FastAPI et actualiser, puis modifier une note pour voir le recalcul.

## Assistant de révision contextuel

Le bouton robot apparaît au-dessus de **Saisir une note**, sur mobile et desktop,
dans les quatre onglets, les détails d'un module et les recommandations ouvertes
depuis le profil. Il n'apparaît pas dans le formulaire ni dans le chat.
Depuis un détail, le bouton d'ajout présélectionne le module.

- `lib/services/chatbot_service.dart` : contexte actualisé à chaque message,
  client HTTP `/chat` et réponse locale si le serveur est indisponible.
- `lib/screens/chatbot_screen.dart` : conversation, questions rapides, état
  d'attente et saisie ; l'historique est conservé pendant l'ouverture du chat.
- `lib/widgets/global_action_fabs.dart` : double FAB avec identifiants Hero distincts.
- `backend/api.py` : endpoint `POST /chat`, indépendant de l'artefact de prédiction.

Le contexte comprend la moyenne générale pondérée et, par module, le coefficient,
la moyenne (ou `null`), la tendance, l'écart entre les deux dernières notes, la
durée d'étude et le nombre d'évaluations. Seuls les six messages précédents sont
envoyés ; le message courant est ajouté une seule fois.

### Interface du chat

- Les suggestions se trouvent **juste au-dessus de la zone de saisie**.
- Elles passent automatiquement à la ligne selon la largeur de l'écran.
  Leur zone défile verticalement si la place disponible est insuffisante.
- Questions rapides : module prioritaire, progression du premier module et plan
  de révision sur trois jours.
- Bulles distinctes pour les messages utilisateur et assistant, texte sélectionnable
  et badge indiquant la source de chaque réponse.
- Indicateur de chargement, blocage des doubles envois et défilement automatique
  vers les derniers messages.

### Modes du chatbot

1. **Gemini configuré** : réponse de `gemini-3.5-flash-lite`, badge
   « Assistant IA (Gemini) ». Les indicateurs et derniers échanges sont transmis
   à Gemini via le backend. La clé reste dans l'environnement du serveur.
2. **Sans clé, erreur Gemini ou réponse vide** : réponse déterministe du backend,
   badge « Simulation locale ».
3. **Serveur absent, réponse invalide ou délai de 25 secondes dépassé** : réponse
   Dart, badge « Simulation locale (Hors ligne) ».

Les règles locales proposent une priorité, une analyse de progression ou un plan
sur trois jours. Elles privilégient les moyennes sous **12/20** et les tendances
en baisse, puis la moyenne la plus basse. Une absence de note conduit à proposer
un diagnostic, jamais à conclure à une stabilité ou à une faiblesse. Les durées
du plan sont des suggestions, pas des observations.

### Activer Gemini

1. Obtenez une clé Gemini dans Google AI Studio.
2. Depuis la racine du dépôt, créez le fichier local de configuration :

```bash
cp backend/.env.example backend/.env
```

3. Ouvrez `backend/.env` et remplacez la valeur de `GEMINI_API_KEY` :

```dotenv
GEMINI_API_KEY=collez_votre_cle_ici
GEMINI_MODEL=gemini-3.5-flash-lite
```

Ne partagez pas cette clé et ne committez pas `backend/.env` : le fichier est
ignoré par Git. Ensuite, démarrez ou redémarrez le serveur depuis la racine :

```bash
cd backend
.venv/bin/python -m pip install -r requirements.txt
.venv/bin/python -m uvicorn api:app --host 0.0.0.0 --port 8000 --reload
```

Vérifiez `http://localhost:8000/health` : le client Gemini est configuré lorsque la réponse
contient `"gemini_configured": true` (cela ne garantit pas la validité de la clé,
le quota ou la disponibilité du service). Si cette valeur est `false`, vérifiez la
clé dans `backend/.env` et redémarrez FastAPI. Sans clé valide, le chat répond
avec les règles locales. `GEMINI_MODEL` permet de choisir le modèle ; la valeur
par défaut est **`gemini-3.5-flash-lite`**.

Le délai Gemini côté serveur est de **20 secondes**, avec une seule tentative.
Flutter attend jusqu'à **25 secondes** avant de répondre localement.
L'ancien délai de 8 secondes était refusé par l'API, qui exigeait au moins 10 secondes.
Après un changement de clé ou de modèle, redémarrez FastAPI. Après une
modification du service Flutter, effectuez un **Hot Restart**.

Les erreurs Gemini journalisent le modèle, le type d'erreur et le code HTTP,
sans afficher la clé. Un repli local ne signifie donc pas nécessairement que
FastAPI est arrêté : vérifier aussi la configuration Gemini et les logs du serveur.
`GET /health` indique `gemini_configured: true` lorsque le client Gemini est
initialisé ; cette valeur n'expose jamais la clé.

Le chat utilise la même configuration `ML_API_URL` que la prédiction.
La dépendance `google-genai==1.75.0` remplace la version retirée 0.3.0,
sans changer la version scikit-learn nécessaire au modèle Ridge.

### Démonstration du chat

1. Demander « Quel module réviser en priorité ? » : Dart est cité avec 11/20
   et sa tendance descendante initiale.
2. Modifier la dernière note de Dart de 8 à 18, rouvrir le chat et analyser
   Dart : sa moyenne est désormais 14,3/20 avec une hausse de 7 points.
3. Demander un plan sur trois jours.
4. Arrêter FastAPI : vérifier la réponse locale et son badge hors ligne.

## Vérifications

Depuis la racine :

```bash
flutter analyze
flutter test
backend/.venv/bin/python -m pip install -r backend/requirements-dev.txt
backend/.venv/bin/python -m unittest backend.test_api
```
