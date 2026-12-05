import 'package:flutter/material.dart';

import 'package:personal_prod/components/task_actions.dart';
import 'package:personal_prod/models/models.dart';
import 'package:personal_prod/theme/colors.dart';
import 'package:personal_prod/theme/spacing.dart';
import 'package:personal_prod/theme/surfaces.dart';

/// A single task row.
///
/// Was a self-contained card with a hardcoded title and a local radio that
/// changed nothing; it now renders a real task and reports the toggle upward.
class TaskTile extends StatelessWidget {
  const TaskTile({
    super.key,
    required this.task,
    required this.onToggle,
    this.pending = false,
    this.onDelete,
    this.onQuestions,
  });

  final Task task;
  final ValueChanged<bool> onToggle;
  final bool pending;
  final VoidCallback? onDelete;
  final VoidCallback? onQuestions;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final done = task.isCompleted;
    final locked = !done && isFutureTask(task);

    // The transparency Material gives the checkbox its required ancestor, so
    // the row can be dropped into any container without wrapping it in a
    // Scaffold first.
    return Material(
      type: MaterialType.transparency,
      child: Opacity(
        opacity: locked ? 0.68 : 1.0,
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: AppSpacing.spaceSm),
          width: double.infinity,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.spaceSm,
            vertical: AppSpacing.spaceMd,
          ),
          decoration: BoxDecoration(
            color: colors.bgSurface,
            borderRadius: AppRadii.lgAll,
            boxShadow: AppShadows.cardBorder(context),
          ),
          child: Row(
            children: [
              SizedBox(
                height: 24,
                width: 24,
                child: pending
                    ? const Padding(
                        padding: EdgeInsets.all(2),
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : locked
                        ? Icon(
                            Icons.lock_outline_rounded,
                            size: 20,
                            color: colors.textMuted,
                          )
                        : Checkbox(
                            value: done,
                            onChanged: (value) => onToggle(value ?? false),
                          ),
              ),
              const SizedBox(width: AppSpacing.spaceXs),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      task.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w500,
                        color: (done || locked)
                            ? colors.textMuted
                            : colors.textPrimary,
                        decoration: done ? TextDecoration.lineThrough : null,
                        decorationColor: colors.textMuted,
                      ),
                    ),
                    if (task.description.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.spaceXs),
                      Text(
                        task.description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          color: (done || locked)
                              ? colors.textMuted
                              : colors.textSecondary,
                        ),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.spaceXs),
                    Text(
                      _dateTimeLabel(task.scheduleTime),
                      style: TextStyle(fontSize: 13, color: colors.textMuted),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.spaceSm),
              if (locked)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: colors.bgSunken,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.lock_outline_rounded,
                        size: 14,
                        color: colors.textMuted,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Locked',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: colors.textMuted,
                        ),
                      ),
                    ],
                  ),
                )
              else if (onQuestions != null)
                TextButton.icon(
                  onPressed: pending ? null : onQuestions,
                  icon: const Icon(Icons.quiz_outlined, size: 18),
                  label: const Text('Questions'),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    minimumSize: const Size(0, 40),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                ),
              if (onDelete != null)
                IconButton(
                  onPressed: pending ? null : onDelete,
                  icon: Icon(Icons.close, size: 18, color: colors.textMuted),
                  tooltip: 'Delete task',
                ),
            ],
          ),
        ),
      ),
    );
  }
}

String _dateTimeLabel(DateTime time) {
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  final local = time.toLocal();
  final now = DateTime.now();
  final isToday =
      local.year == now.year && local.month == now.month && local.day == now.day;
  final hour = local.hour == 0
      ? 12
      : (local.hour > 12 ? local.hour - 12 : local.hour);
  final minute = local.minute.toString().padLeft(2, '0');
  final suffix = local.hour >= 12 ? 'PM' : 'AM';
  final clock = '$hour:$minute $suffix';
  if (isToday) return 'Today · $clock';
  return '${months[local.month - 1]} ${local.day} · $clock';
}
