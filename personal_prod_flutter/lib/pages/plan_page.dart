import 'package:flutter/material.dart';
import 'package:personal_prod/theme/colors.dart';
import 'package:personal_prod/theme/spacing.dart';
import 'package:personal_prod/theme/surfaces.dart';

class PlanPage extends StatefulWidget {
  const PlanPage({super.key});

  @override
  State<PlanPage> createState() => _PlanPageState();
}

class _PlanPageState extends State<PlanPage> {
  late DateTime _selectedDate;

  @override
  void initState() {
    super.initState();
    _selectedDate = DateTime.now();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Plan'),
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.layoutMargin),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: AppSpacing.spaceXl),
              // Date navigation
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    icon: const Icon(Icons.chevron_left),
                    onPressed: () {
                      setState(() => _selectedDate = _selectedDate.subtract(const Duration(days: 1)));
                    },
                  ),
                  Text(
                    _formatDate(_selectedDate),
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.chevron_right),
                    onPressed: () {
                      setState(() => _selectedDate = _selectedDate.add(const Duration(days: 1)));
                    },
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.spaceXl),
              // Empty state
              Container(
                padding: const EdgeInsets.all(AppSpacing.space2xl),
                decoration: AppCard.surfaceCard(context),
                child: Column(
                  children: [
                    Icon(
                      Icons.calendar_today,
                      size: 48,
                      color: colors.textMuted,
                    ),
                    const SizedBox(height: AppSpacing.spaceMd),
                    Text(
                      'No focus blocks planned',
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                    const SizedBox(height: AppSpacing.spaceSm),
                    Text(
                      'Add focus time to structure your day',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: colors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.spaceXl),
              ElevatedButton.icon(
                onPressed: () => _showAddBlockSheet(context),
                icon: const Icon(Icons.add),
                label: const Text('Add Focus Block'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showAddBlockSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => const _AddBlockSheet(),
    );
  }

  String _formatDate(DateTime date) {
    final days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${days[date.weekday - 1]}, ${months[date.month - 1]} ${date.day}';
  }
}

class _AddBlockSheet extends StatefulWidget {
  const _AddBlockSheet();

  @override
  State<_AddBlockSheet> createState() => _AddBlockSheetState();
}

class _AddBlockSheetState extends State<_AddBlockSheet> {
  late TimeOfDay _startTime;
  int _duration = 30;
  Color _blockColor = AppPalette.purple600;

  @override
  void initState() {
    super.initState();
    _startTime = TimeOfDay.now();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.9,
      builder: (context, scrollController) {
        return Column(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.layoutMargin, vertical: AppSpacing.spaceMd),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text('Cancel', style: TextStyle(color: colors.accentText)),
                  ),
                  Text('New Block', style: Theme.of(context).textTheme.titleLarge),
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Add'),
                  ),
                ],
              ),
            ),
            Divider(color: colors.borderSeparator),
            Expanded(
              child: ListView(
                controller: scrollController,
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.layoutMargin, vertical: AppSpacing.spaceMd),
                children: [
                  Text('Duration', style: Theme.of(context).textTheme.bodySmall?.copyWith(color: colors.textSecondary)),
                  const SizedBox(height: AppSpacing.spaceSm),
                  Wrap(
                    spacing: AppSpacing.spaceSm,
                    children: [15, 25, 30, 45, 60, 90, 120].map((min) {
                      return FilterChip(
                        label: Text('${min}m'),
                        selected: _duration == min,
                        onSelected: (selected) {
                          setState(() => _duration = min);
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: AppSpacing.spaceXl),
                  Text('Colour', style: Theme.of(context).textTheme.bodySmall?.copyWith(color: colors.textSecondary)),
                  const SizedBox(height: AppSpacing.spaceSm),
                  Wrap(
                    spacing: AppSpacing.spaceMd,
                    children: [
                      AppPalette.purple600,
                      AppPalette.orange500,
                      AppPalette.green500,
                      AppPalette.cyan500,
                      AppPalette.blue500,
                      AppPalette.red500,
                    ].map((color) {
                      return GestureDetector(
                        onTap: () => setState(() => _blockColor = color),
                        child: Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: color,
                            shape: BoxShape.circle,
                            border: _blockColor == color
                              ? Border.all(color: colors.textOnAccent, width: 3)
                              : null,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}
