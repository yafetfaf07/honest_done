import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Hero image for the welcome card. Swap this one constant to change it.
const String _heroImageUrl =
    'https://images.unsplash.com/photo-1690482573498-f788ef736571?w=800&q=80';

const _green = Color(0xFF22C55E);
const _greenDeep = Color(0xFF166534);
const _ink = Color(0xFF111827);
const _muted = Color(0xFF4B5563);
const _blue = Color(0xFF2563EB);

TextStyle _t(double size, FontWeight w, Color c, {double? h}) =>
    GoogleFonts.plusJakartaSans(
      fontSize: size,
      fontWeight: w,
      color: c,
      height: h,
    );

/// First-run welcome. The gate decides what comes next, so both "Get Started"
/// and "Login" hand control back through [onGetStarted].
class FirstPage extends StatelessWidget {
  const FirstPage({super.key, required this.onGetStarted});

  final VoidCallback onGetStarted;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F5FF),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            children: [
              const SizedBox(height: 20),
              Text('FocusForge', style: _t(20, FontWeight.w800, _greenDeep)),
              const SizedBox(height: 20),
              Expanded(child: _WelcomeCard()),
              const SizedBox(height: 16),
              const _Dots(active: 0, count: 3),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 54,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: _green,
                    foregroundColor: _greenDeep,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                  ),
                  onPressed: onGetStarted,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text('Get Started',
                          style: _t(16, FontWeight.w700, _greenDeep)),
                      const SizedBox(width: 8),
                      const Icon(Icons.arrow_forward, size: 20),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('Already have an account? ',
                      style: _t(13, FontWeight.w500, _ink)),
                  GestureDetector(
                    onTap: onGetStarted,
                    child: Text('Login', style: _t(13, FontWeight.w700, _blue)),
                  ),
                ],
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}

class _WelcomeCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        boxShadow: const [
          BoxShadow(
              color: Color(0x14111827), blurRadius: 24, offset: Offset(0, 10)),
        ],
      ),
      child: Column(
        children: [
          Expanded(
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: const Color(0xFFE8F0FB),
                borderRadius: BorderRadius.circular(22),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.network(
                  _heroImageUrl,
                  fit: BoxFit.cover,
                  alignment: const Alignment(0, -0.35),
                  loadingBuilder: (context, child, progress) {
                    if (progress == null) return child;
                    return const Center(
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: _green),
                    );
                  },
                  errorBuilder: (context, error, stack) => const Center(
                    child: Icon(Icons.flag_rounded, size: 64, color: _green),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 22),
          Text(
            'Turn goals into daily\nactions',
            textAlign: TextAlign.center,
            style: _t(24, FontWeight.w800, _ink, h: 1.25),
          ),
          const SizedBox(height: 12),
          Text(
            'Break down dreams into small,\nmanageable tasks that build momentum\nevery day.',
            textAlign: TextAlign.center,
            style: _t(14, FontWeight.w400, _muted, h: 1.5),
          ),
          const SizedBox(height: 10),
        ],
      ),
    );
  }
}

class _Dots extends StatelessWidget {
  const _Dots({required this.active, required this.count});

  final int active;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < count; i++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            margin: const EdgeInsets.symmetric(horizontal: 3),
            width: i == active ? 22 : 8,
            height: 8,
            decoration: BoxDecoration(
              color: i == active ? _green : const Color(0xFFD1D5DB),
              borderRadius: BorderRadius.circular(4),
            ),
          ),
      ],
    );
  }
}
