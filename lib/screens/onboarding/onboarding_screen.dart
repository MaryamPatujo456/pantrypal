import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../constants/app_colors.dart';
import '../../constants/app_sizes.dart';
import '../../constants/app_strings.dart';
import '../../services/preferences_service.dart';
import '../../utils/app_routes.dart';
import '../../widgets/primary_button.dart';

class _OnboardingPage {
  const _OnboardingPage(this.icon, this.title, this.description, this.accent, this.background);

  final IconData icon;
  final String title;
  final String description;
  final Color accent;
  final Color background;
}

/// Three introductory slides, shown only on first launch.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _current = 0;

  static const _pages = [
    _OnboardingPage(Icons.kitchen_rounded, AppStrings.onboardingTitle1,
        AppStrings.onboardingText1, AppColors.roseDeep, AppColors.roseLight),
    _OnboardingPage(Icons.restaurant_menu_rounded, AppStrings.onboardingTitle2,
        AppStrings.onboardingText2, AppColors.sageDeep, AppColors.sageLight),
    _OnboardingPage(Icons.shopping_basket_rounded, AppStrings.onboardingTitle3,
        AppStrings.onboardingText3, AppColors.beigeDeep, AppColors.beige),
  ];

  bool get _isLast => _current == _pages.length - 1;

  Future<void> _finish() async {
    await context.read<PreferencesService>().setOnboardingSeen();
    if (!mounted) return;
    Navigator.of(context).pushReplacementNamed(AppRoutes.authGate);
  }

  void _next() {
    if (_isLast) {
      _finish();
    } else {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.topRight,
              child: Padding(
                padding: const EdgeInsets.all(AppSizes.sm),
                child: AnimatedOpacity(
                  opacity: _isLast ? 0 : 1,
                  duration: const Duration(milliseconds: 200),
                  child: TextButton(
                    onPressed: _isLast ? null : _finish,
                    child: const Text(AppStrings.skip),
                  ),
                ),
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: _pages.length,
                onPageChanged: (i) => setState(() => _current = i),
                itemBuilder: (_, i) => _Slide(page: _pages[i]),
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(_pages.length, (i) {
                final active = i == _current;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: active ? 24 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: active ? AppColors.rose : AppColors.roseLight,
                    borderRadius: BorderRadius.circular(4),
                  ),
                );
              }),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSizes.pagePadding),
              child: PrimaryButton(
                label: _isLast ? AppStrings.getStarted : AppStrings.next,
                icon: Icons.arrow_forward_rounded,
                onPressed: _next,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Slide extends StatelessWidget {
  const _Slide({required this.page});

  final _OnboardingPage page;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final circle = math.min(MediaQuery.of(context).size.width * 0.62, 250.0);
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: AppSizes.xl, vertical: AppSizes.md),
      child: Column(
        children: [
          Container(
            width: circle,
            height: circle,
            decoration: BoxDecoration(color: page.background, shape: BoxShape.circle),
            child: Center(
              child: Container(
                width: circle * 0.65,
                height: circle * 0.65,
                decoration: BoxDecoration(
                  color: AppColors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: page.accent.withValues(alpha: 0.18),
                      blurRadius: 30,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Icon(page.icon, size: circle * 0.3, color: page.accent),
              ),
            ),
          ),
          const SizedBox(height: AppSizes.xxl),
          Text(page.title, textAlign: TextAlign.center, style: textTheme.headlineSmall),
          const SizedBox(height: AppSizes.md),
          Text(
            page.description,
            textAlign: TextAlign.center,
            style: textTheme.bodyLarge?.copyWith(color: AppColors.textMuted, height: 1.5),
          ),
        ],
      ),
    );
  }
}
