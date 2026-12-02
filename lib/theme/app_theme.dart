import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../constants/app_colors.dart';
import '../constants/app_sizes.dart';

/// The single source of truth for how PantryPal looks.
class AppTheme {
  AppTheme._();

  static ThemeData get light {
    final base = ThemeData(useMaterial3: true, brightness: Brightness.light);

    // Poppins for normal text. Each style is converted individually so the
    // correct font weight is downloaded for headings, body and labels.
    TextStyle? poppins(TextStyle? style) =>
        style == null ? null : GoogleFonts.poppins(textStyle: style);
    final t = base.textTheme;
    final textTheme = TextTheme(
      displayLarge: poppins(t.displayLarge),
      displayMedium: poppins(t.displayMedium),
      displaySmall: poppins(t.displaySmall),
      headlineLarge: poppins(t.headlineLarge),
      headlineMedium: poppins(t.headlineMedium),
      headlineSmall: poppins(t.headlineSmall),
      titleLarge: poppins(t.titleLarge),
      titleMedium: poppins(t.titleMedium),
      titleSmall: poppins(t.titleSmall),
      bodyLarge: poppins(t.bodyLarge),
      bodyMedium: poppins(t.bodyMedium),
      bodySmall: poppins(t.bodySmall),
      labelLarge: poppins(t.labelLarge),
      labelMedium: poppins(t.labelMedium),
      labelSmall: poppins(t.labelSmall),
    ).apply(
      bodyColor: AppColors.textDark,
      displayColor: AppColors.textDark,
    );

    final headingFont = GoogleFonts.playfairDisplay(
      color: AppColors.textDark,
      fontWeight: FontWeight.w700,
    );

    return base.copyWith(
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.rose,
        primary: AppColors.rose,
        onPrimary: AppColors.white,
        secondary: AppColors.sage,
        onSecondary: AppColors.white,
        surface: AppColors.white,
        onSurface: AppColors.textDark,
        error: AppColors.error,
      ),
      scaffoldBackgroundColor: AppColors.cream,
      textTheme: textTheme.copyWith(
        displaySmall: headingFont.copyWith(fontSize: 32),
        headlineMedium: headingFont.copyWith(fontSize: 28),
        headlineSmall: headingFont.copyWith(fontSize: 24),
        titleLarge: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600, fontSize: 20),
        titleMedium: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
      ),
      appBarTheme: AppBarThemeData(
        backgroundColor: AppColors.cream,
        foregroundColor: AppColors.textDark,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        systemOverlayStyle: SystemUiOverlayStyle.dark,
        titleTextStyle: GoogleFonts.poppins(
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: AppColors.textDark,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.rose,
          foregroundColor: AppColors.white,
          disabledBackgroundColor: AppColors.rose.withValues(alpha: 0.5),
          disabledForegroundColor: AppColors.white,
          elevation: 0,
          minimumSize: const Size(64, AppSizes.buttonHeight),
          padding: const EdgeInsets.symmetric(horizontal: 24),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSizes.radiusMd)),
          textStyle: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.roseDeep,
          minimumSize: const Size(64, AppSizes.buttonHeight),
          padding: const EdgeInsets.symmetric(horizontal: 24),
          side: const BorderSide(color: AppColors.rose, width: 1.5),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSizes.radiusMd)),
          textStyle: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.roseDeep,
          textStyle: GoogleFonts.poppins(fontWeight: FontWeight.w600),
        ),
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: AppColors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        hintStyle: GoogleFonts.poppins(color: AppColors.textMuted, fontSize: 14),
        labelStyle: GoogleFonts.poppins(color: AppColors.textMuted),
        prefixIconColor: AppColors.textMuted,
        suffixIconColor: AppColors.textMuted,
        border: _inputBorder(AppColors.border),
        enabledBorder: _inputBorder(AppColors.border),
        focusedBorder: _inputBorder(AppColors.rose, width: 1.5),
        errorBorder: _inputBorder(AppColors.error),
        focusedErrorBorder: _inputBorder(AppColors.error, width: 1.5),
      ),
      cardTheme: CardThemeData(
        color: AppColors.white,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSizes.radiusLg)),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.white,
        selectedColor: AppColors.roseLight,
        side: const BorderSide(color: AppColors.border),
        labelStyle: GoogleFonts.poppins(fontSize: 13, color: AppColors.textDark),
        secondaryLabelStyle: GoogleFonts.poppins(fontSize: 13, color: AppColors.roseDeep),
        checkmarkColor: AppColors.roseDeep,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: AppColors.rose,
        foregroundColor: AppColors.white,
        elevation: 2,
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: AppColors.roseDeep,
        unselectedLabelColor: AppColors.textMuted,
        indicatorColor: AppColors.rose,
        dividerColor: AppColors.border,
        labelStyle: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 14),
        unselectedLabelStyle: GoogleFonts.poppins(fontWeight: FontWeight.w500, fontSize: 14),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.white,
        indicatorColor: AppColors.roseLight,
        elevation: 0,
        height: 72,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return GoogleFonts.poppins(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            color: selected ? AppColors.roseDeep : AppColors.textMuted,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? AppColors.roseDeep : AppColors.textMuted,
            size: 24,
          );
        }),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.cream,
        showDragHandle: true,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(AppSizes.radiusLg)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.textDark,
        contentTextStyle: GoogleFonts.poppins(color: AppColors.white),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSizes.radiusSm)),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSizes.radiusLg)),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(color: AppColors.rose),
      dividerTheme: const DividerThemeData(color: AppColors.border, thickness: 1),
    );
  }

  static OutlineInputBorder _inputBorder(Color color, {double width = 1}) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppSizes.radiusMd),
      borderSide: BorderSide(color: color, width: width),
    );
  }
}