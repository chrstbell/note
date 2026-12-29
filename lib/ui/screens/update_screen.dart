import 'dart:async';

import 'package:flutter/material.dart';
import 'package:phosphor_glyphs/phosphor_glyphs.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../data/app_controller.dart';
import '../../services/update_service.dart';
import '../widgets/common.dart';

/// Dedicated update page: shows the installed and latest version, the APK
/// size, release notes, and a progress bar that fills as the update downloads.
class UpdateScreen extends StatefulWidget {
  const UpdateScreen({super.key});

  @override
  State<UpdateScreen> createState() => _UpdateScreenState();
}

class _UpdateScreenState extends State<UpdateScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final c = context.read<AppController>();
      // Refresh whenever nothing is pending locally, so a release published
      // while the app was closed shows up as soon as the page opens.
      if (!c.updateDownloading && !c.updateChecking && c.updateInfo == null) {
        unawaited(c.checkForUpdates(manual: true));
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<AppController>();
    final l = context.l;
    final info = c.updateInfo;

    final ready =
        info != null && c.updateReadyPath != null && !c.updateDownloading;
    final waitingPermission = ready && c.updateWaitingPermission;
    final progress = c.updateProgress;
    final downloadFailed =
        info != null && c.updateError == AppController.updateErrorDownload;
    final installFailed =
        info != null && c.updateError == AppController.updateErrorInstall;
    final checkFailed =
        info == null &&
        !c.updateChecking &&
        (c.updateError == AppController.updateErrorCheck ||
            c.updateCheckFailed);
    final upToDate =
        info == null && c.updateUpToDate && !checkFailed && !c.updateChecking;

    final String headline;
    if (info != null) {
      if (c.updateDownloading) {
        headline = l.updatePageDownloadingTitle;
      } else if (ready) {
        headline = l.updateReadyTitle;
      } else {
        headline = l.updateAvailableTitle;
      }
    } else if (c.updateChecking) {
      headline = l.updateChecking;
    } else if (checkFailed) {
      headline = l.updateTileError;
    } else if (upToDate) {
      headline = l.updateTileUpToDate;
    } else {
      headline = l.updateTileIdle;
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(l.updatesSection),
        leading: IconButton(
          tooltip: l.backTooltip,
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(PhosphorIconsRegular.arrowLeft),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 36),
        children: [
          _HeroCard(
            currentVersion: c.appVersion,
            headline: headline,
            latestVersion: info?.versionName,
            ready: ready,
          ),
          const SizedBox(height: 14),
          _buildStateCard(
            context,
            c,
            info: info,
            ready: ready,
            waitingPermission: waitingPermission,
            upToDate: upToDate,
            checkFailed: checkFailed,
            downloadFailed: downloadFailed,
            installFailed: installFailed,
            progress: progress,
          ),
          if (info != null) ...[
            const SizedBox(height: 14),
            _DetailsCard(info: info, currentVersion: c.appVersion),
          ],
        ],
      ),
    );
  }

  Widget _buildStateCard(
    BuildContext context,
    AppController c, {
    required UpdateInfo? info,
    required bool ready,
    required bool waitingPermission,
    required bool upToDate,
    required bool checkFailed,
    required bool downloadFailed,
    required bool installFailed,
    required double? progress,
  }) {
    final l = context.l;
    final nc = context.nc;
    final textTheme = Theme.of(context).textTheme;
    final locale = Localizations.localeOf(context);

    if (info == null) {
      if (c.updateChecking) {
        return _SurfaceCard(
          child: Row(
            children: [
              SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.6,
                  color: nc.blue,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  l.updateChecking,
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        );
      }
      if (checkFailed) {
        return _SurfaceCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _StateMessage(
                icon: PhosphorIconsRegular.warningCircle,
                background: nc.dangerSoft,
                foreground: nc.danger,
                title: l.updateTileError,
                body: l.updateCheckFailed,
              ),
              const SizedBox(height: 16),
              PrimaryButton(
                label: l.updateRetry,
                icon: PhosphorIconsRegular.arrowClockwise,
                onPressed: () => c.checkForUpdates(manual: true),
              ),
            ],
          ),
        );
      }
      if (upToDate) {
        return _SurfaceCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _StateMessage(
                icon: PhosphorIconsRegular.sealCheck,
                background: nc.lime,
                foreground: nc.onLime,
                title: l.updatePageUpToDateTitle,
                body: l.updatePageUpToDateBody(
                  c.appVersion.isEmpty ? 'Note' : c.appVersion,
                ),
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: c.updateChecking
                    ? null
                    : () => c.checkForUpdates(manual: true),
                icon: const Icon(PhosphorIconsRegular.arrowClockwise, size: 18),
                label: Text(l.updateCheckAgain),
              ),
            ],
          ),
        );
      }
      return _SurfaceCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l.updatePageIntro,
              style: textTheme.bodySmall?.copyWith(
                color: nc.muted,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 16),
            PrimaryButton(
              label: l.updateCheck,
              icon: PhosphorIconsRegular.arrowClockwise,
              onPressed: () => c.checkForUpdates(manual: true),
            ),
          ],
        ),
      );
    }

    final sizeLabel = formatByteSize(info.sizeBytes, locale);
    final shownSize = sizeLabel.isEmpty ? l.updateSizeUnknown : sizeLabel;

    if (c.updateDownloading) {
      final percent = progress == null
          ? null
          : (progress * 100).floor().clamp(0, 100);
      final received = formatByteSize(c.updateReceivedBytes, locale);
      final total = formatByteSize(
        c.updateTotalBytes ?? info.sizeBytes,
        locale,
      );
      return _SurfaceCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  percent == null ? '…' : '$percent%',
                  style: textTheme.displaySmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: nc.ink,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text(
                      l.updateDownloading,
                      textAlign: TextAlign.end,
                      style: textTheme.bodySmall?.copyWith(
                        color: nc.muted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            // The bar eases towards the latest reported progress instead of
            // jumping in big steps, so it fills smoothly as bytes arrive.
            TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0, end: progress ?? 0),
              duration: const Duration(milliseconds: 350),
              curve: Curves.easeOutCubic,
              builder: (context, value, _) => ClipRRect(
                borderRadius: BorderRadius.circular(kPillRadius),
                child: LinearProgressIndicator(
                  value: progress == null ? null : value.clamp(0.0, 1.0),
                  minHeight: 12,
                  color: nc.blue,
                  backgroundColor: nc.surfaceAlt,
                  semanticsLabel: l.updateDownloading,
                  semanticsValue: percent == null ? null : '$percent%',
                ),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Text(
                    received.isEmpty || total.isEmpty
                        ? l.updatePageDownloadingTitle
                        : l.updateProgressReceivedTotal(received, total),
                    style: textTheme.bodySmall?.copyWith(
                      color: nc.muted,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                if (percent != null)
                  Text(
                    '$percent%',
                    style: textTheme.bodySmall?.copyWith(
                      color: nc.ink,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
              ],
            ),
          ],
        ),
      );
    }

    if (ready) {
      return _SurfaceCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _StateMessage(
              icon: installFailed
                  ? PhosphorIconsRegular.warningCircle
                  : PhosphorIconsRegular.checkCircle,
              background: installFailed ? nc.dangerSoft : nc.lime,
              foreground: installFailed ? nc.danger : nc.onLime,
              title: l.updateReadyTitle,
              body: waitingPermission
                  ? l.updatePermissionBody
                  : (installFailed ? l.updateInstallFailed : l.updateReadyBody),
              danger: installFailed,
            ),
            const SizedBox(height: 16),
            PrimaryButton(
              label: waitingPermission
                  ? l.updateOpenSettings
                  : (installFailed ? l.updateRetry : l.updateInstall),
              icon: waitingPermission
                  ? PhosphorIconsRegular.gearSix
                  : (installFailed
                        ? PhosphorIconsRegular.arrowClockwise
                        : PhosphorIconsRegular.checkCircle),
              onPressed: () => c.installUpdate(),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: c.updateChecking
                  ? null
                  : () => c.checkForUpdates(manual: true),
              icon: const Icon(PhosphorIconsRegular.arrowClockwise, size: 18),
              label: Text(l.updateCheckAgain),
            ),
          ],
        ),
      );
    }

    // Available, not downloaded yet.
    return _SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              IconBadge(
                icon: PhosphorIconsRegular.package,
                color: nc.blueSoft,
                iconColor: nc.ink,
                size: 44,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Note ${info.versionName}',
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      shownSize,
                      style: textTheme.bodySmall?.copyWith(
                        color: nc.muted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: nc.blueSoft,
                  borderRadius: BorderRadius.circular(kPillRadius),
                ),
                child: Text(
                  info.versionName,
                  style: textTheme.labelSmall?.copyWith(
                    color: nc.ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            l.updateAvailableBody(info.versionName),
            style: textTheme.bodySmall?.copyWith(color: nc.muted, height: 1.5),
          ),
          if (downloadFailed) ...[
            const SizedBox(height: 10),
            Text(
              l.updateDownloadFailed,
              style: textTheme.bodySmall?.copyWith(
                color: nc.danger,
                fontWeight: FontWeight.w600,
                height: 1.45,
              ),
            ),
          ],
          const SizedBox(height: 16),
          PrimaryButton(
            label: downloadFailed
                ? l.updateRetry
                : l.updateDownloadWithSize(shownSize),
            icon: downloadFailed
                ? PhosphorIconsRegular.arrowClockwise
                : PhosphorIconsRegular.downloadSimple,
            onPressed: () => c.downloadUpdate(),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: c.updateChecking
                ? null
                : () => c.checkForUpdates(manual: true),
            icon: c.updateChecking
                ? SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: nc.muted,
                    ),
                  )
                : const Icon(PhosphorIconsRegular.arrowClockwise, size: 18),
            label: Text(
              c.updateChecking ? l.updateChecking : l.updateCheckAgain,
            ),
          ),
        ],
      ),
    );
  }
}

