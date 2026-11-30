import 'package:flutter/material.dart';

/// Tier 1 primitives. Named by hue and step. Never applied in a widget.
/// Dark-first, purple-dominant palette for Forge deep-work experience.
abstract final class AppPalette {
  const AppPalette._();

  // Purple accent system (primary brand color)
  static const Color purple50 = Color(0xFFEDE1FF);
  static const Color purple100 = Color(0xFFD9BFFF);
  static const Color purple200 = Color(0xFFBF93FF);
  static const Color purple300 = Color(0xFFA66FFF);
  static const Color purple400 = Color(0xFF9354FF);
  static const Color purple500 = Color(0xFF8B43FF);
  static const Color purple600 = Color(0xFF7D2FFF);
  static const Color purple700 = Color(0xFF6B1BE8);
  static const Color purple800 = Color(0xFF5910BF);
  static const Color purple900 = Color(0xFF400880);
  static const Color purple950 = Color(0xFF2A0559);

  // Dark background + surface system (dark-first)
  static const Color dark50 = Color(0xFF0F0F1E);
  static const Color dark100 = Color(0xFF1A1A2E);
  static const Color dark200 = Color(0xFF252540);
  static const Color dark300 = Color(0xFF2F2F4A);
  static const Color dark400 = Color(0xFF3A3A54);
  static const Color dark500 = Color(0xFF47475F);
  static const Color dark600 = Color(0xFF56566B);
  static const Color dark700 = Color(0xFF6B6B7F);
  static const Color dark800 = Color(0xFF7F7F8F);
  static const Color dark900 = Color(0xFF9FA0B0);
  static const Color dark950 = Color(0xFFA8A9B8);

  // Accent colors for variety (from design screenshots)
  static const Color orange50 = Color(0xFFFFEDE0);
  static const Color orange100 = Color(0xFFFFD4B5);
  static const Color orange300 = Color(0xFFFF9D5C);
  static const Color orange400 = Color(0xFFFF8A3D);
  static const Color orange500 = Color(0xFFFB7C2E);
  static const Color orange600 = Color(0xFFEC6A1A);
  static const Color orange700 = Color(0xFFD45C0E);
  static const Color orange800 = Color(0xFFB84D07);
  static const Color orange900 = Color(0xFF943F04);

  // Complementary hues
  static const Color green50 = Color(0xFFDFFAE5);
  static const Color green100 = Color(0xFFAEECBE);
  static const Color green300 = Color(0xFF62D286);
  static const Color green400 = Color(0xFF40BF6F);
  static const Color green500 = Color(0xFF2BA95D);
  static const Color green600 = Color(0xFF168B49);
  static const Color green700 = Color(0xFF10703A);
  static const Color green800 = Color(0xFF005729);
  static const Color green900 = Color(0xFF003E1C);

  static const Color blue50 = Color(0xFFE0F2FE);
  static const Color blue100 = Color(0xFFB3E5FC);
  static const Color blue300 = Color(0xFF4FC3F7);
  static const Color blue400 = Color(0xFF29B6F6);
  static const Color blue500 = Color(0xFF03A9F4);
  static const Color blue600 = Color(0xFF039BE5);
  static const Color blue700 = Color(0xFF0288D1);
  static const Color blue800 = Color(0xFF0277BD);
  static const Color blue900 = Color(0xFF01579B);

  static const Color cyan50 = Color(0xFFE0FFFF);
  static const Color cyan100 = Color(0xFFB2EBFF);
  static const Color cyan300 = Color(0xFF4DD0FF);
  static const Color cyan400 = Color(0xFF26C6FF);
  static const Color cyan500 = Color(0xFF00BCD4);
  static const Color cyan600 = Color(0xFF00ACC1);
  static const Color cyan700 = Color(0xFF0097A7);
  static const Color cyan800 = Color(0xFF00838F);
  static const Color cyan900 = Color(0xFF006064);

  static const Color red50 = Color(0xFFFDEBE9);
  static const Color red100 = Color(0xFFFFC9C1);
  static const Color red300 = Color(0xFFFF8B7D);
  static const Color red400 = Color(0xFFFB6254);
  static const Color red500 = Color(0xFFE4473D);
  static const Color red600 = Color(0xFFC33029);
  static const Color red700 = Color(0xFFA12721);
  static const Color red800 = Color(0xFF831B16);
  static const Color red900 = Color(0xFF620A09);
}

