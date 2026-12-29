import 'package:flutter/material.dart';
import 'package:phosphor_glyphs/phosphor_glyphs.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../data/app_controller.dart';
import '../routes.dart';
import '../widgets/common.dart';
import 'home_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _connectCalendar(BuildContext context) async {
    final c = context.read<AppController>();
    final l = context.l;
    final ok = await c.connectCalendar();
    if (!context.mounted) return;
    showAppToast(
      context,
      ok ? l.calendarEnabledToast : l.calendarConnectFailed,
      danger: !ok,
    );
  }

  Future<void> _disableCalendar(BuildContext context) async {
    final c = context.read<AppController>();
    final l = context.l;
    final confirmed = await showConfirmDialog(
      context,
      title: l.calendarDisableTitle,
      message: l.calendarDisableBody,
      confirmLabel: l.calendarDisable,
      destructive: true,
    );
    if (!confirmed) return;
    final ok = await c.disableCalendar();
    if (!context.mounted) return;
    showAppToast(
      context,
      ok ? l.calendarDisabledToast : l.calendarConnectFailed,
      danger: !ok,
    );
  }

  Future<void> _syncNow(BuildContext context) async {
    final c = context.read<AppController>();
    final l = context.l;
    final ok = await c.syncNow();
    if (!context.mounted) return;
    showAppToast(
      context,
      ok ? l.syncDone : (c.online ? l.syncFailed : l.offlineBanner),
      danger: !ok,
    );
  }

  Future<void> _signOut(BuildContext context) async {
    final c = context.read<AppController>();
    final l = context.l;
    final confirmed = await showConfirmDialog(
      context,
      title: l.signOutTitle,
      message: l.signOutBody,
      confirmLabel: l.signOut,
      destructive: true,
    );
    if (!confirmed) return;
    await c.signOut();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<AppController>();
    final l = context.l;
    final nc = context.nc;
    final locale = Localizations.localeOf(context);
    final user = c.user;

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 150),
        children: [
          Text(
            l.settingsTitle,
            style: Theme.of(context).textTheme.headlineLarge,
          ),
          const SizedBox(height: 18),

          // --- Account -------------------------------------------------------
          _SectionCard(
            title: l.accountSection,
            child: Row(
              children: [
                UserAvatar(user: user, size: 54),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        (user?.name?.trim().isNotEmpty ?? false)
                            ? user!.name!.trim()
                            : c.userFirstName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        user?.email ?? '',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall
                            ?.copyWith(color: nc.muted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // --- Sync ----------------------------------------------------------
          _SectionCard(
            title: l.syncSection,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    IconBadge(
                      icon: c.online
                          ? (c.lastSyncFailed
                                ? PhosphorIconsRegular.cloudSlash
                                : PhosphorIconsRegular.cloudCheck)
                          : PhosphorIconsRegular.cloudSlash,
                      color: c.lastSyncFailed ? nc.dangerSoft : nc.surfaceAlt,
                      iconColor: c.lastSyncFailed ? nc.danger : nc.ink,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            c.syncing
                                ? l.syncing
                                : l.pendingChanges(c.pendingChanges),
                            style: Theme.of(context).textTheme.titleSmall
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            c.lastSyncedAt == null
                                ? l.neverSynced
                                : l.lastSynced(
                                    formatDateTime(c.lastSyncedAt!, locale),
                                  ),
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(color: nc.muted),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (!c.online) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: nc.surfaceAlt,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          PhosphorIconsRegular.info,
                          size: 16,
                          color: nc.muted,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            l.offlineBanner,
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(color: nc.muted, height: 1.45),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                OutlinedButton.icon(
                  onPressed: c.syncing ? null : () => _syncNow(context),
                  icon: c.syncing
                      ? SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: nc.muted,
                          ),
                        )
                      : const Icon(
                          PhosphorIconsRegular.arrowsClockwise,
                          size: 18,
                        ),
                  label: Text(c.syncing ? l.syncing : l.syncNow),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // --- App updates ---------------------------------------------------
          // A single boxed button that opens the dedicated update page.
          const _UpdateTile(),
          const SizedBox(height: 14),

          // --- Google Calendar ----------------------------------------------
          _CalendarCard(
            onConnect: () => _connectCalendar(context),
            onDisable: () => _disableCalendar(context),
          ),
          const SizedBox(height: 14),

          // --- Appearance ------------------------------------------------------
          _SectionCard(
            title: l.appearanceSection,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _ThemeOption(
                        icon: PhosphorIconsRegular.monitor,
                        label: l.themeSystem,
                        selected: c.themeMode == ThemeMode.system,
                        onTap: () => c.setThemeMode(ThemeMode.system),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _ThemeOption(
                        icon: PhosphorIconsRegular.sun,
                        label: l.themeLight,
                        selected: c.themeMode == ThemeMode.light,
                        onTap: () => c.setThemeMode(ThemeMode.light),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _ThemeOption(
                        icon: PhosphorIconsRegular.moon,
                        label: l.themeDark,
                        selected: c.themeMode == ThemeMode.dark,
                        onTap: () => c.setThemeMode(ThemeMode.dark),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Icon(PhosphorIconsRegular.globe, size: 18, color: nc.muted),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        l.languageLabel,
                        style: Theme.of(context).textTheme.titleSmall
                            ?.copyWith(fontWeight: FontWeight.w600),
                      ),
                    ),
                    Flexible(
                      flex: 2,
                      child: Text(
                        l.languageSystemValue,
                        textAlign: TextAlign.end,
                        style: Theme.of(context).textTheme.bodySmall
                            ?.copyWith(color: nc.muted),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // --- Manage ----------------------------------------------------------
          _SectionCard(
            title: l.manageSection,
            padded: false,
            child: Column(
              children: [
                _ManageTile(
                  icon: PhosphorIconsRegular.tag,
                  title: l.labelsTitle,
                  subtitle: l.labelsCount(c.labels.length),
                  onTap: () => openLabelsScreen(context),
                ),
                const Divider(height: 1, indent: 64),
                _ManageTile(
                  icon: PhosphorIconsRegular.archive,
                  title: l.archiveTitle,
                  subtitle: l.archiveSubtitle,
                  trailing: c.archivedNotes.isEmpty
                      ? null
                      : '${c.archivedNotes.length}',
                  onTap: () => openArchiveScreen(context),
                ),
                const Divider(height: 1, indent: 64),
                _ManageTile(
                  icon: PhosphorIconsRegular.trash,
                  title: l.trashTitle,
                  subtitle: l.trashSubtitle,
                  trailing: c.trashedNotes.isEmpty
                      ? null
                      : '${c.trashedNotes.length}',
                  onTap: () => openTrashScreen(context),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // --- About -----------------------------------------------------------
          _SectionCard(
            title: l.aboutSection,
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: nc.lime,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    PhosphorIconsRegular.notePencil,
                    size: 21,
                    color: nc.onLime,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l.appName,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        c.appVersion.isEmpty ? '' : l.appVersion(c.appVersion),
                        style: Theme.of(context).textTheme.bodySmall
                            ?.copyWith(color: nc.muted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          OutlinedButton.icon(
            onPressed: () => _signOut(context),
            style: OutlinedButton.styleFrom(
              foregroundColor: nc.danger,
              side: BorderSide(color: nc.danger.withValues(alpha: 0.4)),
            ),
            icon: const Icon(PhosphorIconsRegular.signOut, size: 18),
            label: Text(l.signOut),
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.child,
    this.padded = true,
  });

  final String title;
  final Widget child;
  final bool padded;

  @override
  Widget build(BuildContext context) {
    final nc = context.nc;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 6, bottom: 8),
          child: Text(
            title,
            style: Theme.of(context).textTheme.labelMedium
                ?.copyWith(color: nc.muted),
          ),
        ),
        Container(
          width: double.infinity,
          padding: padded ? const EdgeInsets.all(16) : EdgeInsets.zero,
          decoration: BoxDecoration(
            color: nc.surface,
            borderRadius: BorderRadius.circular(kCardRadius),
            border: Border.all(color: nc.border),
          ),
          clipBehavior: padded ? Clip.none : Clip.antiAlias,
          child: child,
        ),
      ],
    );
  }
}

class _ThemeOption extends StatelessWidget {
  const _ThemeOption({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final nc = context.nc;
    return Material(
      color: selected ? nc.lime : nc.surfaceAlt,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 52),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 20, color: selected ? nc.onLime : nc.ink),
                const SizedBox(height: 4),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: selected ? nc.onLime : nc.ink,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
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

class _ManageTile extends StatelessWidget {
  const _ManageTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    final nc = context.nc;
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 60),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            children: [
              IconBadge(icon: icon, size: 38, radius: 12, color: nc.surfaceAlt),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: Theme.of(context).textTheme.titleSmall
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(color: nc.muted),
                    ),
                  ],
                ),
              ),
              if (trailing != null)
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: Text(
                    trailing!,
                    style: Theme.of(context).textTheme.labelMedium
                        ?.copyWith(color: nc.muted),
                  ),
                ),
              Icon(PhosphorIconsRegular.caretRight, size: 16, color: nc.muted),
            ],
          ),
        ),
      ),
    );
  }
}

class _CalendarCard extends StatelessWidget {
  const _CalendarCard({required this.onConnect, required this.onDisable});

  final VoidCallback onConnect;
  final VoidCallback onDisable;

  @override
  Widget build(BuildContext context) {
    final c = context.watch<AppController>();
    final l = context.l;
    final nc = context.nc;
    final enabled = c.calendarEnabled;
    final needsAuth = c.calendarNeedsAuth;
    final canUse = c.calendar != null;

    final String status;
    Color statusBg;
    Color statusFg;
    if (!enabled) {
      status = l.calendarNotConnected;
      statusBg = nc.surfaceAlt;
      statusFg = nc.muted;
    } else if (needsAuth) {
      status = l.calendarNeedsAuth;
      statusBg = nc.dangerSoft;
      statusFg = nc.danger;
    } else if (c.calendarBusy) {
      status = l.calendarSyncing;
      statusBg = nc.lime.withValues(alpha: 0.4);
      statusFg = nc.ink;
    } else {
      status = l.calendarConnected;
      statusBg = nc.lime;
      statusFg = nc.onLime;
    }

    final String helper;
    if (enabled && needsAuth) {
      helper = l.googleCalendarBannerReauth;
    } else if (enabled && c.pendingCalendar > 0) {
      helper = l.calendarPending(c.pendingCalendar);
    } else if (enabled) {
      helper = l.calendarAllSynced;
    } else {
      helper = l.calendarDesc;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 0),
        Padding(
          padding: const EdgeInsets.only(left: 6, bottom: 8),
          child: Text(
            l.calendarSection,
            style: Theme.of(context).textTheme.labelMedium
                ?.copyWith(color: nc.muted),
          ),
        ),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: nc.surface,
            borderRadius: BorderRadius.circular(kCardRadius),
            border: Border.all(color: nc.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  IconBadge(
                    icon: PhosphorIconsRegular.calendarBlank,
                    color: enabled ? nc.lime : nc.surfaceAlt,
                    iconColor: enabled ? nc.onLime : nc.ink,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      l.calendarSection,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: statusBg,
                      borderRadius: BorderRadius.circular(kPillRadius),
                    ),
                    child: Text(
                      status,
                      style: Theme.of(context).textTheme.labelSmall
                          ?.copyWith(color: statusFg),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                helper,
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: nc.muted, height: 1.5),
              ),
              if (canUse) ...[
                const SizedBox(height: 14),
                if (!enabled)
                  FilledButton.icon(
                    onPressed: c.calendarBusy ? null : onConnect,
                    icon: const Icon(
                      PhosphorIconsRegular.calendarPlus,
                      size: 18,
                    ),
                    label: Text(l.calendarConnect),
                  )
                else ...[
                  if (needsAuth)
                    FilledButton.icon(
                      onPressed: c.calendarBusy ? null : onConnect,
                      icon: const Icon(
                        PhosphorIconsRegular.arrowClockwise,
                        size: 18,
                      ),
                      label: Text(l.calendarReconnect),
                    ),
                  if (needsAuth) const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: c.calendarBusy ? null : onDisable,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: nc.danger,
                      side: BorderSide(color: nc.danger.withValues(alpha: 0.4)),
                    ),
                    icon: c.calendarBusy
                        ? SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: nc.danger,
                            ),
                          )
                        : const Icon(
                            PhosphorIconsRegular.calendarBlank,
                            size: 18,
                          ),
                    label: Text(l.calendarDisable),
                  ),
                ],
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// Boxed "App updates" button in Settings. Shows the live update status at a
/// glance and opens the dedicated update page when tapped.
class _UpdateTile extends StatelessWidget {
  const _UpdateTile();

