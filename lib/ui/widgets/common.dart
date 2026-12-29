import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:phosphor_glyphs/phosphor_glyphs.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../data/app_controller.dart';
import '../../data/models.dart';

const double kCardRadius = 24;
const double kPillRadius = 999;

/// Standard bottom sheet: rounded surface, drag handle, scrollable content
/// that lifts above the keyboard.
class SheetScaffold extends StatelessWidget {
  const SheetScaffold({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(20, 10, 20, 20),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final nc = context.nc;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Container(
        decoration: BoxDecoration(
          color: nc.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
          border: Border(top: BorderSide(color: nc.border)),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: padding,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 44,
                    height: 5,
                    decoration: BoxDecoration(
                      color: nc.border,
                      borderRadius: BorderRadius.circular(kPillRadius),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                child,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

Future<T?> showAppSheet<T>(
  BuildContext context,
  WidgetBuilder builder, {
  EdgeInsetsGeometry padding = const EdgeInsets.fromLTRB(20, 10, 20, 20),
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    elevation: 0,
    builder: (sheetContext) => SheetScaffold(
      padding: padding,
      child: Builder(builder: builder),
    ),
  );
}

/// Title row used at the top of sheets.
class SheetHeader extends StatelessWidget {
  const SheetHeader({
    super.key,
    required this.title,
    this.icon,
    this.trailing,
    this.showClose = true,
  });

  final String title;
  final IconData? icon;
  final Widget? trailing;
  final bool showClose;

  @override
  Widget build(BuildContext context) {
    final nc = context.nc;
    return Row(
      children: [
        if (icon != null) ...[
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: nc.lime,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, size: 22, color: nc.onLime),
          ),
          const SizedBox(width: 12),
        ],
        Expanded(
          child: Text(
            title,
            style: Theme.of(context).textTheme.titleLarge,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        ?trailing,
        if (showClose)
          IconButton(
            tooltip: context.l.close,
            onPressed: () => Navigator.of(context).maybePop(),
            icon: const Icon(PhosphorIconsRegular.x),
          ),
      ],
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.body,
    this.action,
    this.accent,
  });

  final IconData icon;
  final String title;
  final String body;
  final Widget? action;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final nc = context.nc;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 76,
            height: 76,
            decoration: BoxDecoration(
              color: accent ?? nc.blueSoft,
              borderRadius: BorderRadius.circular(26),
            ),
            child: Icon(
              icon,
              size: 34,
              color: accent == null ? nc.blue : nc.ink,
            ),
          ),
          const SizedBox(height: 18),
          Text(
            title,
            style: Theme.of(context).textTheme.titleLarge,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 320),
            child: Text(
              body,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: nc.muted, height: 1.5),
              textAlign: TextAlign.center,
            ),
          ),
          if (action != null) ...[const SizedBox(height: 20), action!],
        ],
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.trailing,
    this.padding = EdgeInsets.zero,
  });

  final String title;
  final Widget? trailing;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Row(
        children: [
          Expanded(
            child: Text(title, style: Theme.of(context).textTheme.titleLarge),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// Small rounded icon tile.
class IconBadge extends StatelessWidget {
  const IconBadge({
    super.key,
    required this.icon,
    this.color,
    this.iconColor,
    this.size = 42,
    this.radius = 14,
  });

  final IconData icon;
  final Color? color;
  final Color? iconColor;
  final double size;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final nc = context.nc;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color ?? nc.surfaceAlt,
        borderRadius: BorderRadius.circular(radius),
      ),
      child: Icon(icon, size: size * 0.5, color: iconColor ?? nc.ink),
    );
  }
}

/// Circular color swatches for notes, folders and labels.
class ColorSwatchPicker extends StatelessWidget {
  const ColorSwatchPicker({
    super.key,
    required this.keys,
    required this.selected,
    required this.onSelected,
    this.size = 40,
  });

  final List<String> keys;
  final String selected;
  final ValueChanged<String> onSelected;
  final double size;

