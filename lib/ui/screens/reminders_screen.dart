import 'dart:async';

import 'package:flutter/material.dart';
import 'package:phosphor_glyphs/phosphor_glyphs.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../core/recurrence.dart';
import '../../core/theme.dart';
import '../../data/app_controller.dart';
import '../../data/models.dart';
import '../routes.dart';
import '../widgets/common.dart';
import '../widgets/note_actions.dart';

class RemindersScreen extends StatefulWidget {
  const RemindersScreen({super.key});

  @override
  State<RemindersScreen> createState() => _RemindersScreenState();
}

class _RemindersScreenState extends State<RemindersScreen> {
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    // Keeps "Due" / "Upcoming" accurate while the app stays open.
    _ticker = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  Future<void> _connectCalendar() async {
    final c = context.read<AppController>();
    final l = context.l;
    final ok = await c.connectCalendar();
    if (!mounted) return;
    showAppToast(
      context,
      ok ? l.calendarEnabledToast : l.calendarConnectFailed,
      danger: !ok,
    );
  }

  Future<void> _markDone(NoteModel note) async {
    final c = context.read<AppController>();
    final l = context.l;
    final locale = Localizations.localeOf(context);
    await c.markReminderDone(note.id);
    if (!mounted) return;
    final updated = c.noteById(note.id) ?? note;
    final next = nextReminderOccurrence(updated, DateTime.now());
    showAppToast(
      context,
      next == null
          ? l.reminderDoneNext('')
          : l.reminderDoneNext(formatDateTime(next, locale)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<AppController>();
    final l = context.l;
    final nc = context.nc;
    final locale = Localizations.localeOf(context);
    final now = DateTime.now();

    final reminders = c.reminderNotes;
    final due = <NoteModel>[];
    final upcoming = <NoteModel>[];
    for (final note in reminders) {
      if (isReminderDue(note, now)) {
        due.add(note);
      } else {
        upcoming.add(note);
      }
    }
    upcoming.sort((a, b) {
      final nextA = nextReminderOccurrence(a, now);
      final nextB = nextReminderOccurrence(b, now);
      if (nextA == null && nextB == null) return 0;
      if (nextA == null) return 1;
      if (nextB == null) return -1;
      return nextA.compareTo(nextB);
    });

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 150),
        children: [
          Text(
            l.remindersTabTitle,
            style: Theme.of(context).textTheme.headlineLarge,
          ),
          const SizedBox(height: 14),
          _CalendarBanner(onConnect: _connectCalendar),
          const SizedBox(height: 20),
          if (reminders.isEmpty)
            EmptyState(
              icon: PhosphorIconsRegular.bellRinging,
              title: l.noRemindersTitle,
              body: l.noRemindersBody,
            )
          else ...[
            if (due.isNotEmpty) ...[
              SectionHeader(
                title: l.dueSection,
                trailing: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: nc.lime,
                    borderRadius: BorderRadius.circular(kPillRadius),
                  ),
                  child: Text(
                    '${due.length}',
                    style: Theme.of(context).textTheme.labelSmall
                        ?.copyWith(color: nc.onLime),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              for (final note in due)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _ReminderTile(
                    key: ValueKey('due_${note.id}'),
                    note: note,
                    due: true,
                    scheduleLabel: scheduleLineFull(
                      l,
                      ReminderUnit.fromKey(note.reminderUnit),
                      note.reminderInterval ?? 1,
                    ),
                    dateLabel: l.dueSince(_formatDue(note, now, locale)),
                    onTap: () => openNoteEditor(context, note.id),
                    onLongPress: () => showNoteActionsSheet(context, note),
                    onDone: () => _markDone(note),
                  ),
                ),
            ] else if (upcoming.isNotEmpty) ...[
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: nc.surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: nc.border),
                ),
                child: Row(
                  children: [
                    Icon(
                      PhosphorIconsRegular.checkCircle,
                      size: 20,
                      color: nc.muted,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        l.allCaughtUp,
                        style: Theme.of(context).textTheme.bodyMedium
                            ?.copyWith(color: nc.muted),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
            ],
            if (upcoming.isNotEmpty) ...[
              SectionHeader(title: l.upcomingSection),
              const SizedBox(height: 10),
              for (final note in upcoming)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _ReminderTile(
                    key: ValueKey('up_${note.id}'),
                    note: note,
                    due: false,
                    scheduleLabel: scheduleLineFull(
                      l,
                      ReminderUnit.fromKey(note.reminderUnit),
                      note.reminderInterval ?? 1,
                    ),
                    dateLabel: l.reminderNextAt(_formatNext(note, now, locale)),
                    onTap: () => openNoteEditor(context, note.id),
                    onLongPress: () => showNoteActionsSheet(context, note),
                  ),
                ),
            ],
          ],
        ],
      ),
    );
  }

  String _formatDue(NoteModel note, DateTime now, Locale locale) {
    final occurrence = dueOccurrence(note, now);
    if (occurrence == null) return '';
    return formatDateTime(occurrence, locale);
  }

  String _formatNext(NoteModel note, DateTime now, Locale locale) {
    final next = nextReminderOccurrence(note, now);
    if (next == null) return '';
    return formatDateTime(next, locale);
  }
}

