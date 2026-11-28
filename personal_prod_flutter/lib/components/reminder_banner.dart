import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:personal_prod/state/reminders_provider.dart';
import 'package:personal_prod/theme/colors.dart';
import 'package:personal_prod/theme/spacing.dart';

/// Shows a task reminder that arrived over the socket while the app was open.
///
/// The system popup for a task comes from the on-device alarm, so this banner
/// deliberately is not a notification: it only reflects what the backend pushed
/// just now, and is informational.
class ReminderBanner extends StatelessWidget {
  const ReminderBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final provider = context.watch<RemindersProvider>();
    final current = provider.current;
    if (current == null) return const SizedBox.shrink();

    return Material(
      color: colors.accentSolid,
      child: InkWell(
        onTap: provider.acknowledge,
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.layoutMargin,
              AppSpacing.spaceMd,
              AppSpacing.spaceSm,
              AppSpacing.spaceMd,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.notifications_active_outlined,
                  color: colors.textOnAccent,
                  size: 22,
                ),
                const SizedBox(width: AppSpacing.spaceMd),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        current.message,
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                              color: colors.textOnAccent,
                            ),
                      ),
                      const SizedBox(height: AppSpacing.spaceXs),
                      Text(
                        current.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              color: colors.textOnAccent,
                            ),
                      ),
                      const SizedBox(height: AppSpacing.spaceXs),
                      Text(
                        'Starts at ${_timeLabel(current.scheduleTime)}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: colors.accentText,
                            ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: provider.acknowledge,
                  icon: const Icon(Icons.close),
                  color: colors.textOnAccent,
                  tooltip: 'Dismiss',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

String _timeLabel(DateTime time) {
  final local = time.toLocal();
  final hour =
      local.hour == 0 ? 12 : (local.hour > 12 ? local.hour - 12 : local.hour);
  final minute = local.minute.toString().padLeft(2, '0');
  final suffix = local.hour >= 12 ? 'PM' : 'AM';
  return '$hour:$minute $suffix';
}
