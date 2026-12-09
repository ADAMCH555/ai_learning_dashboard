# AI Learning Dashboard

Application Flutter multiplateforme permettant de suivre les performances académiques, d'analyser les tendances par module et de recevoir des conseils pédagogiques en **simulation locale** ou en **prédiction ML via FastAPI**. Le mode local, entièrement hors ligne, est activé par défaut.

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
pip install -r requirements.txt
uvicorn api:app --host 0.0.0.0 --port 8000 --reload
```

Sous Windows, activer l'environnement avec `.venv\Scripts\activate`.
Swagger : <http://localhost:8000/docs> ; état et métadonnées : <http://localhost:8000/health>.
Le modèle est chargé relativement à `api.py`, indépendamment du répertoire de lancement.
Un artefact absent ou illisible donne une réponse HTTP 503 et déclenche le repli Flutter.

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
- `backend/api.py` : API FastAPI (`GET /health`, `POST /predict`).
- `backend/requirements.txt` : dépendances de l'inférence.
- `backend/student_predictor.joblib` : export Colab fourni, copié depuis `note_predictor.joblib`.
- `backend/anonymized_student_assessments.csv` : jeu synthétique anonymisé fourni (2 000 lignes).
- `backend/test_api.py` et `test/ml_prediction_test.dart` : contrat API, prédictions et replis.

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

Dans **Recommandations**, activer « Prédiction IA (Modèle ML) » pour interroger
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
  Elles sont affichées depuis `/health`, sans recalcul sur les notes de l'utilisateur.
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
- Chaque carte indique sa source : **Simulation locale**, **Simulation locale
  (Repli)** ou **Modèle IA (nom et MAE)**.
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
3. Activer le mode ML : montrer Ridge Regression, MAE/R², les estimations et limites.
4. Vérifier le repli d'un module ayant moins de deux notes (Machine Learning dans
   les données initiales).
5. Arrêter FastAPI et cliquer sur Actualiser : vérifier la simulation locale.
6. Redémarrer FastAPI et actualiser, puis modifier une note pour voir le recalcul.

## Vérifications

Depuis la racine :

```bash
flutter analyze
flutter test
backend/.venv/bin/python -m pip install -r backend/requirements-dev.txt
backend/.venv/bin/python -m unittest backend.test_api
```
