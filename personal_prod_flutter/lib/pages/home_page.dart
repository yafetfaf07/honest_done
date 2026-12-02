import 'package:animated_bottom_navigation_bar/animated_bottom_navigation_bar.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import 'package:personal_prod/components/add_task_sheet.dart';
import 'package:personal_prod/components/custom_circular_progress.dart';
import 'package:personal_prod/components/reminder_banner.dart';
import 'package:personal_prod/components/state_views.dart';
import 'package:personal_prod/components/task_actions.dart';
import 'package:personal_prod/components/tasks_list.dart';
import 'package:personal_prod/models/models.dart';
import 'package:personal_prod/pages/dashboard_page.dart';
import 'package:personal_prod/pages/focus_page.dart';
import 'package:personal_prod/pages/goals_page.dart';
import 'package:personal_prod/pages/profile_page.dart';
import 'package:personal_prod/pages/stats_page.dart';
import 'package:personal_prod/pages/tasks_page.dart';
import 'package:personal_prod/state/auth_provider.dart';
import 'package:personal_prod/state/goals_provider.dart';
import 'package:personal_prod/state/tasks_provider.dart';
import 'package:personal_prod/theme/colors.dart';
import 'package:personal_prod/theme/spacing.dart';
import 'package:personal_prod/theme/surfaces.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

final List<IconData> _navIcons = [
  Icons.home,
  Icons.flag_outlined,
  Icons.timer_sharp,
  Icons.bar_chart,
  Icons.person_outline,
];

final List<String> _navLabels = [
  'Home',
  'Goals',
  'Focus',
  'Insights',
  'Profile',
];

class _HomePageState extends State<HomePage> {
  int _selectedIndex = 0;

  late final List<Widget> _pages = [
    DashboardPage(onOpenFocus: () => setState(() => _selectedIndex = 2)),
    const GoalsPage(),
    const FocusPage(),
    StatsPage(onOpenGoals: () => setState(() => _selectedIndex = 1)),
    const ProfilePage(),
  ];

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    // Match the dashboard's light white/green palette instead of the app's
    // purple accent theme.
    const navActive = Color(0xFF16A34A); // _D.green from dashboard_page
    const navInactive = Color(0xFF94A3B8); // _D.faint from dashboard_page
    const navBackground = Colors.white;

    return Scaffold(
      bottomNavigationBar: AnimatedBottomNavigationBar.builder(
        itemCount: _navIcons.length,
        tabBuilder: (index, isActive) {
          return Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                _navIcons[index],
                color: isActive ? navActive : navInactive,
                size: 24,
              ),
              const SizedBox(height: 2),
              Text(
                _navLabels[index],
                style: GoogleFonts.outfit(
                  fontSize: 10,
                  color: isActive ? navActive : navInactive,
                  fontWeight: isActive ? FontWeight.w600 : FontWeight.normal,
                ),
              ),
            ],
          );
        },
        activeIndex: _selectedIndex,
        gapLocation: GapLocation.none,
        notchSmoothness: NotchSmoothness.verySmoothEdge,
        leftCornerRadius: 0,
        rightCornerRadius: 0,
        elevation: 10,
        backgroundColor: navBackground,
        onTap: (int index) {
          setState(() => _selectedIndex = index);
        },
      ),
      // Home, Goals, Focus, and Insights draw their own FocusForge headers.
      appBar: _selectedIndex <= 3
          ? null
          : AppBar(
              title: Text(_navLabels[_selectedIndex]),
              leading: const SizedBox.shrink(),
            ),
      body: Column(
        children: [
          const ReminderBanner(),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              child: _pages[_selectedIndex],
            ),
          ),
        ],
      ),
    );
  }
}

class _HomeDashboard extends StatelessWidget {
  const _HomeDashboard({required this.onOpenFocus});

  final VoidCallback onOpenFocus;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final tasks = context.watch<TasksProvider>();
    final user = context.watch<AuthProvider>().user;
    final today = _tasksForToday(tasks.upcoming);