  @override
  Widget build(BuildContext context) {
    final nc = context.nc;
    final brightness = Theme.of(context).brightness;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final key in keys)
          Semantics(
            button: true,
            selected: key == selected,
            label: key,
            child: InkWell(
              onTap: () => onSelected(key),
              customBorder: const CircleBorder(),
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  width: size,
                  height: size,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: noteColorFor(key, brightness),
                    border: Border.all(
                      color: key == selected ? nc.ink : nc.border,
                      width: key == selected ? 2.5 : 1,
                    ),
                  ),
                  child: key == selected
                      ? Icon(
                          PhosphorIconsRegular.check,
                          size: size * 0.5,
                          color: nc.ink,
                        )
                      : null,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Small colored dot for labels in lists and chips.
class ColorDot extends StatelessWidget {
  const ColorDot({super.key, required this.colorKey, this.size = 10});

  final String colorKey;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: accentColorFor(colorKey),
        shape: BoxShape.circle,
      ),
    );
  }
}

/// A pill-shaped selectable chip with a comfortable touch target.
class ChoicePill extends StatelessWidget {
  const ChoicePill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
    this.dense = false,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final nc = context.nc;
    return Material(
      color: selected ? nc.lime : nc.surfaceAlt,
      borderRadius: BorderRadius.circular(kPillRadius),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: dense ? 40 : 44),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: dense ? 12 : 16,
              vertical: 8,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 16, color: selected ? nc.onLime : nc.ink),
                  const SizedBox(width: 6),
                ],
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: selected ? nc.onLime : nc.ink,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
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

class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.busy = false,
    this.danger = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool busy;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final nc = context.nc;
    return FilledButton(
      onPressed: busy ? null : onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: danger ? nc.danger : nc.blue,
        foregroundColor: danger
            ? (context.isDark ? const Color(0xFF2A0E0E) : Colors.white)
            : nc.onBlue,
        disabledBackgroundColor: (danger ? nc.danger : nc.blue).withValues(
          alpha: 0.45,
        ),
        disabledForegroundColor: danger ? Colors.white : nc.onBlue,
      ),
      child: busy
          ? SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2.2,
                color: nc.onBlue,
              ),
            )
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 19),
                  const SizedBox(width: 8),
                ],
                Text(label),
              ],
            ),
    );
  }
}

/// Confirmation dialog. Resolves to true only when the user confirms.
Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  String? cancelLabel,
  bool destructive = false,
}) async {
  final nc = context.nc;
  final l = context.l;
  final result = await showDialog<bool>(
    context: context,
    builder: (dialogContext) {
      final textTheme = Theme.of(dialogContext).textTheme;
      return AlertDialog(
        icon: Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            color: destructive ? nc.dangerSoft : nc.lime,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Icon(
            destructive
                ? PhosphorIconsRegular.warning
                : PhosphorIconsRegular.info,
            color: destructive ? nc.danger : nc.onLime,
            size: 26,
          ),
        ),
        title: Text(title, textAlign: TextAlign.center),
        content: Text(
          message,
          textAlign: TextAlign.center,
          style: textTheme.bodyMedium?.copyWith(color: nc.muted, height: 1.5),
        ),
        actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        actions: [
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.of(dialogContext).pop(false),
                  child: Text(
                    cancelLabel ?? l.cancel,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton(
                  onPressed: () => Navigator.of(dialogContext).pop(true),
                  style: FilledButton.styleFrom(
                    backgroundColor: destructive ? nc.danger : nc.ink,
                    foregroundColor: destructive
                        ? (Theme.of(dialogContext).brightness == Brightness.dark
                              ? const Color(0xFF2A0E0E)
                              : Colors.white)
                        : nc.canvas,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 14,
                    ),
                  ),
                  child: Text(confirmLabel, overflow: TextOverflow.ellipsis),
                ),
              ),
            ],
          ),
        ],
      );
    },
  );
  return result ?? false;
}

