import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:phosphor_glyphs/phosphor_glyphs.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../data/app_controller.dart';
import '../../data/models.dart';
import '../routes.dart';
import '../widgets/brand.dart';
import '../widgets/common.dart';
import '../widgets/folder_sheet.dart';
import '../widgets/note_actions.dart';
import '../widgets/note_card.dart';

/// Home tab, laid out after the blue/lime study-app moodboard: avatar header
/// with search, "My folders" illustration row, the lime "Today" checklist
/// card and a masonry grid under "Recent notes".
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.onOpenSearch});

  final VoidCallback onOpenSearch;

  Future<void> _refresh(BuildContext context) async {
    final c = context.read<AppController>();
    final l = context.l;
    final ok = await c.syncNow();
    if (!context.mounted) return;
    if (!ok) {
      showAppToast(
        context,
        c.online ? l.syncFailed : l.offlineBanner,
        danger: false,
      );
    }
  }

  Future<void> _newNote(BuildContext context) async {
    final c = context.read<AppController>();
    final note = await c.createNote();
    if (note == null || !context.mounted) return;
    await openNoteEditor(context, note.id, isNew: true);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<AppController>();
    final l = context.l;
    final nc = context.nc;
    final media = MediaQuery.of(context);
    // Raw window inset (viewPadding is never consumed) with a small floor so
    // the greeting header always clears the status bar and camera cutout.
    final topInset = math.max(media.padding.top, media.viewPadding.top);
    final topPadding = math.max(topInset + 16, 34.0);
    // Home lists standalone notes only. Notes inside a folder live in that
    // folder and never show up here, even while pinned.
    final ordered = c.homeNotes;

    return RefreshIndicator(
      onRefresh: () => _refresh(context),
      color: nc.blue,
      backgroundColor: nc.surface,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        padding: EdgeInsets.fromLTRB(20, topPadding, 20, 150),
        children: [
          _HomeHeader(
            onOpenSearch: onOpenSearch,
            onSync: () => _refresh(context),
          ),
          if (c.updateBannerVisible) ...[
            const SizedBox(height: 14),
            const _UpdateBanner(),
          ],
          const SizedBox(height: 22),
          _SectionTitle(title: l.myFolders),
          const SizedBox(height: 12),
          _FolderRow(onNewFolder: () => showFolderEditorSheet(context)),
          const SizedBox(height: 22),
          _TodayCard(onNewNote: () => _newNote(context)),
          const SizedBox(height: 22),
          _SectionTitle(
            title: l.recentNotes,
            trailing: l.notesCount(ordered.length),
          ),
          const SizedBox(height: 12),
          if (ordered.isEmpty)
            _EmptyNotes(onCreate: () => _newNote(context))
          else
            NoteMasonryGrid(
              notes: ordered,
              onTapNote: (note) => openNoteEditor(context, note.id),
              onLongPressNote: (note) => showNoteActionsSheet(context, note),
            ),
        ],
      ),
    );
  }
}

class _HomeHeader extends StatelessWidget {
  const _HomeHeader({required this.onOpenSearch, required this.onSync});

  final VoidCallback onOpenSearch;
  final VoidCallback onSync;

