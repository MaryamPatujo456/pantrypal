# PantryPal — Setup & Run Guide

## 1. Copy the files into your project
Extract this zip **into your existing `pantrypal` folder** and allow it to
replace files. It does NOT touch `lib/firebase_options.dart` or
`android/app/google-services.json`, so your Firebase connection stays.

## 2. Install the remaining packages
```
flutter pub add flutter_local_notifications timezone image_picker
flutter pub get
```

## 3. Update Firestore security rules
Firebase console → Firestore Database → Rules → paste the contents of
`firestore.rules` → Publish.

## 4. Run
```
flutter clean
flutter run
```
The first build after adding packages takes several minutes.

## 5. Run the automated tests
```
flutter test
```

---

## Architecture (for your report and viva)

```
UI (screens/, widgets/)            what the user sees
  ↓ reads state / calls actions
Providers (providers/)             screen state, loading/errors (Provider)
  ↓
Logic (logic/)                     pure Dart: matching, substitutions, expiry, units
Repositories (repositories/)       Firestore reads/writes, recipe data source
  ↓
Services (services/)               Firebase Auth, notifications, preferences, images
```

| Feature | Main files |
|---|---|
| Authentication | `providers/auth_provider.dart`, `screens/authentication/` |
| Inventory | `providers/inventory_provider.dart`, `screens/inventory/` |
| Expiry tracking + reminders | `logic/expiry_helper.dart`, `services/notification_service.dart`, `screens/expiry/` |
| Cook With What You Have | `logic/recipe_matcher.dart`, `screens/recipes/recipes_screen.dart` |
| Substitutions | `logic/substitution_engine.dart`, `assets/data/substitutions.json` |
| Grocery list | `providers/grocery_provider.dart`, `screens/grocery/` |
| Meal planner + budget | `providers/meal_plan_provider.dart`, `screens/meal_planner/`, `screens/budget/` |
| Waste dashboard | `screens/stats/waste_stats_screen.dart` |
| Recipe dataset | `assets/data/recipes.json` via `repositories/recipe_sources/` |

### Firestore data model
All private data lives under `users/{uid}`:
`ingredients`, `favorites`, `grocery_items`, `meal_plans`, `budget_records`,
`cooking_history`, `notifications`. Recipes are a bundled local dataset
behind the `RecipeDataSource` interface, so an online API can replace it later.

No composite indexes are required: every query uses a single `orderBy`
inside one user's subcollection.
