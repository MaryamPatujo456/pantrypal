import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../constants/app_colors.dart';
import '../constants/app_strings.dart';
import '../providers/navigation_provider.dart';
import '../providers/settings_provider.dart';
import '../services/notification_service.dart';
import 'grocery/grocery_screen.dart';
import 'home/home_screen.dart';
import 'inventory/inventory_screen.dart';
import 'profile/profile_screen.dart';
import 'recipes/recipes_screen.dart';

/// The five main tabs with the bottom navigation bar.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  static const _tabs = [
    HomeScreen(),
    InventoryScreen(),
    RecipesScreen(),
    GroceryScreen(),
    ProfileScreen(),
  ];

  @override
  void initState() {
    super.initState();
    // Ask for notification permission once the first frame is shown.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (context.read<SettingsProvider>().notificationsEnabled) {
        context.read<NotificationService>().requestPermission();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final nav = context.watch<NavigationProvider>();
    return PopScope(
      canPop: nav.index == NavigationProvider.home,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) nav.goTo(NavigationProvider.home); // back button returns to Home
      },
      child: Scaffold(
        body: IndexedStack(index: nav.index, children: _tabs),
        bottomNavigationBar: Container(
          decoration: BoxDecoration(
            color: AppColors.white,
            boxShadow: [
              BoxShadow(
                color: AppColors.textDark.withValues(alpha: 0.06),
                blurRadius: 20,
                offset: const Offset(0, -4),
              ),
            ],
          ),
          child: NavigationBar(
            selectedIndex: nav.index,
            onDestinationSelected: nav.goTo,
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home_rounded),
                label: AppStrings.navHome,
              ),
              NavigationDestination(
                icon: Icon(Icons.kitchen_outlined),
                selectedIcon: Icon(Icons.kitchen_rounded),
                label: AppStrings.navPantry,
              ),
              NavigationDestination(
                icon: Icon(Icons.menu_book_outlined),
                selectedIcon: Icon(Icons.menu_book_rounded),
                label: AppStrings.navRecipes,
              ),
              NavigationDestination(
                icon: Icon(Icons.shopping_cart_outlined),
                selectedIcon: Icon(Icons.shopping_cart_rounded),
                label: AppStrings.navGrocery,
              ),
              NavigationDestination(
                icon: Icon(Icons.person_outline_rounded),
                selectedIcon: Icon(Icons.person_rounded),
                label: AppStrings.navProfile,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