/// Tier 2 semantics. Named by the job they do. This is the only tier widgets
/// reference, so a theme change repoints these and leaves every widget alone.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.bgPage,
    required this.bgSurface,
    required this.bgSunken,
    required this.bgRaised,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.textOnAccent,
    required this.borderSubtle,
    required this.borderDefault,
    required this.borderStrong,
    required this.borderSeparator,
    required this.borderFocus,
    required this.accentSubtle,
    required this.accentSolid,
    required this.accentHover,
    required this.accentText,
    required this.categorySubtle,
    required this.categorySolid,
    required this.categoryText,
    required this.successSubtle,
    required this.successSolid,
    required this.successText,
    required this.dangerSubtle,
    required this.dangerSolid,
    required this.dangerText,
  });

  final Color bgPage;
  final Color bgSurface;
  final Color bgSunken;
  final Color bgRaised;

  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color textOnAccent;

  final Color borderSubtle;
  final Color borderDefault;
  final Color borderStrong;
  final Color borderSeparator;
  final Color borderFocus;

  final Color accentSubtle;
  final Color accentSolid;
  final Color accentHover;
  final Color accentText;

  final Color categorySubtle;
  final Color categorySolid;
  final Color categoryText;

  final Color successSubtle;
  final Color successSolid;
  final Color successText;

  final Color dangerSubtle;
  final Color dangerSolid;
  final Color dangerText;

  static const AppColors light = AppColors(
    // Light white/green palette (matches the FocusForge dashboard).
    bgPage: Color(0xFFF4F6FA),
    bgSurface: Colors.white,
    bgSunken: Color(0xFFE9EDF3),
    bgRaised: Colors.white,
    textPrimary: Color(0xFF0F172A),
    textSecondary: Color(0xFF64748B),
    textMuted: Color(0xFF94A3B8),
    textOnAccent: Colors.white,
    borderSubtle: Color(0xFFEDF0F5),
    borderDefault: Color(0xFFE6EAF0),
    borderStrong: Color(0xFFD5DAE2),
    borderSeparator: Color(0xFFE6EAF0),
    borderFocus: AppPalette.green400,
    accentSubtle: AppPalette.green50,
    accentSolid: Color(0xFF16A34A),
    accentHover: AppPalette.green500,
    accentText: AppPalette.green700,
    categorySubtle: AppPalette.orange50,
    categorySolid: AppPalette.orange500,
    categoryText: AppPalette.orange700,
    successSubtle: AppPalette.green50,
    successSolid: AppPalette.green500,
    successText: AppPalette.green700,
    dangerSubtle: AppPalette.red50,
    dangerSolid: AppPalette.red500,
    dangerText: AppPalette.red700,
  );

  static const AppColors dark = AppColors(
    // Dark surfaces remain available, but all brand accents are green.
    bgPage: AppPalette.dark100,
    bgSurface: AppPalette.dark200,
    bgSunken: AppPalette.dark50,
    bgRaised: AppPalette.dark300,
    textPrimary: AppPalette.dark950,
    textSecondary: AppPalette.dark900,
    textMuted: AppPalette.dark800,
    textOnAccent: AppPalette.dark50,
    borderSubtle: AppPalette.dark400,
    borderDefault: AppPalette.dark500,
    borderStrong: AppPalette.dark600,
    borderSeparator: AppPalette.dark300,
    borderFocus: AppPalette.green400,
    accentSubtle: AppPalette.green900,
    accentSolid: AppPalette.green500,
    accentHover: AppPalette.green400,
    accentText: AppPalette.green300,
    categorySubtle: AppPalette.orange900,
    categorySolid: AppPalette.orange500,
    categoryText: AppPalette.orange300,
    successSubtle: AppPalette.green900,
    successSolid: AppPalette.green500,
    successText: AppPalette.green300,
    dangerSubtle: AppPalette.red900,
    dangerSolid: AppPalette.red500,
    dangerText: AppPalette.red300,
  );

  @override
  AppColors copyWith({
    Color? bgPage,
    Color? bgSurface,
    Color? bgSunken,
    Color? bgRaised,
    Color? textPrimary,
    Color? textSecondary,
    Color? textMuted,
    Color? textOnAccent,
    Color? borderSubtle,
    Color? borderDefault,
    Color? borderStrong,
    Color? borderSeparator,
    Color? borderFocus,
    Color? accentSubtle,
    Color? accentSolid,
    Color? accentHover,
    Color? accentText,
    Color? categorySubtle,
    Color? categorySolid,
    Color? categoryText,
    Color? successSubtle,
    Color? successSolid,
    Color? successText,
    Color? dangerSubtle,
    Color? dangerSolid,
    Color? dangerText,
  }) {
    return AppColors(
      bgPage: bgPage ?? this.bgPage,
      bgSurface: bgSurface ?? this.bgSurface,
      bgSunken: bgSunken ?? this.bgSunken,
      bgRaised: bgRaised ?? this.bgRaised,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textMuted: textMuted ?? this.textMuted,
      textOnAccent: textOnAccent ?? this.textOnAccent,
      borderSubtle: borderSubtle ?? this.borderSubtle,
      borderDefault: borderDefault ?? this.borderDefault,
      borderStrong: borderStrong ?? this.borderStrong,
      borderSeparator: borderSeparator ?? this.borderSeparator,
      borderFocus: borderFocus ?? this.borderFocus,
      accentSubtle: accentSubtle ?? this.accentSubtle,
      accentSolid: accentSolid ?? this.accentSolid,
      accentHover: accentHover ?? this.accentHover,
      accentText: accentText ?? this.accentText,
      categorySubtle: categorySubtle ?? this.categorySubtle,
      categorySolid: categorySolid ?? this.categorySolid,
      categoryText: categoryText ?? this.categoryText,
      successSubtle: successSubtle ?? this.successSubtle,
      successSolid: successSolid ?? this.successSolid,
      successText: successText ?? this.successText,
      dangerSubtle: dangerSubtle ?? this.dangerSubtle,
      dangerSolid: dangerSolid ?? this.dangerSolid,
      dangerText: dangerText ?? this.dangerText,
    );
  }

  @override
  AppColors lerp(covariant AppColors? other, double t) {
    if (other == null) return this;
    return AppColors(
      bgPage: Color.lerp(bgPage, other.bgPage, t)!,
      bgSurface: Color.lerp(bgSurface, other.bgSurface, t)!,
      bgSunken: Color.lerp(bgSunken, other.bgSunken, t)!,
      bgRaised: Color.lerp(bgRaised, other.bgRaised, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      textOnAccent: Color.lerp(textOnAccent, other.textOnAccent, t)!,
      borderSubtle: Color.lerp(borderSubtle, other.borderSubtle, t)!,
      borderDefault: Color.lerp(borderDefault, other.borderDefault, t)!,
      borderStrong: Color.lerp(borderStrong, other.borderStrong, t)!,
      borderSeparator: Color.lerp(borderSeparator, other.borderSeparator, t)!,
      borderFocus: Color.lerp(borderFocus, other.borderFocus, t)!,
      accentSubtle: Color.lerp(accentSubtle, other.accentSubtle, t)!,
      accentSolid: Color.lerp(accentSolid, other.accentSolid, t)!,
      accentHover: Color.lerp(accentHover, other.accentHover, t)!,
      accentText: Color.lerp(accentText, other.accentText, t)!,
      categorySubtle: Color.lerp(categorySubtle, other.categorySubtle, t)!,
      categorySolid: Color.lerp(categorySolid, other.categorySolid, t)!,
      categoryText: Color.lerp(categoryText, other.categoryText, t)!,
      successSubtle: Color.lerp(successSubtle, other.successSubtle, t)!,
      successSolid: Color.lerp(successSolid, other.successSolid, t)!,
      successText: Color.lerp(successText, other.successText, t)!,
      dangerSubtle: Color.lerp(dangerSubtle, other.dangerSubtle, t)!,
      dangerSolid: Color.lerp(dangerSolid, other.dangerSolid, t)!,
      dangerText: Color.lerp(dangerText, other.dangerText, t)!,
    );
  }
}

extension AppColorsContext on BuildContext {
  AppColors get colors => Theme.of(this).extension<AppColors>()!;
}

/// The categorical hues a peer group can be told apart by. Uses purple and orange
/// as primary categorical distinctions in the Forge design system.
enum GoalCategory { accent, category }

extension GoalCategoryColors on GoalCategory {
  Color solid(AppColors colors) => switch (this) {
    GoalCategory.accent => colors.accentSolid,
    GoalCategory.category => colors.categorySolid,
  };

  Color subtle(AppColors colors) => switch (this) {
    GoalCategory.accent => colors.accentSubtle,
    GoalCategory.category => colors.categorySubtle,
  };

  Color text(AppColors colors) => switch (this) {
    GoalCategory.accent => colors.accentText,
    GoalCategory.category => colors.categoryText,
  };
}
