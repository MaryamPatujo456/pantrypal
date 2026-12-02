import 'package:flutter/material.dart';

/// PantryPal colour palette: soft pastels with deeper shades for readable text.
class AppColors {
  AppColors._();

  // Brand: pink
  static const Color rose = Color(0xFFD98BA0);
  static const Color roseLight = Color(0xFFF8DDE4);
  static const Color roseDeep = Color(0xFFB8607A);

  // Brand: sage green
  static const Color sage = Color(0xFF9CAF88);
  static const Color sageLight = Color(0xFFE3EBDA);
  static const Color sageDeep = Color(0xFF6E8560);

  // Neutrals
  static const Color cream = Color(0xFFFFF8F3);
  static const Color beige = Color(0xFFF3E6D8);
  static const Color beigeDeep = Color(0xFFA9825A);
  static const Color white = Color(0xFFFFFFFF);

  // Text and borders
  static const Color textDark = Color(0xFF3D2E33);
  static const Color textMuted = Color(0xFF8A7A7F);
  static const Color border = Color(0xFFEEE3DC);

  // Status colours
  static const Color fresh = Color(0xFF7E9E6B);
  static const Color freshLight = Color(0xFFE6EFDD);
  static const Color expiringSoon = Color(0xFFD9922E);
  static const Color expiringSoonLight = Color(0xFFFBEBD3);
  static const Color expired = Color(0xFFD06464);
  static const Color expiredLight = Color(0xFFF8DEDE);
  static const Color error = Color(0xFFD9534F);

  static const LinearGradient brandGradient = LinearGradient(
    colors: [Color(0xFFF8DDE4), Color(0xFFF2C2CF)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  /// Soft background gradients used behind recipe illustrations.
  static const Map<String, List<Color>> recipeGradients = {
    'Breakfast': [Color(0xFFFFF1D6), Color(0xFFFBD9B4)],
    'Lunch': [Color(0xFFE3EBDA), Color(0xFFC9DABA)],
    'Dinner': [Color(0xFFF8DDE4), Color(0xFFF0BFCC)],
    'Snack': [Color(0xFFF3E6D8), Color(0xFFE6CFB5)],
    'Dessert': [Color(0xFFF6E1F0), Color(0xFFE8C4DF)],
    'Drink': [Color(0xFFDDEFF0), Color(0xFFBFDFE2)],
  };
}
