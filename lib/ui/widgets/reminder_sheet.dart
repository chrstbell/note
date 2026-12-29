import 'package:flutter/material.dart';
import 'package:phosphor_glyphs/phosphor_glyphs.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../core/recurrence.dart';
import '../../core/theme.dart';
import '../../data/app_controller.dart';
import 'common.dart';

Future<void> showReminderSheet(BuildContext context, String noteId) {
  return showAppSheet<void>(context, (_) => _ReminderSheet(noteId: noteId));
}

const List<int> _presetMonths = [1, 2, 3, 6, 8, 12];

class _ReminderSheet extends StatefulWidget {
  const _ReminderSheet({required this.noteId});

  final String noteId;

  @override
  State<_ReminderSheet> createState() => _ReminderSheetState();
}

class _ReminderSheetState extends State<_ReminderSheet> {
  late DateTime _dateTime;
  late ReminderUnit _unit;
  late int _interval;

  /// Months preset when one is selected, null for a custom interval.
  int? _preset;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final note = context.read<AppController>().noteById(widget.noteId);
    if (note != null && note.hasReminderSettings) {
      _dateTime = DateTime.fromMillisecondsSinceEpoch(note.reminderAt!);
      _unit = ReminderUnit.fromKey(note.reminderUnit);
      _interval = (note.reminderInterval ?? 1).clamp(1, 999);
      if (_unit == ReminderUnit.month && _presetMonths.contains(_interval)) {
        _preset = _interval;
      } else {
        _preset = null;
      }
    } else {
      final now = DateTime.now();
      _dateTime = DateTime(
        now.year,
        now.month,
        now.day,
        now.hour,
      ).add(const Duration(hours: 1));
      _unit = ReminderUnit.month;
      _interval = 1;
      _preset = 1;
    }
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _dateTime,
      firstDate: DateTime(now.year - 5),
      lastDate: DateTime(now.year + 10, 12, 31),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _dateTime = DateTime(
        picked.year,
        picked.month,
        picked.day,
        _dateTime.hour,
        _dateTime.minute,
      );
    });
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_dateTime),
      builder: (ctx, child) => MediaQuery(
        data: MediaQuery.of(ctx).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _dateTime = DateTime(
        _dateTime.year,
        _dateTime.month,
        _dateTime.day,
        picked.hour,
        picked.minute,
      );
    });
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    final c = context.read<AppController>();
    final granted = await c.ensureNotificationPermission();
    await c.saveReminder(
      widget.noteId,
      start: _dateTime,
      unit: _unit,
      interval: _interval,
    );
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final l = context.l;
    final nc = context.nc;
    final textTheme = Theme.of(context).textTheme;
    Navigator.of(context).pop();
    final saved = SnackBar(
      backgroundColor: nc.ink,
      content: Text(
        l.reminderSaved,
        style: textTheme.bodyMedium?.copyWith(
          color: nc.canvas,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(saved);
    if (!granted) {
      messenger.showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 6),
          backgroundColor: nc.ink,
          content: Text(
            l.notificationPermissionDenied,
            style: textTheme.bodyMedium?.copyWith(
              color: nc.canvas,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      );
    }
  }

  Future<void> _disable() async {
    if (_saving) return;
    setState(() => _saving = true);
    final c = context.read<AppController>();
    final l = context.l;
    await c.disableReminder(widget.noteId);
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final nc = context.nc;
    final textTheme = Theme.of(context).textTheme;
    Navigator.of(context).pop();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          backgroundColor: nc.ink,
          content: Text(
            l.reminderDisabled,
            style: textTheme.bodyMedium?.copyWith(
              color: nc.canvas,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<AppController>();
    final l = context.l;
    final nc = context.nc;
    final textTheme = Theme.of(context).textTheme;
    final locale = Localizations.localeOf(context);
    final note = c.noteById(widget.noteId);
    final isEnabled = note?.reminderEnabled ?? false;
    final isCustom = _preset == null;

    final recurrence = Recurrence(
      start: _dateTime,
      unit: _unit,
      interval: _interval,
    );
    final preview = recurrence
        .upcomingAfter(DateTime.now(), 3)
        .map((date) => formatShortDate(date, locale))
        .join(', ');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        SheetHeader(
          icon: PhosphorIconsRegular.bellRinging,
          title: l.reminderSheetTitle,
        ),
        const SizedBox(height: 14),
        Text(
          l.reminderDateTimeLabel,
          style: textTheme.labelMedium?.copyWith(color: nc.muted),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              flex: 3,
              child: _PickerPill(
                icon: PhosphorIconsRegular.calendarBlank,
                label: formatFullDate(_dateTime, locale),
                onTap: _pickDate,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 2,
              child: _PickerPill(
                icon: PhosphorIconsRegular.clock,
                label: formatTime(_dateTime, locale),
                onTap: _pickTime,
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        Text(
          l.reminderRepeatLabel,
          style: textTheme.labelMedium?.copyWith(color: nc.muted),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final months in _presetMonths)
              ChoicePill(
                label: '$months ${l.monthsShort}',
                selected: !isCustom && _preset == months,
                onTap: () => setState(() {
                  _preset = months;
                  _unit = ReminderUnit.month;
                  _interval = months;
                }),
              ),
            ChoicePill(
              label: l.reminderCustom,
              selected: isCustom,
              onTap: () => setState(() {
                if (_preset != null) {
                  _unit = ReminderUnit.month;
                  _interval = 1;
                }
                _preset = null;
              }),
            ),
          ],
        ),
        if (isCustom) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: nc.surfaceAlt,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    for (final unit in ReminderUnit.values)
                      Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(
                            right: unit == ReminderUnit.values.last ? 0 : 6,
                          ),
                          child: ChoicePill(
                            label: reminderUnitLabel(l, unit),
                            selected: _unit == unit,
                            dense: true,
                            onTap: () => setState(() => _unit = unit),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _StepButton(
                      icon: PhosphorIconsRegular.minus,
                      tooltip: '-',
                      onTap: _interval > 1
                          ? () => setState(() => _interval--)
                          : null,
                    ),
                    Expanded(
                      child: Text(
                        scheduleLineFull(l, _unit, _interval),
                        textAlign: TextAlign.center,
                        style: textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    _StepButton(
                      icon: PhosphorIconsRegular.plus,
                      tooltip: '+',
                      onTap: _interval < 999
                          ? () => setState(() => _interval++)
                          : null,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 14),
        if (preview.isNotEmpty)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: nc.lime.withValues(alpha: context.isDark ? 0.16 : 0.35),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                Icon(
                  PhosphorIconsRegular.calendarCheck,
                  size: 18,
                  color: nc.ink,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l.reminderNextPreview(preview),
                    style: textTheme.bodySmall?.copyWith(
                      color: nc.ink,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 18),
        PrimaryButton(
          label: l.saveReminder,
          icon: PhosphorIconsRegular.check,
          busy: _saving,
          onPressed: _save,
        ),
        if (isEnabled) ...[
          const SizedBox(height: 6),
          TextButton.icon(
            onPressed: _saving ? null : _disable,
            style: TextButton.styleFrom(foregroundColor: nc.danger),
            icon: const Icon(PhosphorIconsRegular.x, size: 18),
            label: Text(l.disableReminder),
          ),
        ],
      ],
    );
  }
}

class _PickerPill extends StatelessWidget {
  const _PickerPill({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final nc = context.nc;
    return Material(
      color: nc.surfaceAlt,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          child: Row(
            children: [
              Icon(icon, size: 18, color: nc.ink),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  style: Theme.of(context).textTheme.labelMedium
                      ?.copyWith(fontWeight: FontWeight.w600),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({
    required this.icon,
    required this.onTap,
    required this.tooltip,
  });

  final IconData icon;
  final VoidCallback? onTap;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    final nc = context.nc;
    final enabled = onTap != null;
    return Semantics(
      button: true,
      enabled: enabled,
      label: tooltip,
      child: Tooltip(
        message: tooltip,
        child: Material(
          color: nc.surface,
          shape: const CircleBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: SizedBox(
              width: 46,
              height: 46,
              child: Icon(
                icon,
                size: 20,
                color: enabled ? nc.ink : nc.muted.withValues(alpha: 0.5),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
