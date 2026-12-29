import 'package:flutter/material.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:phosphor_glyphs/phosphor_glyphs.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../core/recurrence.dart';
import '../../core/theme.dart';
import '../../data/app_controller.dart';
import '../../data/models.dart';
import '../routes.dart';
import 'common.dart';
import 'note_actions.dart';

/// White rounded note card used across Home, Folder, Search and Archive,
/// matching the "Recent notes" cards of the blue/lime moodboard. Notes with
/// a chosen color keep their pastel background.
class NoteCard extends StatelessWidget {
  const NoteCard({super.key, required this.note, this.onTap, this.onLongPress});

  final NoteModel note;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final c = context.watch<AppController>();
    final nc = context.nc;
    final l = context.l;
    final locale = Localizations.localeOf(context);
    final bg = context.noteColor(note.color);
    final isDefault = note.color == 'default';
    final ink = nc.ink;
    final secondary = ink.withValues(alpha: 0.6);

    final items = c
        .checklistFor(note.id)
        .where((item) => item.text.trim().isNotEmpty)
        .toList();
    final previewItems = items.take(3).toList();
    final images = c.imagesFor(note.id);
    final labels = c.labelsFor(note.id);
    final title = note.title.trim();
    final bodyPreview = note.bodyPlain.trim();
    final now = DateTime.now();
    final enabledReminder = note.reminderEnabled && note.hasReminderSettings;
    final due = enabledReminder && isReminderDue(note, now);
    final next = enabledReminder && !due
        ? nextReminderOccurrence(note, now)
        : null;
    final hasFooter = labels.isNotEmpty || due || next != null;
    final openActions =
        onLongPress ?? () => showNoteActionsSheet(context, note);

    final content = Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (images.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: NoteImageView(
                key: ValueKey('card_img_${note.id}'),
                image: images.first,
                width: double.infinity,
                height: 112,
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            const SizedBox(height: 10),
          ],
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 3),
                  child: Text(
                    title.isEmpty ? l.untitledNote : title,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: title.isEmpty ? secondary : ink,
                      fontWeight: FontWeight.w800,
                      fontSize: 16.5,
                      height: 1.25,
                      letterSpacing: -0.2,
                    ),
                  ),
                ),
              ),
              if (note.pinned)
                Padding(
                  padding: const EdgeInsets.only(top: 8, left: 2),
                  child: Icon(
                    PhosphorIconsFill.pushPin,
                    size: 14,
                    color: ink.withValues(alpha: 0.55),
                  ),
                ),
              Semantics(
                button: true,
                label: l.moreActions,
                child: InkWell(
                  onTap: openActions,
                  customBorder: const CircleBorder(),
                  child: SizedBox(
                    width: 36,
                    height: 32,
                    child: Icon(
                      PhosphorIconsRegular.dotsThree,
                      size: 21,
                      color: ink,
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (bodyPreview.isNotEmpty) ...[
            SizedBox(height: previewItems.isNotEmpty ? 4 : 6),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Text(
                bodyPreview,
                maxLines: previewItems.isNotEmpty ? 3 : 7,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontSize: 13,
                  height: 1.45,
                  color: secondary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
          if (previewItems.isNotEmpty) ...[
            const SizedBox(height: 10),
            for (final item in previewItems)
              Padding(
                padding: const EdgeInsets.only(bottom: 6, right: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 1),
                      child: Icon(
                        item.checked
                            ? PhosphorIconsFill.checkCircle
                            : PhosphorIconsRegular.circle,
                        size: 16,
                        color: item.checked ? nc.blue : secondary,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        item.text.trim(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          fontSize: 12.5,
                          color: item.checked ? secondary : ink,
                          fontWeight: FontWeight.w600,
                          decoration: item.checked
                              ? TextDecoration.lineThrough
                              : null,
                          decorationColor: secondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            if (items.length > 3)
              Padding(
                padding: const EdgeInsets.only(left: 22),
                child: Text(
                  '+${items.length - 3}',
                  style: Theme.of(context).textTheme.labelSmall
                      ?.copyWith(color: secondary),
                ),
              ),
          ],
          if (hasFooter) ...[
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  if (due)
                    _Chip(
                      backgroundColor: ink,
                      textColor: nc.lime,
                      icon: PhosphorIconsFill.bellRinging,
                      label: l.dueSection,
                    )
                  else if (next != null)
                    _Chip(
                      backgroundColor: ink.withValues(alpha: 0.07),
                      textColor: ink,
                      icon: PhosphorIconsRegular.bell,
                      label: formatShortDate(next, locale),
                    ),
                  for (final label in labels.take(2))
                    _Chip(
                      backgroundColor: chipColorForLabel(
                        label.color,
                        context.isDark,
                      ),
                      textColor: ink,
                      dotColor: accentColorFor(label.color),
                      label: label.name,
                    ),
                  if (labels.length > 2)
                    _Chip(
                      backgroundColor: ink.withValues(alpha: 0.07),
                      textColor: ink,
                      label: '+${labels.length - 2}',
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );

    return Semantics(
      button: true,
      label: title.isEmpty ? l.untitledNote : title,
      child: Material(
        color: bg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: isDefault && context.isDark
              ? BorderSide(color: nc.border)
              : BorderSide.none,
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap ?? () => openNoteEditor(context, note.id),
          onLongPress: openActions,
          child: content,
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.backgroundColor,
    required this.textColor,
    required this.label,
    this.icon,
    this.dotColor,
  });

  final Color backgroundColor;
  final Color textColor;
  final String label;
  final IconData? icon;
  final Color? dotColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(kPillRadius),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: textColor),
            const SizedBox(width: 4),
          ],
          if (dotColor != null) ...[
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                color: dotColor,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 5),
          ],
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 110),
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelSmall
                  ?.copyWith(color: textColor, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

/// Two-column (three/four on wide screens) masonry grid of notes.
class NoteMasonryGrid extends StatelessWidget {
  const NoteMasonryGrid({
    super.key,
    required this.notes,
    this.padding = EdgeInsets.zero,
    this.shrinkWrap = true,
    this.physics,
    this.onTapNote,
    this.onLongPressNote,
  });

  final List<NoteModel> notes;
  final EdgeInsetsGeometry padding;
  final bool shrinkWrap;
  final ScrollPhysics? physics;
  final void Function(NoteModel note)? onTapNote;
  final void Function(NoteModel note)? onLongPressNote;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final columns = width >= 900 ? 4 : (width >= 640 ? 3 : 2);
    return MasonryGridView.count(
      crossAxisCount: columns,
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      padding: padding,
      shrinkWrap: shrinkWrap,
      physics:
          physics ?? (shrinkWrap ? const NeverScrollableScrollPhysics() : null),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      itemCount: notes.length,
      itemBuilder: (context, index) {
        final note = notes[index];
        return NoteCard(
          key: ValueKey('note_${note.id}'),
          note: note,
          onTap: onTapNote == null ? null : () => onTapNote!(note),
          onLongPress: onLongPressNote == null
              ? null
              : () => onLongPressNote!(note),
        );
      },
    );
  }
}
