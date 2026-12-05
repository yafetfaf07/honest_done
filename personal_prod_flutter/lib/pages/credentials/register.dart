import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import 'package:personal_prod/components/honest_done_logo.dart';
import 'package:personal_prod/state/auth_provider.dart';
import 'package:personal_prod/theme/colors.dart';

TextStyle _t(double size, FontWeight w, Color c, {double? h, double? ls}) =>
    GoogleFonts.outfit(
      fontSize: size,
      fontWeight: w,
      color: c,
      height: h,
      letterSpacing: ls,
    );

/// Account creation styled with the Honest Done design system
/// (Warm Alabaster / Obsidian + Jet Black + Amber).
///
/// Password length is checked here as well as on the server because bcrypt
/// ignores anything past 72 bytes, so a longer password would otherwise appear
/// to work while silently not protecting the tail.
class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();

    final auth = context.read<AuthProvider>();
    final ok = await auth.register(
      name: _nameController.text,
      email: _emailController.text,
      password: _passwordController.text,
    );
    // On success the auth gate replaces the whole tree, so pop the register
    // route to avoid leaving it on the navigator stack behind the home page.
    if (ok && mounted) {
      Navigator.of(context).pop();
    }
  }

  Future<void> _signInWithGoogle() async {
    FocusScope.of(context).unfocus();
    final ok = await context.read<AuthProvider>().loginWithGoogle();
    if (ok && mounted) {
      Navigator.of(context).pop();
    }
  }

  InputDecoration _fieldDecoration(
    HonestDoneThemeColors p,
    AppColors colors, {
    required String label,
    required IconData icon,
    String? helperText,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      labelText: label,
      helperText: helperText,
      labelStyle: _t(14, FontWeight.w500, p.muted),
      floatingLabelStyle: _t(13, FontWeight.w700, p.amberDeep),
      helperStyle: _t(12, FontWeight.w500, p.faint),
      errorStyle: _t(12, FontWeight.w500, colors.dangerText),
      filled: true,
      fillColor: p.surfaceMuted,
      prefixIcon: Icon(icon, size: 20, color: p.muted),
      suffixIcon: suffixIcon,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: p.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: p.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: p.amber, width: 1.8),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: colors.dangerSolid),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: colors.dangerSolid, width: 1.8),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.hd;
    final colors = context.colors;
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      backgroundColor: p.bg,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Row(
                children: [
                  PressScale(
                    onTap: auth.busy ? null : () => Navigator.of(context).pop(),
                    child: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: p.surfaceMuted,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: p.border),
                      ),
                      child: Icon(Icons.arrow_back_rounded,
                          size: 20, color: p.ink),
                    ),
                  ),
                  const SizedBox(width: 12),
                  const HonestDoneBrand(logoSize: 30, fontSize: 17),
                ],
              ),
            ),
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(22),
                          decoration: BoxDecoration(
                            color: p.card,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: p.border),
                            boxShadow: p.isDark
                                ? const []
                                : const [
                                    BoxShadow(
                                      color: Color(0x14111111),
                                      blurRadius: 18,
                                      offset: Offset(0, 8),
                                    ),
                                  ],
                          ),
                          child: Form(
                            key: _formKey,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  'GET STARTED',
                                  style: _t(11, FontWeight.w800, p.amberDeep,
                                      ls: 1.3),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Create your account',
                                  style: _t(26, FontWeight.w800, p.ink,
                                      h: 1.15, ls: -0.4),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Start turning goals into honest daily progress.',
                                  style:
                                      _t(14, FontWeight.w400, p.muted, h: 1.45),
                                ),
                                const SizedBox(height: 22),
                                TextFormField(
                                  controller: _nameController,
                                  textCapitalization: TextCapitalization.words,
                                  textInputAction: TextInputAction.next,
                                  autofillHints: const [AutofillHints.name],
                                  style: _t(15, FontWeight.w500, p.ink),
                                  cursorColor: p.amber,
                                  decoration: _fieldDecoration(
                                    p,
                                    colors,
                                    label: 'Name',
                                    icon: Icons.person_outline_rounded,
                                  ),
                                  validator: (value) {
                                    if ((value ?? '').trim().isEmpty) {
                                      return 'Enter your name.';
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 14),
                                TextFormField(
                                  controller: _emailController,
                                  keyboardType: TextInputType.emailAddress,
                                  autocorrect: false,
                                  textInputAction: TextInputAction.next,
                                  autofillHints: const [
                                    AutofillHints.newUsername
                                  ],
                                  style: _t(15, FontWeight.w500, p.ink),
                                  cursorColor: p.amber,
                                  decoration: _fieldDecoration(
                                    p,
                                    colors,
                                    label: 'Email',
                                    icon: Icons.mail_outline_rounded,
                                  ),
                                  validator: (value) {
                                    final text = (value ?? '').trim();
                                    if (text.isEmpty) {
                                      return 'Enter your email.';
                                    }
                                    if (!text.contains('@') ||
                                        !text.contains('.')) {
                                      return 'That does not look like an email address.';
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 14),
                                TextFormField(
                                  controller: _passwordController,
                                  obscureText: _obscure,
                                  textInputAction: TextInputAction.done,
                                  autofillHints: const [
                                    AutofillHints.newPassword
                                  ],
                                  onFieldSubmitted: (_) => _submit(),
                                  style: _t(15, FontWeight.w500, p.ink),
                                  cursorColor: p.amber,
                                  decoration: _fieldDecoration(
                                    p,
                                    colors,
                                    label: 'Password',
                                    icon: Icons.lock_outline_rounded,
                                    helperText: 'At least 8 characters.',
                                    suffixIcon: IconButton(
                                      onPressed: () =>
                                          setState(() => _obscure = !_obscure),
                                      icon: Icon(
                                        _obscure
                                            ? Icons.visibility_outlined
                                            : Icons.visibility_off_outlined,
                                        size: 20,
                                        color: p.muted,
                                      ),
                                      tooltip: _obscure
                                          ? 'Show password'
                                          : 'Hide password',
                                    ),
                                  ),
                                  validator: (value) {
                                    final text = value ?? '';
                                    if (text.isEmpty) {
                                      return 'Choose a password.';
                                    }
                                    if (text.length < 8) {
                                      return 'Use at least 8 characters.';
                                    }
                                    if (text.length > 72) {
                                      return 'Keep it under 72 characters.';
                                    }
                                    return null;
                                  },
                                ),
                                if (auth.error != null) ...[
                                  const SizedBox(height: 14),
                                  _ErrorBanner(message: auth.error!),
                                ],
                                const SizedBox(height: 22),
                                PressScale(
                                  onTap: auth.busy ? null : _submit,
                                  pressedScale: 0.97,
                                  child: AnimatedOpacity(
                                    opacity: auth.busy ? 0.7 : 1.0,
                                    duration: const Duration(milliseconds: 160),
                                    child: Container(
                                      width: double.infinity,
                                      height: 54,
                                      decoration: BoxDecoration(
                                        color: p.amber,
                                        borderRadius: BorderRadius.circular(10),
                                        border: p.isDark
                                            ? null
                                            : Border.all(
                                                color: HonestDonePalette.black,
                                                width: 1.4,
                                              ),
                                        boxShadow: const [
                                          BoxShadow(
                                            color: Color(0x24111111),
                                            blurRadius: 12,
                                            offset: Offset(0, 5),
                                          ),
                                        ],
                                      ),
                                      child: Center(
                                        child: auth.busy
                                            ? const SizedBox(
                                                height: 20,
                                                width: 20,
                                                child:
                                                    CircularProgressIndicator(
                                                  strokeWidth: 2.2,
                                                  color:
                                                      HonestDonePalette.black,
                                                ),
                                              )
                                            : Row(
                                                mainAxisAlignment:
                                                    MainAxisAlignment.center,
                                                children: [
                                                  Text(
                                                    'Create Account',
                                                    style: _t(
                                                      15,
                                                      FontWeight.w800,
                                                      HonestDonePalette.black,
                                                    ),
                                                  ),
                                                  const SizedBox(width: 8),
                                                  const Icon(
                                                    Icons.arrow_forward_rounded,
                                                    size: 20,
                                                    color:
                                                        HonestDonePalette.black,
                                                  ),
                                                ],
                                              ),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 18),
                                Row(
                                  children: [
                                    Expanded(child: Divider(color: p.border)),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 12),
                                      child: Text(
                                        'OR',
                                        style: _t(11, FontWeight.w700, p.faint,
                                            ls: 1.2),
                                      ),
                                    ),
                                    Expanded(child: Divider(color: p.border)),
                                  ],
                                ),
                                const SizedBox(height: 18),
                                PressScale(
                                  onTap: auth.busy ? null : _signInWithGoogle,
                                  pressedScale: 0.97,
                                  child: AnimatedOpacity(
                                    opacity: auth.busy ? 0.6 : 1.0,
                                    duration: const Duration(milliseconds: 160),
                                    child: Container(
                                      width: double.infinity,
                                      height: 52,
                                      decoration: BoxDecoration(
                                        color: p.surfaceMuted,
                                        borderRadius: BorderRadius.circular(10),
                                        border: Border.all(
                                            color: p.border, width: 1.2),
                                      ),
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Container(
                                            width: 24,
                                            height: 24,
                                            decoration: BoxDecoration(
                                              color: Colors.white,
                                              borderRadius:
                                                  BorderRadius.circular(6),
                                              border:
                                                  Border.all(color: p.border),
                                            ),
                                            child: Center(
                                              child: Text(
                                                'G',
                                                style: GoogleFonts.outfit(
                                                  fontSize: 15,
                                                  fontWeight: FontWeight.w800,
                                                  color:
                                                      const Color(0xFF4285F4),
                                                ),
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 10),
                                          Text(
                                            'Continue with Google',
                                            style:
                                                _t(14, FontWeight.w700, p.ink),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              'Already have an account? ',
                              style: _t(13, FontWeight.w500, p.muted),
                            ),
                            PressScale(
                              onTap: auth.busy
                                  ? null
                                  : () => Navigator.of(context).pop(),
                              child: Text(
                                'Log in',
                                style: _t(13, FontWeight.w800, p.amberDeep),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.dangerSubtle,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: colors.dangerSolid.withValues(alpha: 0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.error_outline_rounded, size: 18, color: colors.dangerText),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: _t(13, FontWeight.w500, colors.dangerText, h: 1.35),
            ),
          ),
        ],
      ),
    );
  }
}
