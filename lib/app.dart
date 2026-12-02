import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'constants/app_strings.dart';
import 'providers/auth_provider.dart';
import 'providers/favorites_provider.dart';
import 'providers/grocery_provider.dart';
import 'providers/history_provider.dart';
import 'providers/inventory_provider.dart';
import 'providers/meal_plan_provider.dart';
import 'providers/navigation_provider.dart';
import 'providers/recipe_provider.dart';
import 'providers/settings_provider.dart';
import 'repositories/favorites_repository.dart';
import 'repositories/grocery_repository.dart';
import 'repositories/history_repository.dart';
import 'repositories/inventory_repository.dart';
import 'repositories/meal_plan_repository.dart';
import 'repositories/recipe_repository.dart';
import 'repositories/recipe_sources/local_recipe_data_source.dart';
import 'repositories/user_repository.dart';
import 'screens/authentication/auth_gate.dart';
import 'screens/onboarding/onboarding_screen.dart';
import 'screens/splash/splash_screen.dart';
import 'services/auth_service.dart';
import 'services/image_storage_service.dart';
import 'services/notification_service.dart';
import 'services/preferences_service.dart';
import 'theme/app_theme.dart';
import 'utils/app_routes.dart';

/// Root widget: wires services, repositories and providers together
/// (dependency injection), then sets up the theme and routes.
class PantryPalApp extends StatelessWidget {
  const PantryPalApp({
    super.key,
    required this.preferences,
    required this.notifications,
  });

  final PreferencesService preferences;
  final NotificationService notifications;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        // Services
        Provider<PreferencesService>.value(value: preferences),
        Provider<NotificationService>.value(value: notifications),
        Provider<ImageStorageService>(create: (_) => ImageStorageService()),

        // App-wide state
        ChangeNotifierProvider(create: (_) => SettingsProvider(preferences)),
        ChangeNotifierProvider(create: (_) => NavigationProvider()),
        ChangeNotifierProvider(create: (_) => AuthProvider(AuthService(), UserRepository())),
        ChangeNotifierProvider(
          create: (_) => RecipeProvider(RecipeRepository(LocalRecipeDataSource())),
        ),

        // User data: these follow the signed-in user automatically.
        ChangeNotifierProxyProvider2<AuthProvider, SettingsProvider, InventoryProvider>(
          create: (ctx) => InventoryProvider(
            InventoryRepository(),
            notifications,
            ctx.read<ImageStorageService>(),
          ),
          update: (_, auth, settings, inventory) => inventory!
            ..updateSettings(settings)
            ..setUser(auth.uid),
        ),
        ChangeNotifierProxyProvider<AuthProvider, GroceryProvider>(
          create: (_) => GroceryProvider(GroceryRepository()),
          update: (_, auth, grocery) => grocery!..setUser(auth.uid),
        ),
        ChangeNotifierProxyProvider<AuthProvider, FavoritesProvider>(
          create: (_) => FavoritesProvider(FavoritesRepository()),
          update: (_, auth, favorites) => favorites!..setUser(auth.uid),
        ),
        ChangeNotifierProxyProvider<AuthProvider, HistoryProvider>(
          create: (_) => HistoryProvider(HistoryRepository()),
          update: (_, auth, history) => history!..setUser(auth.uid),
        ),
        ChangeNotifierProxyProvider<AuthProvider, MealPlanProvider>(
          create: (_) => MealPlanProvider(MealPlanRepository()),
          update: (_, auth, planner) => planner!
            ..setDefaultBudget(auth.profile?.weeklyBudget)
            ..setUser(auth.uid),
        ),
      ],
      child: MaterialApp(
        title: AppStrings.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        initialRoute: AppRoutes.splash,
        routes: {
          AppRoutes.splash: (_) => const SplashScreen(),
          AppRoutes.onboarding: (_) => const OnboardingScreen(),
          AppRoutes.authGate: (_) => const AuthGate(),
        },
      ),
    );
  }
}