    return SingleChildScrollView(
      key: const ValueKey('home-dashboard'),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.layoutMargin),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: AppSpacing.spaceXl),
            Text(
              _greeting(user?.name),
              style: TextStyle(
                fontWeight: FontWeight.w500,
                color: colors.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.spaceMd),
            // Quick focus card
            Container(
              constraints: const BoxConstraints(minHeight: 100),
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.spaceMd,
                vertical: AppSpacing.spaceMd,
              ),
              decoration: BoxDecoration(
                borderRadius: AppRadii.mdAll,
                gradient: LinearGradient(
                  colors: [
                    colors.accentSolid,
                    colors.accentHover,
                  ],
                ),
                boxShadow: AppShadows.elevated(context),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'Ready to focus?',
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: colors.textOnAccent,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.spaceSm),
                        Text(
                          'Start a deep work session',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: colors.textOnAccent.withAlpha(200),
                          ),
                        ),
                      ],
                    ),
                  ),
                  ElevatedButton(
                    onPressed: onOpenFocus,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: colors.textOnAccent,
                      foregroundColor: colors.accentSolid,
                    ),
                    child: const Text('Start'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.spaceXl),
            // Today stats row
            Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(AppSpacing.spaceMd),
                    decoration: AppCard.surfaceCard(context),
                    child: Column(
                      children: [
                        Text(
                          'Focused',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: colors.textMuted,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.spaceSm),
                        Text(
                          '45m',
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: colors.accentSolid,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.spaceMd),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(AppSpacing.spaceMd),
                    decoration: AppCard.surfaceCard(context),
                    child: Column(
                      children: [
                        Text(
                          'Streak',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: colors.textMuted,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.spaceSm),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              '🔥 ',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            Text(
                              '7',
                              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.spaceXl),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  "TODAY'S TASKS",
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                    color: colors.textSecondary,
                    letterSpacing: 0.5,
                  ),
                ),
                TextButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const TasksPage()),
                  ),
                  child: const Text('View All'),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.spaceSm),
            _TodayTasks(tasks: today),
          ],
        ),
      ),
    );
  }

  static String _greeting(String? name) {
    final first = (name ?? '').trim().split(RegExp(r'\s+')).first;
    if (first.isEmpty) return 'WELCOME BACK';
    return 'WELCOME BACK, ${first.toUpperCase()}';
  }

  static List<Task> _tasksForToday(List<Task> upcoming) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final tomorrow = today.add(const Duration(days: 1));
    return upcoming.where((t) {
      final at = t.scheduleTime.toLocal();
      return !at.isBefore(today) && at.isBefore(tomorrow);
    }).take(5).toList(growable: false);
  }
}

class _TodayTasks extends StatelessWidget {
  const _TodayTasks({required this.tasks});

  final List<Task> tasks;

  @override
  Widget build(BuildContext context) {
    final provider = context.read<TasksProvider>();

    if (provider.isInitialLoad) return const LoadingView();

    if (tasks.isEmpty) {
      return Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.spaceLg,
          vertical: AppSpacing.spaceXl,
        ),
        decoration: AppCard.surfaceCard(context),
        child: Column(
          children: [
            Text(
              'Nothing scheduled for today.',
              style: TextStyle(color: context.colors.textSecondary),
            ),
            const SizedBox(height: AppSpacing.spaceXs),
            TextButton(
              onPressed: () => _addTask(context),
              child: const Text('Add a task'),
            ),
          ],
        ),
      );
    }

    return Column(
      children: [
        for (final task in tasks)
          TaskTile(
            task: task,
            pending: provider.isPending(task.id),
            onToggle: (completed) => toggleTask(context, task, completed),
            onDelete: () => deleteTask(context, task),
          ),
        const SizedBox(height: AppSpacing.spaceSm),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => _addTask(context),
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Add a task'),
          ),
        ),
      ],
    );
  }

  static Future<void> _addTask(BuildContext context) async {
    if (context.read<GoalsProvider>().goals.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Create a goal first, then add tasks to it.')),
      );
      return;
    }

    final created = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const AddTaskSheet(),
    );
    if (created == true && context.mounted) {
      await context.read<GoalsProvider>().refresh();
    }
  }
}
