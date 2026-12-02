import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:personal_prod/api/api_exception.dart';
import 'package:personal_prod/api/api_service.dart';
import 'package:personal_prod/models/models.dart';
import 'package:personal_prod/state/auth_provider.dart';
import 'package:personal_prod/theme/colors.dart';
import 'package:personal_prod/theme/spacing.dart';
import 'package:personal_prod/theme/surfaces.dart';

/// Profile and session.
///
/// Was a centered placeholder with no way to sign out, so the only way back to
/// the login screen was to kill the app.
class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  Future<void> _logout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Sign out?'),
        content: const Text(
          'You will need to sign in again to see your goals.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Sign out'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    // Clears the stored tokens and flips the gate back to the login screen.
    await context.read<AuthProvider>().logout();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final auth = context.watch<AuthProvider>();
    final user = auth.user;

    return Center(
      key: const ValueKey('profile-page'),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.layoutMargin),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: AppSpacing.spaceXl),
              Center(
                child: CircleAvatar(
                  radius: 40,
                  backgroundColor: colors.accentSubtle,
                  child: Text(
                    _initials(user),
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w700,
                      color: colors.accentText,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.spaceMd),
              Text(
                user?.name ?? 'Signed in',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: colors.textPrimary,
                ),
              ),
              if (user?.email != null) ...[
                const SizedBox(height: AppSpacing.spaceXs),
                Text(
                  user!.email,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: colors.textSecondary),
                ),
              ],
              const SizedBox(height: AppSpacing.space2xl),
              if (auth.error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.spaceLg),
                  child: Text(
                    auth.error!,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: colors.dangerText),
                  ),
                ),
              Container(
                decoration: BoxDecoration(
                  color: colors.bgSurface,
                  borderRadius: AppRadii.lgAll,
                  boxShadow: AppShadows.cardBorder(context),
                ),
                child: Column(
                  children: [
                    _Row(
                      icon: Icons.alternate_email,
                      label: 'Email',
                      value: user?.email ?? 'Not loaded',
                    ),
                    Divider(height: 1, color: colors.borderSeparator),
                    _Row(
                      icon: Icons.badge_outlined,
                      label: 'User ID',
                      value: user?.id ?? 'Not loaded',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.spaceXl),
              const _OpenRouterKeyCard(),
              const SizedBox(height: AppSpacing.spaceXl),
              OutlinedButton.icon(
                onPressed: auth.busy ? null : () => _logout(context),
                icon: auth.busy
                    ? const SizedBox(
                        height: 16,
                        width: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.logout),
                label: const Text('Sign out'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: colors.dangerText,
                  padding: const EdgeInsets.symmetric(
                    vertical: AppSpacing.spaceLg,
                  ),
                  side: BorderSide(color: colors.borderDefault),
                ),
              ),
              const SizedBox(height: AppSpacing.spaceXl),
            ],
          ),
        ),
      ),
    );
  }

  static String _initials(UserProfile? user) {
    final name = (user?.name ?? '').trim();
    if (name.isEmpty) return '?';

    final parts = name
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
    // Do not store the provider key in preferences or retain it after leaving
    // this screen.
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
          'AI requests will stop working until you add a key again.',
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
    return Material(
      type: MaterialType.transparency,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.spaceLg),
        decoration: BoxDecoration(
          color: colors.bgSurface,
          borderRadius: AppRadii.lgAll,
          boxShadow: AppShadows.cardBorder(context),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Icons.auto_awesome, color: colors.accentSolid),
                const SizedBox(width: AppSpacing.spaceSm),
                Expanded(
                  child: Text(
                    'OpenRouter API key',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: colors.textPrimary,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Refresh key status',
                  onPressed: _loading || _saving ? null : _refreshStatus,
                  icon: const Icon(Icons.refresh),
                ),
              ],
            ),
            Text(
              'Your key is encrypted on the server and is never returned to the app. It is not saved on this device.',
              style: TextStyle(color: colors.textSecondary, height: 1.4),
            ),
            const SizedBox(height: AppSpacing.spaceMd),
            if (_loading)
              const LinearProgressIndicator()
            else
              Row(
                children: [
                  Icon(
                    _configured ? Icons.check_circle : Icons.info_outline,
                    size: 18,
                    color: _configured ? colors.successSolid : colors.textMuted,
                  ),
                  const SizedBox(width: AppSpacing.spaceXs),
                  Text(
                    _configured ? 'Key configured' : 'No key configured',
                    style: TextStyle(
                      color: _configured
                          ? colors.successText
                          : colors.textMuted,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            const SizedBox(height: AppSpacing.spaceMd),
            TextField(
              controller: _keyController,
              enabled: !_saving,
              obscureText: !_showKey,
              autocorrect: false,
              enableSuggestions: false,
              autofillHints: const [],
              maxLength: 512,
              decoration: InputDecoration(
                labelText: 'Paste OpenRouter key',
                hintText: 'sk-or-…',
                counterText: '',
                prefixIcon: const Icon(Icons.key_outlined),
                suffixIcon: IconButton(
                  tooltip: _showKey ? 'Hide key' : 'Show key',
                  onPressed: () => setState(() => _showKey = !_showKey),
                  icon: Icon(
                    _showKey ? Icons.visibility_off : Icons.visibility,
                  ),
                ),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: AppSpacing.spaceXs),
              Text(_error!, style: TextStyle(color: colors.dangerText)),
            ],
            const SizedBox(height: AppSpacing.spaceSm),
            FilledButton(
              onPressed: _saving || _loading ? null : _save,
              child: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Save key'),
            ),
            if (_configured) ...[
              const SizedBox(height: AppSpacing.spaceXs),
              TextButton(
                onPressed: _saving ? null : _delete,
                child: const Text('Remove saved key'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.icon, required this.label, required this.value});

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Padding(
      padding: const EdgeInsets.all(AppSpacing.spaceLg),
      child: Row(
        children: [
          Icon(icon, size: 20, color: colors.textMuted),
          const SizedBox(width: AppSpacing.spaceMd),
          Text(label, style: TextStyle(color: colors.textSecondary)),
          const Spacer(),
          Flexible(
            child: Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: colors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