  String _firstName(AppUser? user, String fallback) {
    final name = user?.name?.trim() ?? '';
    if (name.isNotEmpty) return name.split(RegExp(r'\s+')).first;
    final email = user?.email.trim() ?? '';
    if (email.contains('@')) return email.split('@').first;
    return fallback;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<AppController>();
    final l = context.l;
    final nc = context.nc;
    final textTheme = Theme.of(context).textTheme;
    final displayName = _firstName(c.user, l.appName);

    // The moodboard header is clean, so only surface sync state when
    // something needs attention (offline, syncing, failed or pending).
    String? statusText;
    IconData statusIcon = PhosphorIconsRegular.cloudCheck;
    Color statusColor = nc.muted;
    if (!c.online) {
      statusText = l.offlineBanner;
      statusIcon = PhosphorIconsRegular.cloudSlash;
    } else if (c.syncing) {
      statusText = l.syncing;
      statusIcon = PhosphorIconsRegular.arrowsClockwise;
    } else if (c.lastSyncFailed) {
      statusText = l.syncFailed;
      statusIcon = PhosphorIconsRegular.cloudSlash;
      statusColor = nc.danger;
    } else if (c.pendingChanges > 0) {
      statusText = l.pendingChanges(c.pendingChanges);
      statusIcon = PhosphorIconsRegular.cloudArrowUp;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                color: nc.surface,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: nc.shadow,
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: UserAvatar(user: c.user, size: 44),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                l.homeGreeting(displayName),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.titleLarge?.copyWith(
                  color: nc.ink,
                  fontWeight: FontWeight.w800,
                  fontSize: 19,
                  letterSpacing: -0.2,
                ),
              ),
            ),
            const SizedBox(width: 8),
            CircleIconButton(
              icon: PhosphorIconsRegular.magnifyingGlass,
              tooltip: l.searchHint,
              onTap: onOpenSearch,
            ),
          ],
        ),
        if (statusText != null) ...[
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerLeft,
            child: Semantics(
              button: true,
              label: l.syncCloudTooltip,
              child: InkWell(
                onTap: onSync,
                borderRadius: BorderRadius.circular(kPillRadius),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 36),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: nc.surface,
                    borderRadius: BorderRadius.circular(kPillRadius),
                    border: Border.all(color: nc.border),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (c.syncing)
                        SizedBox(
                          width: 13,
                          height: 13,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: nc.muted,
                          ),
                        )
                      else
                        Icon(statusIcon, size: 15, color: statusColor),
                      const SizedBox(width: 7),
                      Flexible(
                        child: Text(
                          statusText,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.labelSmall?.copyWith(
                            color: statusColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Announces a newer release on Home and lets the user download and install
/// it without leaving the app.
class _UpdateBanner extends StatelessWidget {
  const _UpdateBanner();

  @override
  Widget build(BuildContext context) {
    final c = context.watch<AppController>();
    final l = context.l;
    final nc = context.nc;
    final info = c.updateInfo;
    if (info == null || !c.updateBannerVisible) return const SizedBox.shrink();
    final textTheme = Theme.of(context).textTheme;
    final ready = c.updateReadyPath != null && !c.updateDownloading;
    final waitingPermission = ready && c.updateWaitingPermission;
    final progress = c.updateProgress;
    final percent = progress == null ? null : (progress * 100).round();
    final downloadFailed = c.updateError == AppController.updateErrorDownload;
    final installFailed = c.updateError == AppController.updateErrorInstall;

    final String actionLabel;
    final IconData actionIcon;
    final VoidCallback? action;
    if (c.updateDownloading) {
      actionLabel = percent == null
          ? l.updateDownloading
          : l.updateDownloadingPercent(percent);
      actionIcon = PhosphorIconsRegular.downloadSimple;
      action = null;
    } else if (waitingPermission) {
      actionLabel = l.updateOpenSettings;
      actionIcon = PhosphorIconsRegular.gearSix;
      action = () => c.installUpdate();
    } else if (ready) {
      actionLabel = installFailed ? l.updateRetry : l.updateInstall;
      actionIcon = installFailed
          ? PhosphorIconsRegular.arrowClockwise
          : PhosphorIconsRegular.checkCircle;
      action = () => c.installUpdate();
    } else {
      actionLabel = downloadFailed ? l.updateRetry : l.updateDownload;
      actionIcon = downloadFailed
          ? PhosphorIconsRegular.arrowClockwise
          : PhosphorIconsRegular.downloadSimple;
      action = () => c.downloadUpdate();
    }

    final String body;
    if (waitingPermission) {
      body = l.updatePermissionBody;
    } else if (ready) {
      body = l.updateReadyBody;
    } else {
      body = l.updateAvailableBody(info.versionName);
    }
    final errorText = downloadFailed
        ? l.updateDownloadFailed
        : (installFailed ? l.updateInstallFailed : null);

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 8, 14),
      decoration: BoxDecoration(
        color: nc.blueSoft,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: nc.blue.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: nc.blue,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(
                  ready
                      ? PhosphorIconsRegular.checkCircle
                      : PhosphorIconsRegular.arrowCircleDown,
                  size: 20,
                  color: nc.onBlue,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      ready ? l.updateReadyTitle : l.updateAvailableTitle,
                      style: textTheme.titleSmall?.copyWith(
                        color: nc.ink,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      body,
                      style: textTheme.bodySmall?.copyWith(
                        color: nc.muted,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () => c.dismissUpdateBanner(),
                tooltip: l.updateDismiss,
                visualDensity: VisualDensity.compact,
                constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
                icon: Icon(PhosphorIconsRegular.x, size: 18, color: nc.muted),
              ),
            ],
          ),
          if (c.updateDownloading) ...[
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(kPillRadius),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 6,
                color: nc.blue,
                backgroundColor: nc.surface,
              ),
            ),
          ],
          if (errorText != null) ...[
            const SizedBox(height: 8),
            Text(
              errorText,
              style: textTheme.bodySmall?.copyWith(
                color: nc.danger,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: FilledButton.icon(
              onPressed: action,
              icon: Icon(actionIcon, size: 18),
              label: Text(
                actionLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, this.trailing});

  final String title;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    final nc = context.nc;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: nc.ink,
              fontWeight: FontWeight.w800,
              fontSize: 19,
              letterSpacing: -0.2,
            ),
          ),
        ),
        if (trailing != null)
          Text(
            trailing!,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: nc.muted,
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
          ),
      ],
    );
  }
}