class _CalendarBanner extends StatelessWidget {
  const _CalendarBanner({required this.onConnect});

  final VoidCallback onConnect;

  @override
  Widget build(BuildContext context) {
    final c = context.watch<AppController>();
    final l = context.l;
    final nc = context.nc;
    final canConnect = c.calendar != null && c.user != null;

    if (!c.calendarEnabled) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: nc.surface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: nc.border),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            IconBadge(
              icon: PhosphorIconsRegular.calendarBlank,
              color: nc.lime,
              iconColor: nc.onLime,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l.googleCalendarBannerOff,
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: nc.ink, height: 1.45),
                  ),
                  if (canConnect) ...[
                    const SizedBox(height: 10),
                    FilledButton.icon(
                      onPressed: onConnect,
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(48, 44),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                      ),
                      icon: const Icon(
                        PhosphorIconsRegular.calendarPlus,
                        size: 18,
                      ),
                      label: Text(l.googleCalendarBannerConnect),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      );
    }

    final needsAuth = c.calendarNeedsAuth;
    final String status;
    IconData icon;
    if (needsAuth) {
      status = l.googleCalendarBannerReauth;
      icon = PhosphorIconsRegular.warningCircle;
    } else if (c.calendarBusy) {
      status = l.calendarSyncing;
      icon = PhosphorIconsRegular.arrowsClockwise;
    } else if (c.pendingCalendar > 0) {
      status = l.calendarPending(c.pendingCalendar);
      icon = PhosphorIconsRegular.calendarBlank;
    } else {
      status = l.calendarAllSynced;
      icon = PhosphorIconsRegular.calendarCheck;
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: needsAuth ? nc.dangerSoft : nc.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: needsAuth ? nc.danger.withValues(alpha: 0.35) : nc.border,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          IconBadge(
            icon: icon,
            color: needsAuth ? nc.surface : nc.lime,
            iconColor: needsAuth ? nc.danger : nc.onLime,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              status,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: needsAuth ? nc.danger : nc.ink,
                height: 1.45,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          if (needsAuth && canConnect) ...[
            const SizedBox(width: 8),
            FilledButton(
              onPressed: onConnect,
              style: FilledButton.styleFrom(
                minimumSize: const Size(48, 44),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
              ),
              child: Text(l.googleCalendarBannerReconnect),
            ),
          ],
        ],
      ),
    );
  }
}

class _ReminderTile extends StatelessWidget {
  const _ReminderTile({
    super.key,
    required this.note,
    required this.due,
    required this.scheduleLabel,
    required this.dateLabel,
    required this.onTap,
    required this.onLongPress,
    this.onDone,
  });

  final NoteModel note;
  final bool due;
  final String scheduleLabel;
  final String dateLabel;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  final VoidCallback? onDone;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final nc = context.nc;
    final textTheme = Theme.of(context).textTheme;
    final bg = noteColorFor(note.color, Theme.of(context).brightness);
    final isDefault = note.color == 'default';
    final title = note.title.trim();
    final body = note.bodyPlain.trim();

    return Material(
      color: bg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(kCardRadius),
        side: isDefault && !due
            ? BorderSide(color: nc.border)
            : BorderSide.none,
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: due ? nc.lime : nc.ink.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Icon(
                      due
                          ? PhosphorIconsFill.bellRinging
                          : PhosphorIconsRegular.bell,
                      size: 19,
                      color: due ? nc.onLime : nc.ink,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title.isEmpty ? l.untitledNote : title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.titleMedium?.copyWith(
                            color: title.isEmpty ? nc.muted : nc.ink,
                          ),
                        ),
                        if (body.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            body,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.bodySmall?.copyWith(
                              color: nc.ink.withValues(alpha: 0.72),
                              height: 1.4,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Icon(
                      PhosphorIconsRegular.caretRight,
                      size: 16,
                      color: nc.ink.withValues(alpha: 0.72),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.only(left: 50),
                child: Row(
                  children: [
                    Icon(
                      due
                          ? PhosphorIconsRegular.alarm
                          : PhosphorIconsRegular.repeat,
                      size: 14,
                      color: due ? nc.ink : nc.ink.withValues(alpha: 0.7),
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        due ? dateLabel : '$scheduleLabel · $dateLabel',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.labelSmall?.copyWith(
                          color: due ? nc.ink : nc.ink.withValues(alpha: 0.72),
                          fontWeight: due ? FontWeight.w700 : FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (due && onDone != null) ...[
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.only(left: 50),
                  child: FilledButton.icon(
                    onPressed: onDone,
                    style: FilledButton.styleFrom(
                      backgroundColor: nc.lime,
                      foregroundColor: nc.onLime,
                      minimumSize: const Size(48, 44),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                    ),
                    icon: const Icon(PhosphorIconsRegular.check, size: 17),
                    label: Text(l.markReminderDone),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
