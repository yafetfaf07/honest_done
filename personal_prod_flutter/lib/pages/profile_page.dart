import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import 'package:personal_prod/api/api_exception.dart';
import 'package:personal_prod/api/api_service.dart';
import 'package:personal_prod/components/coach_mascot.dart';
import 'package:personal_prod/components/honest_done_logo.dart';
import 'package:personal_prod/l10n/app_strings.dart';
import 'package:personal_prod/state/auth_provider.dart';
import 'package:personal_prod/state/locale_provider.dart';
import 'package:personal_prod/state/theme_provider.dart';
import 'package:personal_prod/theme/colors.dart';

TextStyle _t(double size, FontWeight w, Color c, {double? h, double? ls}) =>
    GoogleFonts.outfit(
      fontSize: size,
      fontWeight: w,
      color: c,
      height: h,
      letterSpacing: ls,
    );

/// Signed-in account profile, appearance (Light / Dark / System) switcher,
/// OpenRouter BYOK key settings, and sign-out.
class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  Future<void> _logout(BuildContext context) async {
    final s = context.sRead;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(s.signOutTitle),
        content: Text(s.signOutBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(s.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(s.signOut),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    await context.read<AuthProvider>().logout();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final s = context.s;
    final auth = context.watch<AuthProvider>();
    final user = auth.user;
    final displayName = (user?.displayName.isNotEmpty ?? false)
        ? user!.displayName
        : 'Honest Done';

    return ColoredBox(
      key: const ValueKey('profile-page'),
      color: colors.bgPage,
      child: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Row(
                children: [
                  HonestDoneBrand(),
                ],
              ),
              const SizedBox(height: 20),
              _ProfileHeroCard(
                initials: _initials(displayName),
                displayName: displayName,
              ),
              if (auth.error != null) ...[
                const SizedBox(height: 14),
                Text(
                  auth.error!,
                  textAlign: TextAlign.center,
                  style: _t(13, FontWeight.w600, colors.dangerText),
                ),
              ],
              const SizedBox(height: 16),
              const _CoachSettingsCard(),
              const SizedBox(height: 16),
              const _AppearanceCard(),
              const SizedBox(height: 16),
              const _LanguageCard(),
              const SizedBox(height: 16),
              const _OpenRouterKeyCard(),
              const SizedBox(height: 18),
              PressScale(
                onTap: auth.busy ? null : () => _logout(context),
                pressedScale: 0.98,
                child: Container(
                  height: 50,
                  decoration: BoxDecoration(
                    color: colors.bgSurface,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: colors.borderDefault),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (auth.busy)
                        SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: colors.dangerText,
                          ),
                        )
                      else
                        Icon(
                          Icons.logout_rounded,
                          size: 18,
                          color: colors.dangerText,
                        ),
                      const SizedBox(width: 8),
                      Text(
                        s.signOut,
                        style: _t(14, FontWeight.w700, colors.dangerText),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static String _initials(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return '?';
    final parts = trimmed
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.length == 1) {
      return parts.first.substring(0, 1).toUpperCase();
    }
    return (parts.first.substring(0, 1) + parts.last.substring(0, 1))
        .toUpperCase();
  }
}

class _ProfileHeroCard extends StatelessWidget {
  const _ProfileHeroCard({
    required this.initials,
    required this.displayName,
  });

  final String initials;
  final String displayName;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF18181B) : HonestDonePalette.black,
        borderRadius: BorderRadius.circular(14),
        border: isDark ? Border.all(color: const Color(0xFF2E2E33)) : null,
        boxShadow: const [
          BoxShadow(
            color: Color(0x24111111),
            blurRadius: 14,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 54,
            height: 54,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: HonestDonePalette.amber,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              initials,
              style: _t(20, FontWeight.w800, HonestDonePalette.black),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _t(21, FontWeight.w800, Colors.white, h: 1.15),
                ),
                const SizedBox(height: 4),
                Text(
                  context.s.honestDoneMember,
                  style: _t(12, FontWeight.w500, HonestDonePalette.faint),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AppearanceCard extends StatelessWidget {
  const _AppearanceCard();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final s = context.s;
    final themeProvider = context.watch<ThemeProvider>();
    final current = themeProvider.mode;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.bgSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.borderDefault),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            s.appearanceLabel,
            style: _t(10, FontWeight.w700, colors.textMuted, ls: 1.0),
          ),
          const SizedBox(height: 4),
          Text(
            s.appearanceSub,
            style: _t(13, FontWeight.w400, colors.textSecondary),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: colors.bgSunken,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                _ThemeOption(
                  label: s.themeLight,
                  icon: Icons.light_mode_rounded,
                  selected: current == ThemeMode.light,
                  onTap: () => themeProvider.setThemeMode(ThemeMode.light),
                ),
                _ThemeOption(
                  label: s.themeDark,
                  icon: Icons.dark_mode_rounded,
                  selected: current == ThemeMode.dark,
                  onTap: () => themeProvider.setThemeMode(ThemeMode.dark),
                ),
                _ThemeOption(
                  label: s.themeSystem,
                  icon: Icons.brightness_auto_rounded,
                  selected: current == ThemeMode.system,
                  onTap: () => themeProvider.setThemeMode(ThemeMode.system),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LanguageCard extends StatelessWidget {
  const _LanguageCard();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final s = context.s;
    final localeProvider = context.watch<LocaleProvider>();
    final current = localeProvider.language;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.bgSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.borderDefault),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            s.languageLabel,
            style: _t(10, FontWeight.w700, colors.textMuted, ls: 1.0),
          ),
          const SizedBox(height: 4),
          Text(
            s.languageSub,
            style: _t(13, FontWeight.w400, colors.textSecondary, h: 1.4),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: colors.bgSunken,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                _ThemeOption(
                  label: 'English',
                  icon: Icons.language_rounded,
                  selected: current == AppLanguage.en,
                  onTap: () => localeProvider.setLanguage(AppLanguage.en),
                ),
                _ThemeOption(
                  label: 'አማርኛ',
                  icon: Icons.translate_rounded,
                  selected: current == AppLanguage.am,
                  onTap: () => localeProvider.setLanguage(AppLanguage.am),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ThemeOption extends StatelessWidget {
  const _ThemeOption({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Expanded(
      child: PressScale(
        onTap: onTap,
        pressedScale: 0.94,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected ? HonestDonePalette.amber : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 16,
                color: selected
                    ? HonestDonePalette.black
                    : colors.textSecondary,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: _t(
                  12,
                  selected ? FontWeight.w800 : FontWeight.w600,
                  selected ? HonestDonePalette.black : colors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OpenRouterKeyCard extends StatefulWidget {
  const _OpenRouterKeyCard();

  @override
  State<_OpenRouterKeyCard> createState() => _OpenRouterKeyCardState();
}

class _OpenRouterKeyCardState extends State<_OpenRouterKeyCard> {
  final TextEditingController _keyController = TextEditingController();
  bool _configured = false;
  bool _loading = true;
  bool _saving = false;
  bool _showKey = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _refreshStatus();
  }

  @override
  void dispose() {
    _keyController.clear();
    _keyController.dispose();
    super.dispose();
  }

  Future<void> _refreshStatus() async {
    try {
      final configured = await context
          .read<ApiService>()
          .openRouterKeyConfigured();
      if (!mounted) return;
      setState(() {
        _configured = configured;
        _loading = false;
        _error = null;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error.message;
      });
    }
  }

  Future<void> _save() async {
    final key = _keyController.text.trim();
    if (key.isEmpty) {
      setState(() => _error = 'Paste your OpenRouter key first.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await context.read<ApiService>().saveOpenRouterKey(key);
      if (!mounted) return;
      _keyController.clear();
      setState(() {
        _configured = true;
        _saving = false;
        _showKey = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('OpenRouter key saved securely.')),
      );
    } on ApiException catch (error) {
      if (!mounted) return;
      _keyController.clear();
      setState(() {
        _saving = false;
        _showKey = false;
        _error = error.message;
      });
    }
  }

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Remove OpenRouter key?'),
        content: const Text(
          'AI task generation will stop working until you add a key again.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Remove key'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await context.read<ApiService>().deleteOpenRouterKey();
      if (!mounted) return;
      setState(() {
        _configured = false;
        _saving = false;
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('OpenRouter key removed.')));
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = error.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final s = context.s;
    return Material(
      type: MaterialType.transparency,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: colors.bgSurface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: colors.borderDefault),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: colors.accentSubtle,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Icon(
                    Icons.auto_awesome_rounded,
                    size: 18,
                    color: colors.accentSolid,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    s.openRouterTitle,
                    style: _t(16, FontWeight.w800, colors.textPrimary),
                  ),
                ),
                IconButton(
                  tooltip: 'Refresh key status',
                  onPressed: _loading || _saving ? null : _refreshStatus,
                  icon: Icon(
                    Icons.refresh_rounded,
                    size: 20,
                    color: colors.textSecondary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              s.openRouterSub,
              style: _t(13, FontWeight.w400, colors.textSecondary, h: 1.4),
            ),
            const SizedBox(height: 12),
            if (_loading)
              const LinearProgressIndicator()
            else
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: _configured ? colors.accentSubtle : colors.bgSunken,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _configured
                          ? Icons.check_circle_rounded
                          : Icons.info_outline_rounded,
                      size: 16,
                      color: _configured
                          ? colors.accentSolid
                          : colors.textMuted,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      _configured ? s.keyConfigured : s.noKeyConfigured,
                      style: _t(
                        12,
                        FontWeight.w700,
                        _configured ? colors.accentText : colors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 12),
            TextField(
              controller: _keyController,
              enabled: !_saving,
              obscureText: !_showKey,
              autocorrect: false,
              enableSuggestions: false,
              autofillHints: const [],
              maxLength: 512,
              decoration: InputDecoration(
                labelText: s.pasteOpenRouterKey,
                hintText: 'sk-or-…',
                counterText: '',
                prefixIcon: const Icon(Icons.key_outlined, size: 20),
                suffixIcon: IconButton(
                  tooltip: _showKey ? 'Hide key' : 'Show key',
                  onPressed: () => setState(() => _showKey = !_showKey),
                  icon: Icon(
                    _showKey ? Icons.visibility_off : Icons.visibility,
                    size: 20,
                  ),
                ),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 6),
              Text(
                _error!,
                style: _t(12, FontWeight.w600, colors.dangerText),
              ),
            ],
            const SizedBox(height: 12),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: HonestDonePalette.amber,
                foregroundColor: HonestDonePalette.black,
                minimumSize: const Size.fromHeight(48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: _saving || _loading ? null : _save,
              child: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: HonestDonePalette.black,
                      ),
                    )
                  : Text(
                      s.saveKey,
                      style: _t(14, FontWeight.w800, HonestDonePalette.black),
                    ),
            ),
            if (_configured) ...[
              const SizedBox(height: 4),
              TextButton(
                onPressed: _saving ? null : _delete,
                child: Text(
                  s.removeSavedKey,
                  style: _t(13, FontWeight.w600, colors.textSecondary),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}


class _CoachSettingsCard extends StatelessWidget {
  const _CoachSettingsCard();

  @override
  Widget build(BuildContext context) {
    final p = context.hd;
    final coach = coachInfoFromId(context.watch<AuthProvider>().user?.coachType);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: p.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'HONEST COACH',
                style: _t(10, FontWeight.w800, p.amberDeep, ls: 1.2),
              ),
              const Spacer(),
              PressScale(
                onTap: () => CoachPickerSheet.show(context),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: p.amberSoft,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: p.amberBorder),
                  ),
                  child: Text(
                    'Change',
                    style: _t(11, FontWeight.w800, p.amberDeep),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              CoachMascot(coachId: coach.id, size: 52),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          coach.name,
                          style: _t(17, FontWeight.w800, p.ink),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: coach.badgeColor,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            coach.difficulty,
                            style: _t(10, FontWeight.w800, coach.badgeTextColor),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      coach.pressureLabel,
                      style: _t(12, FontWeight.w700, p.amberDeep),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Applies to newly created goals.',
                      style: _t(11, FontWeight.w500, p.muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
