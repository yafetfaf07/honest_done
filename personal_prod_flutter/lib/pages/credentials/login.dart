import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import 'package:personal_prod/components/honest_done_logo.dart';
import 'package:personal_prod/l10n/app_strings.dart';
import 'package:personal_prod/state/auth_provider.dart';
import 'package:personal_prod/theme/colors.dart';
import 'register.dart';

TextStyle _t(double size, FontWeight w, Color c, {double? h, double? ls}) =>
    GoogleFonts.outfit(
      fontSize: size,
      fontWeight: w,
      color: c,
      height: h,
      letterSpacing: ls,
    );

/// Email and password sign-in styled with the Honest Done design system
/// (Warm Alabaster / Obsidian + Jet Black + Amber).
class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();

    final auth = context.read<AuthProvider>();
    final ok = await auth.login(
      email: _emailController.text,
      password: _passwordController.text,
    );
    // The auth gate above this page swaps the tree on success, so there is
    // nothing to navigate to here.
    if (!ok && mounted) {
      // Error text is rendered from provider state below.
    }
  }

  Future<void> _signInWithGoogle() async {
    FocusScope.of(context).unfocus();
    await context.read<AuthProvider>().loginWithGoogle();
  }

  InputDecoration _fieldDecoration(
    HonestDoneThemeColors p,
    AppColors colors, {
    required String label,
    required IconData icon,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      labelText: label,
      labelStyle: _t(14, FontWeight.w500, p.muted),
      floatingLabelStyle: _t(13, FontWeight.w700, p.amberDeep),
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
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Center(
                    child: HonestDoneBrand(logoSize: 38, fontSize: 22),
                  ),
                  const SizedBox(height: 26),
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
                            'SIGN IN',
                            style: _t(11, FontWeight.w800, p.amberDeep,
                                ls: 1.3),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            context.s.welcomeBack,
                            style: _t(26, FontWeight.w800, p.ink,
                                h: 1.15, ls: -0.4),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            context.s.signInSubtitle,
                            style: _t(14, FontWeight.w400, p.muted, h: 1.45),
                          ),
                          const SizedBox(height: 22),
                          TextFormField(
                            controller: _emailController,
                            keyboardType: TextInputType.emailAddress,
                            autocorrect: false,
                            autofillHints: const [AutofillHints.email],
                            textInputAction: TextInputAction.next,
                            style: _t(15, FontWeight.w500, p.ink),
                            cursorColor: p.amber,
                            decoration: _fieldDecoration(
                              p,
                              colors,
                              label: context.s.emailLabel,
                              icon: Icons.mail_outline_rounded,
                            ),
                            validator: (value) {
                              final text = (value ?? '').trim();
                              if (text.isEmpty) return 'Enter your email.';
                              if (!text.contains('@') || !text.contains('.')) {
                                return 'That does not look like an email address.';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _passwordController,
                            obscureText: _obscure,
                            autofillHints: const [AutofillHints.password],
                            textInputAction: TextInputAction.done,
                            onFieldSubmitted: (_) => _submit(),
                            style: _t(15, FontWeight.w500, p.ink),
                            cursorColor: p.amber,
                            decoration: _fieldDecoration(
                              p,
                              colors,
                              label: context.s.passwordLabel,
                              icon: Icons.lock_outline_rounded,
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
                              if ((value ?? '').isEmpty) {
                                return 'Enter your password.';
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
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2.2,
                                            color: HonestDonePalette.black,
                                          ),
                                        )
                                      : Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Text(
                                              'Sign In',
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
                                              color: HonestDonePalette.black,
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
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 12),
                                child: Text(
                                  'OR',
                                  style:
                                      _t(11, FontWeight.w700, p.faint, ls: 1.2),
                                ),
                              ),
                              Expanded(child: Divider(color: p.border)),
                            ],
                          ),
                          const SizedBox(height: 18),
                          _GoogleButton(
                            busy: auth.busy,
                            onTap: _signInWithGoogle,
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
                        'No account yet? ',
                        style: _t(13, FontWeight.w500, p.muted),
                      ),
                      PressScale(
                        onTap: auth.busy
                            ? null
                            : () => Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => const RegisterPage(),
                                  ),
                                ),
                        child: Text(
                          'Create one',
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
    );
  }
}

class _GoogleButton extends StatelessWidget {
  const _GoogleButton({required this.busy, required this.onTap});

  final bool busy;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.hd;
    return PressScale(
      onTap: busy ? null : onTap,
      pressedScale: 0.97,
      child: AnimatedOpacity(
        opacity: busy ? 0.6 : 1.0,
        duration: const Duration(milliseconds: 160),
        child: Container(
          width: double.infinity,
          height: 52,
          decoration: BoxDecoration(
            color: p.surfaceMuted,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: p.border, width: 1.2),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: p.border),
                ),
                child: Center(
                  child: Text(
                    'G',
                    style: GoogleFonts.outfit(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFF4285F4),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                'Continue with Google',
                style: _t(14, FontWeight.w700, p.ink),
              ),
            ],
          ),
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
