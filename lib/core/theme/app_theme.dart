import 'package:flutter/material.dart';

import 'app_colors.dart';

class AppTheme {
  AppTheme._();

  static TextStyle _poppins(double size, FontWeight weight, {Color color = AppColors.textPrimary, double? height, double? letterSpacing}) {
    return TextStyle(
      fontFamily: 'Poppins',
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
      letterSpacing: letterSpacing,
    );
  }

  static ThemeData get light {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      fontFamily: 'Inter',
      scaffoldBackgroundColor: AppColors.background,
      colorScheme: const ColorScheme.light(
        primary: AppColors.navy,
        onPrimary: Colors.white,
        primaryContainer: Color(0xFFDCE7F7),
        onPrimaryContainer: AppColors.navy,
        secondary: AppColors.gold,
        onSecondary: AppColors.navy,
        secondaryContainer: Color(0xFFFFF3C4),
        onSecondaryContainer: AppColors.navy,
        tertiary: AppColors.royal,
        onTertiary: Colors.white,
        surface: AppColors.card,
        onSurface: AppColors.textPrimary,
        surfaceContainerHighest: Color(0xFFEEF1F6),
        onSurfaceVariant: AppColors.textSecondary,
        outline: AppColors.border,
        outlineVariant: Color(0xFFEEF1F5),
        error: AppColors.danger,
        onError: Colors.white,
      ),
    );

    final textTheme = base.textTheme
        .apply(fontFamily: 'Inter', bodyColor: AppColors.textPrimary, displayColor: AppColors.textPrimary)
        .copyWith(
          displayLarge: _poppins(34, FontWeight.w700, height: 1.12),
          displayMedium: _poppins(30, FontWeight.w700, height: 1.15),
          displaySmall: _poppins(26, FontWeight.w700, height: 1.18),
          headlineLarge: _poppins(26, FontWeight.w700, height: 1.2),
          headlineMedium: _poppins(22, FontWeight.w700, height: 1.22),
          headlineSmall: _poppins(20, FontWeight.w700, height: 1.25),
          titleLarge: _poppins(18, FontWeight.w600, height: 1.3),
          titleMedium: _poppins(16, FontWeight.w600, height: 1.3),
          titleSmall: _poppins(14, FontWeight.w600, height: 1.3),
          bodyLarge: const TextStyle(fontSize: 16, height: 1.55, color: AppColors.textPrimary),
          bodyMedium: const TextStyle(fontSize: 14, height: 1.5, color: AppColors.textPrimary),
          bodySmall: const TextStyle(fontSize: 12.5, height: 1.45, color: AppColors.textSecondary),
          labelLarge: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, height: 1.2),
          labelMedium: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, height: 1.2),
          labelSmall: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, height: 1.2, letterSpacing: 0.2),
        );

    return base.copyWith(
      textTheme: textTheme,
      primaryTextTheme: textTheme.apply(bodyColor: Colors.white, displayColor: Colors.white),
      splashFactory: InkSparkle.splashFactory,
      visualDensity: VisualDensity.standard,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.card,
        foregroundColor: AppColors.navy,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: _poppins(18, FontWeight.w600, color: AppColors.navy),
        iconTheme: const IconThemeData(color: AppColors.navy, size: 24),
      ),
      cardTheme: CardThemeData(
        color: AppColors.card,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppColors.border),
        ),
      ),
      dividerTheme: const DividerThemeData(color: AppColors.border, thickness: 1, space: 1),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.inputFill,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        hintStyle: const TextStyle(color: Color(0xFF9AA3B2), fontSize: 14, fontWeight: FontWeight.w400),
        labelStyle: const TextStyle(color: AppColors.textSecondary, fontSize: 14),
        floatingLabelStyle: const TextStyle(color: AppColors.royal, fontWeight: FontWeight.w600, fontSize: 13),
        prefixIconColor: AppColors.textSecondary,
        suffixIconColor: AppColors.textSecondary,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.border)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.border)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.gold, width: 1.5)),
        errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.danger)),
        focusedErrorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.danger, width: 1.5)),
        errorStyle: const TextStyle(fontSize: 12, height: 1.3),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.navy,
          foregroundColor: Colors.white,
          disabledBackgroundColor: const Color(0xFFCBD3DF),
          disabledForegroundColor: Colors.white,
          minimumSize: const Size(48, 52),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: _poppins(14.5, FontWeight.w600),
          elevation: 0,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.navy,
          minimumSize: const Size(48, 52),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          side: const BorderSide(color: Color(0xFFD5DCE8)),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: _poppins(14, FontWeight.w600),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.royal,
          minimumSize: const Size(44, 44),
          textStyle: _poppins(13.5, FontWeight.w600),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(minimumSize: const Size(44, 44)),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.navy,
        contentTextStyle: const TextStyle(fontFamily: 'Inter', color: Colors.white, fontSize: 13.5, height: 1.35),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        insetPadding: const EdgeInsets.all(16),
        actionTextColor: AppColors.goldBright,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.card,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        titleTextStyle: _poppins(19, FontWeight.w600, color: AppColors.navy),
        contentTextStyle: const TextStyle(fontFamily: 'Inter', fontSize: 14, height: 1.5, color: AppColors.textSecondary),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.card,
        surfaceTintColor: Colors.transparent,
        modalBackgroundColor: AppColors.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
        showDragHandle: false,
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: AppColors.gold,
        inactiveTrackColor: const Color(0xFFE6EAF1),
        thumbColor: AppColors.navy,
        overlayColor: AppColors.gold.withValues(alpha: 0.18),
        trackHeight: 5,
        valueIndicatorColor: AppColors.navy,
        valueIndicatorTextStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
      ),
      tabBarTheme: const TabBarThemeData(
        labelColor: AppColors.navy,
        unselectedLabelColor: AppColors.textSecondary,
        indicatorColor: AppColors.gold,
        indicatorSize: TabBarIndicatorSize.label,
        dividerColor: AppColors.border,
        labelStyle: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600, fontSize: 13.5),
        unselectedLabelStyle: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w500, fontSize: 13.5),
      ),
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: AppColors.card,
        selectedColor: AppColors.navy,
        side: const BorderSide(color: AppColors.border),
        labelStyle: const TextStyle(fontFamily: 'Inter', fontSize: 12.5, fontWeight: FontWeight.w500, color: AppColors.textPrimary),
        secondaryLabelStyle: const TextStyle(fontFamily: 'Inter', fontSize: 12.5, fontWeight: FontWeight.w600, color: Colors.white),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) => states.contains(WidgetState.selected) ? AppColors.navy : Colors.white),
        trackColor: WidgetStateProperty.resolveWith((states) => states.contains(WidgetState.selected) ? AppColors.gold : const Color(0xFFD9DEE8)),
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(color: AppColors.gold, linearTrackColor: Color(0xFFE6EAF1)),
    );
  }
}
