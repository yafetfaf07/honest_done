import 'package:flutter/material.dart';
import 'package:personal_prod/theme/colors.dart';
import 'package:personal_prod/theme/spacing.dart';

abstract final class AppRadii {
  const AppRadii._();

  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
  static const double full = 999;

  static const BorderRadius xsAll = BorderRadius.all(Radius.circular(xs));
  static const BorderRadius smAll = BorderRadius.all(Radius.circular(sm));
  static const BorderRadius mdAll = BorderRadius.all(Radius.circular(md));
  static const BorderRadius lgAll = BorderRadius.all(Radius.circular(lg));
  static const BorderRadius xlAll = BorderRadius.all(Radius.circular(xl));
  static const BorderRadius xxlAll = BorderRadius.all(Radius.circular(xxl));
  static const BorderRadius fullAll = BorderRadius.all(Radius.circular(full));
}

abstract final class AppShadows {
  const AppShadows._();

  static List<BoxShadow> cardBorder(BuildContext context) {
    final colors = context.colors;
    return [
      BoxShadow(
        color: colors.borderDefault.withAlpha(20),
        spreadRadius: 0,
        blurRadius: 8,
        offset: const Offset(0, 2),
      ),
    ];
  }

  static List<BoxShadow> elevated(BuildContext context) {
    final colors = context.colors;
    return [
      BoxShadow(
        color: colors.borderDefault.withAlpha(30),
        spreadRadius: 0,
        blurRadius: 12,
        offset: const Offset(0, 4),
      ),
    ];
  }

  static List<BoxShadow> overlay(BuildContext context) {
    return [
      BoxShadow(
        color: AppPalette.dark50.withAlpha(200),
        spreadRadius: 0,
        blurRadius: 20,
      ),
    ];
  }
}

abstract final class AppCard {
  const AppCard._();

  static BoxDecoration surfaceCard(BuildContext context) {
    return BoxDecoration(
      color: context.colors.bgSurface,
      borderRadius: AppRadii.mdAll,
      border: Border.all(color: context.colors.borderSubtle, width: 1),
      boxShadow: AppShadows.cardBorder(context),
    );
  }

  static BoxDecoration accentCard(BuildContext context) {
    return BoxDecoration(
      color: context.colors.accentSubtle,
      borderRadius: AppRadii.mdAll,
      border: Border.all(color: context.colors.accentSolid, width: 1),
      boxShadow: AppShadows.cardBorder(context),
    );
  }

  static BoxDecoration dangerCard(BuildContext context) {
    return BoxDecoration(
      color: context.colors.dangerSubtle,
      borderRadius: AppRadii.mdAll,
      border: Border.all(color: context.colors.dangerSolid, width: 1),
      boxShadow: AppShadows.cardBorder(context),
    );
  }
}