/// Top identity card with the Note mark, installed version and state.
class _HeroCard extends StatelessWidget {
  const _HeroCard({
    required this.currentVersion,
    required this.headline,
    required this.latestVersion,
    required this.ready,
  });

  final String currentVersion;
  final String headline;
  final String? latestVersion;
  final bool ready;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final nc = context.nc;
    final textTheme = Theme.of(context).textTheme;
    return _SurfaceCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 62,
                height: 62,
                decoration: BoxDecoration(
                  color: nc.lime,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Icon(
                  PhosphorIconsRegular.notePencil,
                  size: 32,
                  color: nc.onLime,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Note', style: textTheme.headlineMedium),
                    const SizedBox(height: 2),
                    Text(
                      currentVersion.isEmpty
                          ? l.updatesSection
                          : l.appVersion(currentVersion),
                      style: textTheme.bodySmall?.copyWith(
                        color: nc.muted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              if (latestVersion != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: ready ? nc.lime : nc.blueSoft,
                    borderRadius: BorderRadius.circular(kPillRadius),
                  ),
                  child: Text(
                    latestVersion!,
                    style: textTheme.labelSmall?.copyWith(
                      color: ready ? nc.onLime : nc.ink,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            headline,
            style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text(
            l.updatePageIntro,
            style: textTheme.bodySmall?.copyWith(color: nc.muted, height: 1.5),
          ),
        ],
      ),
    );
  }
}

/// Version, size, source and release notes for the available update.
class _DetailsCard extends StatelessWidget {
  const _DetailsCard({required this.info, required this.currentVersion});

  final UpdateInfo info;
  final String currentVersion;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final nc = context.nc;
    final textTheme = Theme.of(context).textTheme;
    final locale = Localizations.localeOf(context);
    final size = formatByteSize(info.sizeBytes, locale);
    final notes = info.notes.trim();
    return _SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _DetailRow(
            label: l.updateNewVersionLabel,
            value: info.versionName,
            highlight: true,
          ),
          const SizedBox(height: 10),
          _DetailRow(
            label: l.updateInstalledLabel,
            value: currentVersion.isEmpty ? '—' : currentVersion,
          ),
          const SizedBox(height: 10),
          _DetailRow(
            label: l.updateSizeLabel,
            value: size.isEmpty ? l.updateSizeUnknown : size,
          ),
          const SizedBox(height: 10),
          _DetailRow(label: l.updateSourceLabel, value: l.updateSourceGithub),
          if (notes.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Divider(height: 1, color: nc.border),
            ),
            Text(
              l.updateReleaseNotes,
              style: textTheme.labelMedium?.copyWith(color: nc.muted),
            ),
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: nc.surfaceAlt,
                borderRadius: BorderRadius.circular(16),
              ),
              child: SelectableText(
                notes,
                style: textTheme.bodySmall?.copyWith(
                  color: nc.ink,
                  height: 1.5,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.label,
    required this.value,
    this.highlight = false,
  });

  final String label;
  final String value;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final nc = context.nc;
    final textTheme = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            label,
            style: textTheme.bodySmall?.copyWith(color: nc.muted),
          ),
        ),
        const SizedBox(width: 12),
        Text(
          value,
          textAlign: TextAlign.end,
          style: textTheme.bodySmall?.copyWith(
            color: highlight ? nc.ink : nc.ink.withValues(alpha: 0.86),
            fontWeight: highlight ? FontWeight.w800 : FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _StateMessage extends StatelessWidget {
  const _StateMessage({
    required this.icon,
    required this.background,
    required this.foreground,
    required this.title,
    required this.body,
    this.danger = false,
  });

  final IconData icon;
  final Color background;
  final Color foreground;
  final String title;
  final String body;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final nc = context.nc;
    final textTheme = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Icon(icon, size: 26, color: foreground),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                body,
                style: textTheme.bodySmall?.copyWith(
                  color: danger ? nc.danger : nc.muted,
                  height: 1.5,
                  fontWeight: danger ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SurfaceCard extends StatelessWidget {
  const _SurfaceCard({
    required this.child,
    this.padding = const EdgeInsets.all(16),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final nc = context.nc;
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: nc.surface,
        borderRadius: BorderRadius.circular(kCardRadius),
        border: Border.all(color: nc.border),
      ),
      child: child,
    );
  }
}