/// Horizontal row of blue folder illustrations with names underneath, plus
/// an outlined "New folder" tile at the end.
class _FolderRow extends StatelessWidget {
  const _FolderRow({required this.onNewFolder});

  final VoidCallback onNewFolder;

  static const _itemWidth = 104.0;

  @override
  Widget build(BuildContext context) {
    final c = context.watch<AppController>();
    final folders = c.folders;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final folder in folders) ...[
            _FolderTile(
              folder: folder,
              count: c.activeNoteCountInFolder(folder.id),
              width: _itemWidth,
              onTap: () => openFolderScreen(context, folder.id),
              onLongPress: () => showFolderEditorSheet(context, folder: folder),
            ),
            const SizedBox(width: 12),
          ],
          _NewFolderTile(width: _itemWidth, onTap: onNewFolder),
        ],
      ),
    );
  }
}

class _FolderTile extends StatelessWidget {
  const _FolderTile({
    required this.folder,
    required this.count,
    required this.width,
    required this.onTap,
    required this.onLongPress,
  });

  final FolderModel folder;
  final int count;
  final double width;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final nc = context.nc;
    final textTheme = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      label: '${folder.name}, ${l.notesCount(count)}',
      child: SizedBox(
        width: width,
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            onLongPress: onLongPress,
            child: Padding(
              padding: const EdgeInsets.only(top: 4, bottom: 6),
              child: Column(
                children: [
                  ExcludeSemantics(
                    child: FolderArt(
                      colorKey: folder.color,
                      width: 96,
                      height: 76,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    folder.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: textTheme.labelLarge?.copyWith(
                      color: nc.ink,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    l.notesCount(count),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: textTheme.labelSmall?.copyWith(
                      color: nc.muted,
                      fontWeight: FontWeight.w600,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NewFolderTile extends StatelessWidget {
  const _NewFolderTile({required this.width, required this.onTap});

  final double width;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final nc = context.nc;
    return Tooltip(
      message: l.newFolder,
      child: Semantics(
        button: true,
        label: l.newFolder,
        child: SizedBox(
          width: width,
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(20),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.only(top: 4, bottom: 6),
                child: Column(
                  children: [
                    Container(
                      width: 96,
                      height: 76,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: nc.blueSoft.withValues(
                          alpha: context.isDark ? 0.55 : 0.6,
                        ),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: nc.blue,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          PhosphorIconsRegular.plus,
                          size: 20,
                          color: nc.onBlue,
                        ),
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      l.newFolder,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: nc.muted,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      ' ',
                      style: Theme.of(context).textTheme.labelSmall
                          ?.copyWith(fontSize: 11),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Lime "Today" card with the date, an expand arrow and the checklist items
/// of the most recently edited standalone checklist note.
///
/// Ticking an item off never deletes it: the row sinks away and the item is
/// simply counted as completed. Completed items stay hidden until the arrow
/// (or the "All done" row) is tapped, which reveals every completed item;
/// tapping a revealed item puts it back into the open list.
class _TodayCard extends StatefulWidget {
  const _TodayCard({required this.onNewNote});

  final VoidCallback onNewNote;

  @override
  State<_TodayCard> createState() => _TodayCardState();
}

class _TodayCardState extends State<_TodayCard> {
  static const _maxOpenRows = 3;
  static const _sinkDuration = Duration(milliseconds: 260);

  /// Whether completed items are currently revealed.
  bool _showCompleted = false;

  /// Items that were just ticked off and are still playing their exit
  /// animation (sliding down, fading out and collapsing their row).
  final List<String> _sinking = <String>[];

  void _toggleCompleted() {
    setState(() => _showCompleted = !_showCompleted);
  }

  void _sinkItem(String itemId) {
    if (!_sinking.contains(itemId)) {
      setState(() => _sinking.add(itemId));
    }
  }

  void _dropSinking(String itemId) {
    if (!_sinking.contains(itemId)) return;
    setState(() => _sinking.remove(itemId));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<AppController>();
    final l = context.l;
    final nc = context.nc;
    final locale = Localizations.localeOf(context);
    final ink = nc.onLime;

    // The Today card is for standalone to-dos only: folder notes keep their
    // checklists inside their folder and never feed this card.
    final focus = c.todayFocusNote;
    final allItems = focus == null
        ? const <ChecklistItemModel>[]
        : c
              .checklistFor(focus.id)
              .where((item) => item.text.trim().isNotEmpty)
              .toList();
    final open = allItems.where((item) => !item.checked).toList();
    final done = allItems.where((item) => item.checked).toList();

    // Forget exit animations for items that were deleted or removed from the
    // checklist while their row was still sliding away.
    _sinking.removeWhere((id) => !allItems.any((item) => item.id == id));
    if (_showCompleted && done.isEmpty) _showCompleted = false;
    final showCompleted = _showCompleted && done.isNotEmpty;
    final hasCompleted = done.isNotEmpty;

    final openRows = open
        .where((item) => !_sinking.contains(item.id))
        .take(_maxOpenRows)
        .toList();
    final sinkingItems = <ChecklistItemModel>[
      for (final id in _sinking)
        for (final item in allItems)
          if (item.id == id) item,
    ];

    final dateText = DateFormat(
      'd MMMM EEEE',
      intlLocaleCode(locale),
    ).format(DateTime.now()).toUpperCase();
    final onHeaderTap = focus == null
        ? widget.onNewNote
        : () => openNoteEditor(context, focus.id);

    final rows = <Widget>[];
    if (focus == null) {
      rows.add(
        _TodayRow(icon: PhosphorIconsRegular.check, label: l.todayEmptyHint),
      );
    } else if (allItems.isEmpty) {
      rows.add(
        _TodayRow(
          icon: PhosphorIconsRegular.plus,
          label: l.addChecklistItem,
          onTap: () async {
            final noteId = focus.id;
            await c.addChecklistItem(noteId);
            if (!context.mounted) return;
            await openNoteEditor(context, noteId);
          },
        ),
      );
    } else if (showCompleted) {
      // Every completed item, still stored, revealed by the arrow.
      for (final item in done) {
        rows.add(
          _TodayChecklistRow(
            key: ValueKey('today_done_${item.id}'),
            item: item,
            onTap: () => c.updateChecklistItem(item.id, checked: false),
          ),
        );
      }
    } else if (openRows.isEmpty && sinkingItems.isEmpty) {
      // Everything is ticked off: the items stay stored and the card points
      // at the arrow that reveals them.
      rows.add(
        _TodayRow(
          icon: PhosphorIconsRegular.check,
          label: l.todayAllDone,
          onTap: hasCompleted ? _toggleCompleted : null,
        ),
      );
    } else {
      for (final item in openRows) {
        rows.add(
          _TodayChecklistRow(
            key: ValueKey('today_open_${item.id}'),
            item: item,
            onTap: () {
              _sinkItem(item.id);
              c.updateChecklistItem(item.id, checked: true);
            },
          ),
        );
      }
      for (final item in sinkingItems) {
        rows.add(
          _SinkAway(
            key: ValueKey('today_sink_${item.id}'),
            duration: _sinkDuration,
            onEnd: () => _dropSinking(item.id),
            child: _TodayChecklistRow(item: item, checkedOverride: true),
          ),
        );
      }
    }

    final title = showCompleted ? l.todayCompletedTitle : l.todayTitle;
    final headerLabel = showCompleted
        ? l.todayHideCompleted
        : hasCompleted
        ? '${l.todayShowCompleted}, ${l.todayCompletedCount(done.length)}'
        : focus == null
        ? l.createFirstNote
        : l.edit;
    final arrowLabel = hasCompleted
        ? (showCompleted ? l.todayHideCompleted : l.todayShowCompleted)
        : focus == null
        ? l.createFirstNote
        : l.edit;
    final arrowIcon = hasCompleted
        ? (showCompleted
              ? PhosphorIconsBold.caretUp
              : PhosphorIconsBold.caretDown)
        : PhosphorIconsRegular.arrowUpRight;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 14, 16),
      decoration: BoxDecoration(
        color: nc.lime,
        borderRadius: BorderRadius.circular(26),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Semantics(
                  button: true,
                  label: headerLabel,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: onHeaderTap,
                    child: Padding(
                      padding: const EdgeInsets.only(
                        left: 2,
                        top: 2,
                        bottom: 4,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            dateText,
                            style: Theme.of(context).textTheme.labelSmall
                                ?.copyWith(
                                  color: ink.withValues(alpha: 0.66),
                                  fontWeight: FontWeight.w700,
                                  fontSize: 10.5,
                                  letterSpacing: 0.7,
                                ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            title,
                            style: Theme.of(context).textTheme.headlineSmall
                                ?.copyWith(
                                  color: ink,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 23,
                                  letterSpacing: -0.4,
                                ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Tooltip(
                message: arrowLabel,
                child: Semantics(
                  button: true,
                  label: arrowLabel,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Material(
                        color: Colors.white,
                        shape: const CircleBorder(),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: hasCompleted ? _toggleCompleted : onHeaderTap,
                          child: SizedBox(
                            width: 46,
                            height: 46,
                            child: Icon(arrowIcon, size: 22, color: ink),
                          ),
                        ),
                      ),
                      if (hasCompleted)
                        Positioned(
                          top: -3,
                          right: -3,
                          child: ExcludeSemantics(
                            child: Container(
                              constraints: const BoxConstraints(
                                minWidth: 21,
                                minHeight: 21,
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 5,
                              ),
                              alignment: Alignment.center,
                              decoration: const BoxDecoration(
                                color: Color(0xFF141B34),
                                shape: BoxShape.circle,
                              ),
                              child: Text(
                                '${done.length}',
                                style: Theme.of(context).textTheme.labelSmall
                                    ?.copyWith(
                                      color: nc.lime,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 10.5,
                                      height: 1.1,
                                    ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          AnimatedSize(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < rows.length; i++) ...[
                  if (i > 0) const SizedBox(height: 8),
                  rows[i],
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Slides a freshly ticked checklist row down, fades it out and collapses
/// its space, then reports [onEnd] so the card can forget it.
class _SinkAway extends StatelessWidget {
  const _SinkAway({
    super.key,
    required this.child,
    required this.duration,
    required this.onEnd,
  });

  final Widget child;
  final Duration duration;
  final VoidCallback onEnd;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: duration,
      curve: Curves.easeInCubic,
      onEnd: onEnd,
      builder: (context, t, animatedChild) {
        return ClipRect(
          child: Align(
            alignment: Alignment.topCenter,
            heightFactor: (1 - t).clamp(0.0, 1.0),
            child: Opacity(
              opacity: (1 - t).clamp(0.0, 1.0),
              child: Transform.translate(
                offset: Offset(0, 14 * t),
                child: animatedChild,
              ),
            ),
          ),
        );
      },
      child: child,
    );
  }
}

class _TodayChecklistRow extends StatelessWidget {
  const _TodayChecklistRow({
    super.key,
    required this.item,
    this.checkedOverride,
    this.onTap,
  });

  final ChecklistItemModel item;

  /// Forces the displayed state while a row plays its exit animation, before
  /// the controller has finished storing the new checked value.
  final bool? checkedOverride;
  final VoidCallback? onTap;

  static const _ink = Color(0xFF141B34);
  static const _lime = Color(0xFFC6F16D);
  static const _doneText = Color(0xFF56637D);
  static const _line = Color(0xFFC3CFE4);

  @override
  Widget build(BuildContext context) {
    final c = context.read<AppController>();
    final checked = checkedOverride ?? item.checked;
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap:
            onTap ??
            () => c.updateChecklistItem(item.id, checked: !item.checked),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 50),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            child: Row(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: checked ? _ink : Colors.white,
                    border: Border.all(
                      color: checked ? _ink : _line,
                      width: 1.6,
                    ),
                  ),
                  child: checked
                      ? const Icon(
                          PhosphorIconsRegular.check,
                          size: 16,
                          color: _lime,
                        )
                      : null,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    item.text.trim(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: checked ? _doneText : _ink,
                      fontWeight: FontWeight.w600,
                      fontSize: 14.5,
                      decoration: checked ? TextDecoration.lineThrough : null,
                      decorationColor: _doneText,
                    ),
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

class _TodayRow extends StatelessWidget {
  const _TodayRow({required this.icon, required this.label, this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  static const _ink = Color(0xFF141B34);
  static const _muted = Color(0xFF56637D);
  static const _line = Color(0xFFC3CFE4);

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 50),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            child: Row(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: _line, width: 1.6),
                  ),
                  child: Icon(
                    icon,
                    size: 15,
                    color: onTap == null ? _muted : _ink,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: onTap == null ? _muted : _ink,
                      fontWeight: FontWeight.w600,
                      fontSize: 14.5,
                    ),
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

class _EmptyNotes extends StatelessWidget {
  const _EmptyNotes({required this.onCreate});

  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final nc = context.nc;
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(22, 26, 22, 22),
      decoration: BoxDecoration(
        color: nc.surface,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: nc.blueSoft,
              borderRadius: BorderRadius.circular(22),
            ),
            child: Icon(
              PhosphorIconsRegular.notePencil,
              size: 30,
              color: nc.blue,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            l.homeEmptyTitle,
            textAlign: TextAlign.center,
            style: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          Text(
            l.homeEmptyBody,
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium?.copyWith(color: nc.muted, height: 1.5),
          ),
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: onCreate,
            icon: const Icon(PhosphorIconsRegular.plus, size: 18),
            label: Text(l.newNote),
          ),
        ],
      ),
    );
  }
}

/// Round avatar with the Google photo or initials as a fallback.
class UserAvatar extends StatelessWidget {
  const UserAvatar({super.key, required this.user, this.size = 44});

  final AppUser? user;
  final double size;

  String get _initials {
    final name = user?.name?.trim() ?? '';
    final source = name.isNotEmpty ? name : (user?.email ?? '');
    final parts = source
        .split(RegExp(r'[\s.@_-]+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'N';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts[0].substring(0, 1) + parts[1].substring(0, 1)).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final nc = context.nc;
    final url = user?.photoUrl;
    final fallback = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: nc.blue, shape: BoxShape.circle),
      child: Text(
        _initials,
        style: Theme.of(context).textTheme.titleMedium
            ?.copyWith(color: nc.onBlue, fontWeight: FontWeight.w800),
      ),
    );
    if (url == null || url.isEmpty) return fallback;
    return ClipOval(
      child: Image.network(
        url,
        width: size,
        height: size,
        fit: BoxFit.cover,
        loadingBuilder: (context, child, progress) =>
            progress == null ? child : fallback,
        errorBuilder: (_, _, _) => fallback,
      ),
    );
  }
}
