import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import 'package:personal_prod/components/honest_done_logo.dart';
import 'package:personal_prod/components/reminder_banner.dart';
import 'package:personal_prod/l10n/app_strings.dart';
import 'package:personal_prod/pages/add_goal_sheet.dart';
import 'package:personal_prod/pages/dashboard_page.dart';
import 'package:personal_prod/pages/goals_page.dart';
import 'package:personal_prod/pages/profile_page.dart';
import 'package:personal_prod/state/auth_provider.dart';
import 'package:personal_prod/state/goals_provider.dart';
import 'package:personal_prod/theme/colors.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _NavItem {
  const _NavItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
  });

  final String label;
  final IconData icon;
  final IconData activeIcon;
}

const _navItems = <_NavItem>[
  _NavItem(
    label: 'Home',
    icon: Icons.home_outlined,
    activeIcon: Icons.home_rounded,
  ),
  _NavItem(
    label: 'Goals',
    icon: Icons.flag_outlined,
    activeIcon: Icons.flag_rounded,
  ),
  _NavItem(
    label: 'Profile',
    icon: Icons.person_outline_rounded,
    activeIcon: Icons.person_rounded,
  ),
];

class _HomePageState extends State<HomePage> {
  int _selectedIndex = 0;
  int _slideDirection = 1;

  late final List<Widget> _pages = [
    DashboardPage(onOpenGoals: () => _selectTab(1)),
    const GoalsPage(),
    const ProfilePage(),
  ];

  void _selectTab(int index) {
    if (index == _selectedIndex) return;
    setState(() {
      _slideDirection = index > _selectedIndex ? 1 : -1;
      _selectedIndex = index;
    });
  }

  Future<void> _openCreateGoal() async {
    final created = await AddGoalSheet.show(context);
    if (created == true && mounted) {
      await context.read<GoalsProvider>().load(force: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final avatarUrl = context.watch<AuthProvider>().user?.avatarUrl ?? '';

    return Scaffold(
      backgroundColor: colors.bgPage,
      floatingActionButton: _selectedIndex <= 1
          ? PressScale(
              onTap: _openCreateGoal,
              pressedScale: 0.91,
              child: Container(
                height: 54,
                padding: const EdgeInsets.symmetric(horizontal: 18),
                decoration: BoxDecoration(
                  color: HonestDonePalette.amber,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: HonestDonePalette.black,
                    width: 1.5,
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x33111111),
                      blurRadius: 14,
                      offset: Offset(0, 6),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.add_rounded,
                      color: HonestDonePalette.black,
                      size: 22,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      context.s.newGoal,
                      style: GoogleFonts.outfit(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: HonestDonePalette.black,
                        letterSpacing: -0.2,
                      ),
                    ),
                  ],
                ),
              ),
            )
          : null,
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      bottomNavigationBar: _HonestDoneNavBar(
        selectedIndex: _selectedIndex,
        avatarUrl: avatarUrl,
        onSelect: _selectTab,
      ),
      body: Column(
        children: [
          const ReminderBanner(),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 240),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              transitionBuilder: (child, animation) {
                final isIncoming = child.key == _pages[_selectedIndex].key ||
                    animation.status == AnimationStatus.forward ||
                    animation.status == AnimationStatus.completed;
                final dx = isIncoming
                    ? 0.05 * _slideDirection
                    : -0.05 * _slideDirection;
                final offset = Tween<Offset>(
                  begin: Offset(dx, 0),
                  end: Offset.zero,
                ).animate(animation);
                return FadeTransition(
                  opacity: animation,
                  child: SlideTransition(position: offset, child: child),
                );
              },
              child: KeyedSubtree(
                key: ValueKey<int>(_selectedIndex),
                child: _pages[_selectedIndex],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HonestDoneNavBar extends StatelessWidget {
  const _HonestDoneNavBar({
    required this.selectedIndex,
    required this.avatarUrl,
    required this.onSelect,
  });

  final int selectedIndex;
  final String avatarUrl;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ColoredBox(
      color: colors.bgPage,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
          child: Container(
            height: 64,
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF18181B) : HonestDonePalette.black,
              borderRadius: BorderRadius.circular(14),
              border: isDark
                  ? Border.all(color: const Color(0xFF2E2E33))
                  : null,
              boxShadow: const [
                BoxShadow(
                  color: Color(0x2B111111),
                  blurRadius: 20,
                  offset: Offset(0, 8),
                ),
              ],
            ),
            child: Row(
              children: [
                for (var i = 0; i < _navItems.length; i++)
                  Expanded(
                    child: _NavTabButton(
                      item: _navItems[i],
                      label: switch (i) {
                        0 => context.s.navHome,
                        1 => context.s.navGoals,
                        _ => context.s.navProfile,
                      },
                      active: selectedIndex == i,
                      avatarUrl: i == 2 ? avatarUrl : '',
                      onTap: () => onSelect(i),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NavTabButton extends StatelessWidget {
  const _NavTabButton({
    required this.item,
    required this.label,
    required this.active,
    required this.onTap,
    this.avatarUrl = '',
  });

  final _NavItem item;
  final String label;
  final bool active;
  final VoidCallback onTap;
  final String avatarUrl;

  Widget _buildIcon() {
    final fallback = Icon(
      active ? item.activeIcon : item.icon,
      size: 21,
      color: active ? HonestDonePalette.black : const Color(0xFF9C958B),
    );
    if (avatarUrl.trim().isEmpty) return fallback;

    return Container(
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: active ? HonestDonePalette.black : const Color(0xFF9C958B),
          width: active ? 1.6 : 1.0,
        ),
      ),
      child: ClipOval(
        child: Image.network(
          avatarUrl,
          width: 22,
          height: 22,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => fallback,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PressScale(
      onTap: onTap,
      pressedScale: 0.92,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        height: double.infinity,
        decoration: BoxDecoration(
          color: active ? HonestDonePalette.amber : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedScale(
              scale: active ? 1.08 : 1.0,
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOutBack,
              child: _buildIcon(),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.outfit(
                fontSize: 11,
                fontWeight: active ? FontWeight.w800 : FontWeight.w500,
                color: active
                    ? HonestDonePalette.black
                    : const Color(0xFF9C958B),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