void showAppToast(BuildContext context, String message, {bool danger = false}) {
  final nc = context.nc;
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        backgroundColor: danger ? nc.danger : nc.ink,
        content: Text(
          message,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: danger
                ? (context.isDark ? const Color(0xFF2A0E0E) : Colors.white)
                : nc.canvas,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
}

/// Shows a note image from local storage. Images created on another device are
/// downloaded from Supabase Storage on first display.
class NoteImageView extends StatefulWidget {
  const NoteImageView({
    super.key,
    required this.image,
    this.width,
    this.height,
    this.borderRadius = const BorderRadius.all(Radius.circular(16)),
    this.fit = BoxFit.cover,
  });

  final NoteImageModel image;
  final double? width;
  final double? height;
  final BorderRadius borderRadius;
  final BoxFit fit;

  @override
  State<NoteImageView> createState() => _NoteImageViewState();
}

class _NoteImageViewState extends State<NoteImageView> {
  bool _requested = false;

  bool get _exists {
    final path = widget.image.localPath;
    return path.isNotEmpty && File(path).existsSync();
  }

  void _requestDownload({bool force = false}) {
    if (_requested && !force) return;
    _requested = true;
    final image = widget.image;
    if (image.remotePath == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<AppController>().ensureImageDownloaded(image);
    });
  }

  @override
  Widget build(BuildContext context) {
    final nc = context.nc;
    final image = widget.image;
    Widget child;
    if (_exists) {
      child = Image.file(
        File(image.localPath),
        width: widget.width,
        height: widget.height,
        fit: widget.fit,
        errorBuilder: (_, _, _) =>
            _placeholder(context, retryable: image.remotePath != null),
      );
    } else {
      _requestDownload();
      final downloading = context.watch<AppController>().isImageDownloading(
        image.id,
      );
      if (downloading) {
        child = Container(
          color: nc.surfaceAlt,
          alignment: Alignment.center,
          child: SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2.2, color: nc.muted),
          ),
        );
      } else {
        child = _placeholder(context, retryable: image.remotePath != null);
      }
    }
    return ClipRRect(
      borderRadius: widget.borderRadius,
      child: SizedBox(width: widget.width, height: widget.height, child: child),
    );
  }

  Widget _placeholder(BuildContext context, {required bool retryable}) {
    final nc = context.nc;
    final icon = Icon(
      retryable
          ? PhosphorIconsRegular.arrowClockwise
          : PhosphorIconsRegular.image,
      size: 20,
      color: nc.muted,
    );
    return Container(
      color: nc.surfaceAlt,
      alignment: Alignment.center,
      child: retryable
          ? InkWell(
              onTap: () => setState(() => _requested = false),
              child: Padding(padding: const EdgeInsets.all(10), child: icon),
            )
          : icon,
    );
  }
}

/// The Google "G" mark drawn with arcs so no bitmap asset is required.
class GoogleLogo extends StatelessWidget {
  const GoogleLogo({super.key, this.size = 20});

  final double size;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(size: Size.square(size), painter: _GoogleLogoPainter());
  }
}

class _GoogleLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final stroke = s * 0.23;
    final rect = Rect.fromLTWH(stroke / 2, stroke / 2, s - stroke, s - stroke);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.butt;
    double rad(double deg) => deg * math.pi / 180;

    // Red arc across the top.
    paint.color = const Color(0xFFEA4335);
    canvas.drawArc(rect, rad(215), rad(100), false, paint);
    // Yellow arc on the left.
    paint.color = const Color(0xFFFBBC05);
    canvas.drawArc(rect, rad(145), rad(70), false, paint);
    // Green arc along the bottom.
    paint.color = const Color(0xFF34A853);
    canvas.drawArc(rect, rad(45), rad(100), false, paint);
    // Blue arc on the right plus the horizontal bar.
    paint.color = const Color(0xFF4285F4);
    canvas.drawArc(rect, rad(-20), rad(65), false, paint);
    final bar = Paint()
      ..color = const Color(0xFF4285F4)
      ..style = PaintingStyle.fill;
    final cy = s / 2;
    canvas.drawRect(
      Rect.fromLTRB(
        s * 0.5,
        cy - stroke / 2,
        s - stroke / 2 + 1,
        cy + stroke / 2,
      ),
      bar,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
