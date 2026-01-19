import 'package:flutter/material.dart';

class AppColors {
  // Primary Colors (Red Theme)
  static const Color primaryRed = Color(0xFFE53935);
  static const Color darkRed = Color(0xFFB71C1C);
  static const Color lightRed = Color(0xFFFF5252);
  static const Color lightestRed = Color(0xFFFFEBEE);

  // Neutral Colors (White Theme)
  static const Color pureWhite = Color(0xFFFFFFFF);
  static const Color backgroundWhite = Color(0xFFF8F9FA);
  static const Color surfaceWhite = Color(0xFFF1F3F5);
  static const Color cardWhite = Color(0xFFFFFFFF);

  // Text Colors
  static const Color textPrimary = Color(0xFF212121);
  static const Color textSecondary = Color(0xFF757575);
  static const Color textTertiary = Color(0xFF9E9E9E);
  static const Color textWhite = Color(0xFFFFFFFF);
  static const Color textOnRed = Color(0xFFFFFFFF);

  // Border & Divider
  static const Color borderColor = Color(0xFFE0E0E0);
  static const Color dividerColor = Color(0xFFEEEEEE);

  // Status Colors
  static const Color success = Color(0xFF4CAF50);
  static const Color warning = Color(0xFFFF9800);
  static const Color error = Color(0xFFF44336);
  static const Color info = Color(0xFF2196F3);

  // Disabled States
  static const Color disabledBackground = Color(
    0xFFF5F5F5,
  ); // Light gray background
  static const Color disabledText = Color(
    0xFF9E9E9E,
  ); // Gray text for disabled state
  static const Color disabledBorder = Color(
    0xFFE0E0E0,
  ); // Light border for disabled

  // Gradients
  static const List<Color> redGradient = [Color(0xFFE53935), Color(0xFFB71C1C)];
  static const List<Color> whiteGradient = [
    Color(0xFFFFFFFF),
    Color(0xFFF8F9FA),
  ];
  static const List<Color> redWhiteGradient = [
    Color(0xFFE53935),
    Color(0xFFFFFFFF),
  ];
}

class AppTextStyles {
  // Headings - Red or Dark Text
  static const TextStyle displayLarge = TextStyle(
    fontSize: 48,
    fontWeight: FontWeight.w900,
    color: AppColors.textPrimary,
    letterSpacing: 1.2,
  );

  static const TextStyle displayMedium = TextStyle(
    fontSize: 36,
    fontWeight: FontWeight.w800,
    color: AppColors.textPrimary,
    letterSpacing: 1.1,
  );

  static const TextStyle displaySmall = TextStyle(
    fontSize: 32,
    fontWeight: FontWeight.w800,
    color: AppColors.textPrimary,
    letterSpacing: 1.0,
  );

  static const TextStyle headlineLarge = TextStyle(
    fontSize: 28,
    fontWeight: FontWeight.w700,
    color: AppColors.textPrimary,
    letterSpacing: 0.8,
  );

  static const TextStyle headlineMedium = TextStyle(
    fontSize: 24,
    fontWeight: FontWeight.w700,
    color: AppColors.textPrimary,
    letterSpacing: 0.6,
  );

  static const TextStyle headlineSmall = TextStyle(
    fontSize: 20,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
    letterSpacing: 0.4,
  );

  // Body Text
  static const TextStyle bodyLarge = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.w400,
    color: AppColors.textSecondary,
    height: 1.6,
  );

  static const TextStyle bodyMedium = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w400,
    color: AppColors.textSecondary,
    height: 1.5,
  );

  static const TextStyle bodySmall = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w400,
    color: AppColors.textSecondary,
    height: 1.4,
  );

  // Buttons - White Text on Red
  static const TextStyle buttonLarge = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.w600,
    color: AppColors.textWhite,
    letterSpacing: 1.0,
  );

  static const TextStyle buttonMedium = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w600,
    color: AppColors.textWhite,
    letterSpacing: 0.8,
  );

  static const TextStyle buttonSmall = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w500,
    color: AppColors.textWhite,
    letterSpacing: 0.6,
  );

  // Special Text Styles
  static const TextStyle emergencyText = TextStyle(
    fontSize: 22,
    fontWeight: FontWeight.w800,
    color: AppColors.primaryRed,
    letterSpacing: 1.2,
  );

  static const TextStyle appBarTitle = TextStyle(
    fontSize: 20,
    fontWeight: FontWeight.w700,
    color: AppColors.textPrimary,
    letterSpacing: 0.5,
  );

  // White Text Variants (for dark backgrounds)
  static const TextStyle titleLargeWhite = TextStyle(
    fontSize: 32,
    fontWeight: FontWeight.w800,
    color: AppColors.textWhite,
    letterSpacing: 1.2,
  );

  static const TextStyle bodyLargeWhite = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.w400,
    color: AppColors.textWhite,
    height: 1.6,
  );
}

class AppDimensions {
  // Spacing
  static const double spaceXXS = 4.0;
  static const double spaceXS = 8.0;
  static const double spaceSM = 12.0;
  static const double spaceMD = 16.0;
  static const double spaceLG = 24.0;
  static const double spaceXL = 32.0;
  static const double spaceXXL = 48.0;

  // Border Radius
  static const double radiusXS = 4.0;
  static const double radiusSM = 8.0;
  static const double radiusMD = 12.0;
  static const double radiusLG = 16.0;
  static const double radiusXL = 20.0;
  static const double radiusCircle = 100.0;

  // Button Sizes
  static const double buttonHeight = 56.0;
  static const double buttonHeightSmall = 44.0;
  static const double buttonHeightLarge = 60.0;
  static const double buttonBorderRadius = 15.0;

  // Card Sizes
  static const double cardBorderRadius = 16.0;
  static const double cardElevation = 4.0;
  static const double cardPadding = 20.0;

  // Input Fields
  static const double inputBorderRadius = 12.0;
  static const double inputHeight = 56.0;
  static const double inputPadding = 16.0;

  // App Bar
  static const double appBarHeight = 64.0;
  static const double appBarElevation = 0.0;

  // Icons
  static const double iconSizeSM = 20.0;
  static const double iconSizeMD = 24.0;
  static const double iconSizeLG = 32.0;
  static const double iconSizeXL = 48.0;
  static const TextStyle buttonText = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.w600,
    color: AppColors.textWhite,
    letterSpacing: 1.0,
  );
}