  @override
  Widget build(BuildContext context) {
    final c = context.watch<AppController>();
    final l = context.l;
    final nc = context.nc;
    final locale = Localizations.localeOf(context);
    final textTheme = Theme.of(context).textTheme;
    final info = c.updateInfo;
    final ready =
        info != null && c.updateReadyPath != null && !c.updateDownloading;
    final waitingPermission = ready && c.updateWaitingPermission;
    final checkFailed =
        info == null &&
        !c.updateChecking &&
        (c.updateError == AppController.updateErrorCheck ||
            c.updateCheckFailed);
    final progress = c.updateProgress;
    final percent = progress == null
        ? 0
        : (progress * 100).floor().clamp(0, 100);

    final String subtitle;
    if (c.updateDownloading) {
      subtitle = l.updateDownloadingPercent(percent);
    } else if (ready) {
      subtitle = waitingPermission ? l.updateTilePermission : l.updateTileReady;
    } else if (info != null) {
      final size = formatByteSize(info.sizeBytes, locale);
      subtitle = l.updateTileAvailable(
        info.versionName,
        size.isEmpty ? l.updateSizeUnknown : size,
      );
    } else if (c.updateChecking) {
      subtitle = l.updateChecking;
    } else if (checkFailed) {
      subtitle = l.updateTileError;
    } else if (c.updateUpToDate) {
      subtitle = l.updateTileUpToDate;
    } else {
      subtitle = l.updateTileIdle;
    }

    final Color badgeColor;
    final Color badgeIconColor;
    final IconData badgeIcon;
    if (ready) {
      badgeColor = nc.lime;
      badgeIconColor = nc.onLime;
      badgeIcon = PhosphorIconsRegular.checkCircle;
    } else if (c.updateDownloading) {
      badgeColor = nc.blueSoft;
      badgeIconColor = nc.ink;
      badgeIcon = PhosphorIconsRegular.downloadSimple;
    } else {
      badgeColor = nc.blue;
      badgeIconColor = nc.onBlue;
      badgeIcon = PhosphorIconsRegular.arrowCircleDown;
    }

    return Material(
      color: nc.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(kCardRadius),
        side: BorderSide(color: nc.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => openUpdateScreen(context),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              IconBadge(
                icon: badgeIcon,
                color: badgeColor,
                iconColor: badgeIconColor,
                size: 48,
                radius: 16,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l.updatesSection,
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodySmall?.copyWith(
                        color: info != null ? nc.ink : nc.muted,
                        fontWeight: FontWeight.w500,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              if (info != null) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: ready ? nc.lime : nc.blueSoft,
                    borderRadius: BorderRadius.circular(kPillRadius),
                  ),
                  child: Text(
                    info.versionName,
                    style: textTheme.labelSmall?.copyWith(
                      color: ready ? nc.onLime : nc.ink,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
              const SizedBox(width: 6),
              Icon(PhosphorIconsRegular.caretRight, size: 18, color: nc.muted),
            ],
          ),
        ),
      ),
    );
  }
}
