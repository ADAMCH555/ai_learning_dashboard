# AI Learning Dashboard

Application Flutter multiplateforme permettant de suivre les performances académiques, d'analyser les tendances par module et de recevoir des conseils pédagogiques issus d'un moteur de règles entièrement local.

## Installation

```bash
flutter pub get
flutter run
```

## Architecture

- `lib/models/` : modèles `LearningModule`, `Assessment` et `LearningRecommendation`.
- `lib/data/mock_data.dart` : données illustratives initiales.
- `lib/data/recommendation_engine.dart` : calcul des moyennes, tendances et recommandations explicables.
- `lib/providers/learning_provider.dart` : état applicatif et CRUD via `ChangeNotifier`.
- `lib/screens/` : navigation, tableau de bord, modules, formulaires, recommandations et statistiques.
- `lib/widgets/` : cartes de modules, badges de tendance et bannière de simulation.

L'état est partagé avec `Provider`. Chaque ajout, modification ou suppression de note déclenche `notifyListeners()` et met instantanément à jour les écrans concernés.

## Règles de recommandation

- Une moyenne calculée avec aucune note produit l'état `N/A` et une priorité moyenne invitant à planifier un quiz diagnostique.
- Une seule note produit explicitement `Tendance indisponible`.
- À partir de deux notes, une variation strictement supérieure à `+0.25` indique une hausse, strictement inférieure à `-0.25` une baisse, sinon une tendance stable.
- Une moyenne inférieure à 10/20 produit une priorité forte.
- Une tendance descendante peut produire une priorité forte ou moyenne selon le coefficient.
- Les messages restent neutres et constructifs.

Toute recommandation porte la mention **`Simulation locale`** ou **`Résultat illustratif`**. Ces indicateurs ne constituent pas une évaluation des capacités de l'étudiant et ne remplacent pas l'avis d'un enseignant.
