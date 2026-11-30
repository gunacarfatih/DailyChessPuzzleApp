import 'package:flutter/material.dart';

class AppTheme {
  AppTheme._();

  // Ana renk paleti
  static const Color backgroundColor = Color(0xFF101A17);
  static const Color surfaceColor = Color(0xFF1B2923);
  static const Color primaryColor = Color(0xFFB7D7A8);
  static const Color secondaryColor = Color(0xFFD6B46A);

  // Profil renk paleti
  static const Color profileBackgroundColor = Color(0xFF101010);
  static const Color profileSurfaceColor = Color(0xFF171717);
  static const Color profileTileColor = Color(0xFF242424);
  static const Color profileBorderColor = Color(0xFF353535);
  static const Color profileGoldColor = Color(0xFFD4AF37);

  // Durum renkleri
  static const Color successColor = Color(0xFF58B981);
  static const Color errorColor = Color(0xFFF97373);
  static const Color warningColor = Color(0xFFF5A65B);
  static const Color infoColor = Color(0xFF60A5FA);
  static const Color bonusColor = Color(0xFFA78BFA);

  // Metin renkleri
  static const Color textPrimaryColor = Colors.white;
  static const Color textSecondaryColor = Color(0xFFBDBDBD);
  static const Color textMutedColor = Color(0xFF9E9E9E);

  // Kenarlık ve ayırıcı renkleri
  static const Color borderColor = Color(0xFF35463D);
  static const Color dividerColor = Color(0xFF304037);

  // Standart köşe yarıçapları
  static const double smallRadius = 8;
  static const double mediumRadius = 12;
  static const double largeRadius = 16;
  static const double extraLargeRadius = 24;

  // Standart boşluklar
  static const double spacingXs = 4;
  static const double spacingSm = 8;
  static const double spacingMd = 12;
  static const double spacingLg = 16;
  static const double spacingXl = 24;
  static const double spacingXxl = 32;

  // Minimum etkileşim alanı
  static const double minimumTouchSize = 48;

  // Animasyon süreleri
  static const Duration fastAnimation = Duration(milliseconds: 150);

  static const Duration normalAnimation = Duration(milliseconds: 300);

  static const Duration progressAnimation = Duration(milliseconds: 450);

  static const ColorScheme darkColorScheme = ColorScheme.dark(
    primary: primaryColor,
    onPrimary: backgroundColor,
    secondary: secondaryColor,
    onSecondary: backgroundColor,
    surface: surfaceColor,
    onSurface: textPrimaryColor,
    onSurfaceVariant: textSecondaryColor,
    error: errorColor,
    onError: backgroundColor,
    outline: borderColor,
    outlineVariant: dividerColor,
    surfaceTint: Colors.transparent,
  );

  static ThemeData get darkTheme => _darkTheme;

  static final ThemeData _darkTheme = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,

    colorScheme: darkColorScheme,
    scaffoldBackgroundColor: backgroundColor,
    canvasColor: backgroundColor,
    dividerColor: dividerColor,

    visualDensity: VisualDensity.standard,
    materialTapTargetSize: MaterialTapTargetSize.padded,

    // AppBar
    appBarTheme: const AppBarTheme(
      backgroundColor: backgroundColor,
      foregroundColor: textPrimaryColor,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
    ),

    // Kartlar
    cardTheme: CardThemeData(
      color: surfaceColor,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(largeRadius),
      ),
    ),

    // Ana butonlar
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: primaryColor,
        foregroundColor: backgroundColor,
        disabledBackgroundColor: borderColor,
        disabledForegroundColor: textMutedColor,
        elevation: 0,
        minimumSize: const Size(0, minimumTouchSize),
        padding: const EdgeInsets.symmetric(
          horizontal: spacingXl,
          vertical: 14,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(mediumRadius),
        ),
      ),
    ),

    // Dolu butonlar
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: primaryColor,
        foregroundColor: backgroundColor,
        disabledBackgroundColor: borderColor,
        disabledForegroundColor: textMutedColor,
        minimumSize: const Size(0, minimumTouchSize),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(mediumRadius),
        ),
      ),
    ),

    // Kenarlıklı butonlar
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: primaryColor,
        disabledForegroundColor: textMutedColor,
        minimumSize: const Size(0, minimumTouchSize),
        side: const BorderSide(color: borderColor),
        padding: const EdgeInsets.symmetric(
          horizontal: spacingLg,
          vertical: spacingMd,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(mediumRadius),
        ),
      ),
    ),

    // Metin butonları
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: primaryColor,
        disabledForegroundColor: textMutedColor,
        minimumSize: const Size(0, minimumTouchSize),
      ),
    ),

    // Form alanları
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: surfaceColor,
      labelStyle: const TextStyle(color: textSecondaryColor),
      hintStyle: const TextStyle(color: textMutedColor),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: spacingLg,
        vertical: spacingLg,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(mediumRadius),
        borderSide: const BorderSide(color: borderColor),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(mediumRadius),
        borderSide: const BorderSide(color: borderColor),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(mediumRadius),
        borderSide: const BorderSide(color: primaryColor, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(mediumRadius),
        borderSide: const BorderSide(color: errorColor),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(mediumRadius),
        borderSide: const BorderSide(color: errorColor, width: 1.5),
      ),
    ),

    // Yükleme göstergeleri
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: primaryColor,
      linearTrackColor: borderColor,
      circularTrackColor: borderColor,
    ),

    // Ayırıcılar
    dividerTheme: const DividerThemeData(
      color: dividerColor,
      thickness: 1,
      space: 1,
    ),

    // Bildirimler
    snackBarTheme: SnackBarThemeData(
      backgroundColor: surfaceColor,
      contentTextStyle: const TextStyle(color: textPrimaryColor),
      actionTextColor: primaryColor,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(mediumRadius),
      ),
    ),

    // Diyaloglar
    dialogTheme: DialogThemeData(
      backgroundColor: surfaceColor,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(extraLargeRadius),
      ),
    ),

    // Alt menüler
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: surfaceColor,
      surfaceTintColor: Colors.transparent,
      modalBackgroundColor: surfaceColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(extraLargeRadius),
        ),
      ),
    ),

    // Seçim etiketleri
    chipTheme: ChipThemeData(
      backgroundColor: surfaceColor,
      selectedColor: primaryColor,
      disabledColor: borderColor,
      checkmarkColor: backgroundColor,
      labelStyle: const TextStyle(color: textPrimaryColor),
      secondaryLabelStyle: const TextStyle(color: backgroundColor),
      side: const BorderSide(color: borderColor),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(smallRadius),
      ),
    ),

    // Metin seçimi
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: primaryColor,
      selectionColor: primaryColor.withValues(alpha: 0.25),
      selectionHandleColor: primaryColor,
    ),
  );
}
