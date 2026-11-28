import 'package:flutter/material.dart';
import 'package:personal_prod/theme/colors.dart';
import 'package:personal_prod/theme/spacing.dart';
import 'package:personal_prod/theme/surfaces.dart';

class StatsPage extends StatelessWidget {
  const StatsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Stats'),
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.layoutMargin),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: AppSpacing.spaceXl),
              // Today's stats
              Container(
                padding: const EdgeInsets.all(AppSpacing.spaceMd),
                decoration: AppCard.surfaceCard(context),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Today',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.spaceMd),
                    _StatRow(label: 'Focused', value: '45m', context: context),
                    const SizedBox(height: AppSpacing.spaceSm),
                    _StatRow(label: 'Sessions', value: '2', context: context),
                    const SizedBox(height: AppSpacing.spaceSm),
                    _StatRow(label: 'Tasks', value: '3', context: context),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.spaceXl),
              // Week stats
              Container(
                padding: const EdgeInsets.all(AppSpacing.spaceMd),
                decoration: AppCard.surfaceCard(context),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'This Week',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.spaceMd),
                    _StatRow(label: 'Total Focus', value: '285m', context: context),
                    const SizedBox(height: AppSpacing.spaceSm),
                    _StatRow(label: 'Avg/Day', value: '40m', context: context),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.spaceXl),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatRow extends StatelessWidget {
  final String label;
  final String value;
  final BuildContext context;

  const _StatRow({
    required this.label,
    required this.value,
    required this.context,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: Theme.of(context).textTheme.bodyMedium),
        Text(
          value,
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
            fontWeight: FontWeight.bold,
            color: context.colors.accentSolid,
          ),
        ),
      ],
    );
  }
}
