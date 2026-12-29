import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme.dart';

/// Brand wordmark used on the onboarding/sign-in screen: bold uppercase ink
/// with a sky-blue full stop, as in the moodboard headers.
class NoteeWordmark extends StatelessWidget {
  const NoteeWordmark({super.key, this.size = 22});

  final double size;

  @override
  Widget build(BuildContext context) {
    final nc = context.nc;
    return ExcludeSemantics(
      child: Text.rich(
        TextSpan(
          style: TextStyle(
            fontFamily: 'PlusJakartaSans',
            fontSize: size,
            fontWeight: FontWeight.w800,
            letterSpacing: size * 0.08,
            color: nc.ink,
            height: 1.1,
          ),
          children: [
            const TextSpan(text: 'NOTEE'),
            TextSpan(
              text: '.',
              style: TextStyle(color: nc.blue),
            ),
          ],
        ),
      ),
    );
  }
}

/// Round icon button with a tooltip/semantics label (used for search, back,
/// reminder, pin and overflow actions).
class CircleIconButton extends StatelessWidget {
  const CircleIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.size = 46,
    this.iconSize = 20,
    this.background,
    this.foreground,
    this.showBadge = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;
  final double size;
  final double iconSize;
  final Color? background;
  final Color? foreground;
  final bool showBadge;

  @override
  Widget build(BuildContext context) {
    final nc = context.nc;
    final bg = background ?? nc.surface;
    final fg = onTap == null ? nc.muted : (foreground ?? nc.ink);
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        enabled: onTap != null,
        label: tooltip,
        child: Material(
          color: bg,
          shape: CircleBorder(
            side: BorderSide(
              color: bg == nc.surface ? nc.border : Colors.transparent,
            ),
          ),
          elevation: 0,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: SizedBox(
              width: size,
              height: size,
              child: Stack(
                alignment: Alignment.center,
                clipBehavior: Clip.none,
                children: [
                  Icon(icon, size: iconSize, color: fg),
                  if (showBadge)
                    Positioned(
                      top: 10,
                      right: 10,
                      child: Container(
                        width: 9,
                        height: 9,
                        decoration: BoxDecoration(
                          color: nc.danger,
                          shape: BoxShape.circle,
                          border: Border.all(color: bg, width: 1.5),
                        ),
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

/// Blue-toned folder palette (tab, gradient start, gradient end) for the
/// folder illustrations of the home screen.
({Color tab, Color light, Color deep}) folderPalette(String key) {
  switch (key) {
    case 'lime':
      return (
        tab: const Color(0xFF93C93E),
        light: const Color(0xFFDDF7A6),
        deep: const Color(0xFFB7E85C),
      );
    case 'yellow':
      return (
        tab: const Color(0xFFD9A62E),
        light: const Color(0xFFFFE08A),
        deep: const Color(0xFFF7C948),
      );
    case 'peach':
      return (
        tab: const Color(0xFFE27D4F),
        light: const Color(0xFFFFC7A8),
        deep: const Color(0xFFFF9C6B),
      );
    case 'pink':
      return (
        tab: const Color(0xFFDB6A92),
        light: const Color(0xFFFFBBD0),
        deep: const Color(0xFFF78FB4),
      );
    case 'lavender':
      return (
        tab: const Color(0xFF7C63E0),
        light: const Color(0xFFCFC4FF),
        deep: const Color(0xFFA18BFF),
      );
    case 'mint':
      return (
        tab: const Color(0xFF3EA382),
        light: const Color(0xFFB0EED9),
        deep: const Color(0xFF6FD7B5),
      );
    default:
      return (
        tab: const Color(0xFF2F6BFF),
        light: const Color(0xFF82B4FF),
        deep: const Color(0xFF3B82F6),
      );
  }
}

/// Folder-shaped blue illustration used on the "My folders" row, mirroring the
/// folder cards of the reference moodboard.
class FolderArt extends StatelessWidget {
  const FolderArt({
    super.key,
    required this.colorKey,
    this.width = 104,
    this.height = 82,
  });

  final String colorKey;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final palette = folderPalette(colorKey);
    return CustomPaint(
      size: Size(width, height),
      painter: _FolderPainter(palette),
    );
  }
}

class _FolderPainter extends CustomPainter {
  _FolderPainter(this.palette);

  final ({Color tab, Color light, Color deep}) palette;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final r = w * 0.15;

    // Back tab peeking out at the top-left.
    final tab = RRect.fromLTRBR(
      w * 0.03,
      0,
      w * 0.48,
      h * 0.40,
      Radius.circular(r * 0.9),
    );
    canvas.drawRRect(tab, Paint()..color = palette.tab);

    // Front pocket with a soft light-to-deep blue gradient.
    final bodyRect = RRect.fromLTRBR(0, h * 0.17, w, h, Radius.circular(r));
    final bodyPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [palette.light, palette.deep],
      ).createShader(Rect.fromLTWH(0, h * 0.17, w, h * 0.83));
    canvas.drawRRect(bodyRect, bodyPaint);

    // Subtle pocket lip highlight and inner outline for depth.
    canvas.save();
    canvas.clipRRect(bodyRect);
    canvas.drawRect(
      Rect.fromLTWH(0, h * 0.17, w, h * 0.10),
      Paint()..color = Colors.white.withValues(alpha: 0.22),
    );
    canvas.restore();
    canvas.drawRRect(
      bodyRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = Colors.white.withValues(alpha: 0.35),
    );

    // Small label holder on the pocket.
    final label = RRect.fromLTRBR(
      w * 0.12,
      h * 0.56,
      w * 0.56,
      h * 0.72,
      const Radius.circular(6),
    );
    canvas.drawRRect(
      label,
      Paint()..color = Colors.white.withValues(alpha: 0.28),
    );
  }

  @override
  bool shouldRepaint(covariant _FolderPainter oldDelegate) =>
      oldDelegate.palette != palette;
}

/// Onboarding illustration: a line-art notebook with a lime pen, a coffee cup
/// and sparkles over a soft blue blob, as in the reference welcome screen.
class StudyArt extends StatelessWidget {
  const StudyArt({super.key, this.height = 280});

  final double height;

  static const _navy = Color(0xFF141B34);
  static const _white = Color(0xFFFFFFFF);
  static const _blue = Color(0xFF3B82F6);
  static const _softBlue = Color(0xFFDCE7FF);
  static const _lime = Color(0xFFC6F16D);
  static const _paleLine = Color(0xFFC7D5F4);

  @override
  Widget build(BuildContext context) {
    final blob = context.isDark
        ? Colors.white.withValues(alpha: 0.06)
        : const Color(0xFF3B82F6).withValues(alpha: 0.13);
    return ExcludeSemantics(
      child: CustomPaint(
        size: Size(double.infinity, height),
        painter: _StudyPainter(blob: blob),
      ),
    );
  }
}

class _StudyPainter extends CustomPainter {
  _StudyPainter({required this.blob});

  final Color blob;

  static const _navy = StudyArt._navy;
  static const _white = StudyArt._white;
  static const _blue = StudyArt._blue;
  static const _softBlue = StudyArt._softBlue;
  static const _lime = StudyArt._lime;
  static const _paleLine = StudyArt._paleLine;

  StrokePaint _stroke(Color color, [double width = 2.6]) =>
      StrokePaint(color, width);

  void _sparkle(Canvas canvas, Offset c, double r, Color color) {
    final p = Path()
      ..moveTo(c.dx, c.dy - r)
      ..quadraticBezierTo(c.dx + r * 0.14, c.dy - r * 0.14, c.dx + r, c.dy)
      ..quadraticBezierTo(c.dx + r * 0.14, c.dy + r * 0.14, c.dx, c.dy + r)
      ..quadraticBezierTo(c.dx - r * 0.14, c.dy + r * 0.14, c.dx - r, c.dy)
      ..quadraticBezierTo(c.dx - r * 0.14, c.dy - r * 0.14, c.dx, c.dy - r)
      ..close();
    canvas.drawPath(p, Paint()..color = color);
  }

  void _dot(Canvas canvas, Offset c, double r, Color color) {
    canvas.drawCircle(c, r, Paint()..color = color);
  }

  void _drawNotebook(Canvas canvas) {
    // Blue cover peeking out behind the page.
    canvas.drawRRect(
      RRect.fromLTRBR(-78, -62, 96, 86, const Radius.circular(18)),
      Paint()..color = _blue,
    );
    canvas.drawRRect(
      RRect.fromLTRBR(-86, -72, 86, 74, const Radius.circular(16)),
      Paint()..color = _white,
    );
    canvas.drawRRect(
      RRect.fromLTRBR(-86, -72, 86, 74, const Radius.circular(16)),
      _stroke(_navy).paint,
    );

    // Binder rings.
    for (final y in [-46.0, -18.0, 10.0, 38.0]) {
      canvas.drawLine(
        Offset(-95, y),
        Offset(-77, y),
        Paint()
          ..color = _navy
          ..strokeWidth = 4.4
          ..strokeCap = StrokeCap.round,
      );
    }

    // Todo rows with a lime highlight on the second line.
    canvas.drawRRect(
      RRect.fromLTRBR(-62, -12, 8, 4, const Radius.circular(6)),
      Paint()..color = _lime,
    );
    final line = Paint()
      ..color = _paleLine
      ..strokeWidth = 4.6
      ..strokeCap = StrokeCap.round;
    // Row 1: checked circle + line.
    canvas.drawCircle(const Offset(-42, -38), 9, Paint()..color = _blue);
    final check = Path()
      ..moveTo(-46.5, -38.5)
      ..lineTo(-43, -35)
      ..lineTo(-37, -41.5);
    canvas.drawPath(
      check,
      Paint()
        ..color = _white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawLine(const Offset(-24, -38), const Offset(56, -38), line);
    // Row 2 with highlight.
    canvas.drawLine(const Offset(-58, -4), const Offset(0, -4), line);
    // Row 3 & 4.
    canvas.drawLine(const Offset(-58, 22), const Offset(58, 22), line);
    canvas.drawLine(const Offset(-58, 46), const Offset(20, 46), line);

    // Small blue dot bullet before the last row.
    canvas.drawCircle(const Offset(-42, 22), 5, Paint()..color = _blue);
  }

  void _drawPen(Canvas canvas) {
    // Nib.
    final nib = Path()
      ..moveTo(-66, 0)
      ..lineTo(-44, -10)
      ..lineTo(-44, 10)
      ..close();
    canvas.drawPath(nib, Paint()..color = _navy);

    // Lime barrel.
    final barrel = RRect.fromLTRBR(-44, -10, 46, 10, const Radius.circular(8));
    canvas.drawRRect(barrel, Paint()..color = _lime);
    canvas.drawRRect(barrel, _stroke(_navy, 2.4).paint);

    // Blue cap.
    final cap = RRect.fromLTRBR(46, -11.5, 67, 11.5, const Radius.circular(8));
    canvas.drawRRect(cap, Paint()..color = _blue);
    canvas.drawRRect(cap, _stroke(_navy, 2.4).paint);

    // Ring between barrel and cap.
    canvas.drawLine(
      const Offset(40, -10),
      const Offset(40, 10),
      Paint()
        ..color = _navy
        ..strokeWidth = 2.4,
    );
    // Little highlight on the barrel.
    canvas.drawLine(
      const Offset(-28, -4.5),
      const Offset(22, -4.5),
      Paint()
        ..color = _white.withValues(alpha: 0.55)
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round,
    );
  }

  void _drawCup(Canvas canvas) {
    // Saucer.
    final saucer = RRect.fromLTRBR(-36, 16, 38, 28, const Radius.circular(6));
    canvas.drawRRect(saucer, Paint()..color = _softBlue);
    canvas.drawRRect(saucer, _stroke(_navy, 2.4).paint);

    // Handle.
    final handle = Path()
      ..moveTo(20, 0)
      ..cubicTo(36, -2, 38, 16, 20, 14);
    canvas.drawPath(
      handle,
      Paint()
        ..color = _navy
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round,
    );

    // Cup body.
    final cup = Path()
      ..moveTo(-24, -12)
      ..lineTo(24, -12)
      ..quadraticBezierTo(23, 14, 8, 15)
      ..lineTo(-8, 15)
      ..quadraticBezierTo(-23, 14, -24, -12)
      ..close();
    canvas.drawPath(cup, Paint()..color = _white);
    canvas.drawPath(cup, _stroke(_navy, 2.4).paint);

    // Coffee surface.
    final coffee = Path()
      ..addOval(
        Rect.fromCenter(center: const Offset(0, -12), width: 48, height: 13),
      );
    canvas.drawPath(coffee, Paint()..color = _blue);
    canvas.drawPath(coffee, _stroke(_navy, 2.4).paint);

    // Steam wisps.
    final steam = Paint()
      ..color = _blue
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    for (final dx in [-8.0, 9.0]) {
      final wisp = Path()
        ..moveTo(dx, -28)
        ..cubicTo(dx - 7, -36, dx + 7, -42, dx, -52);
      canvas.drawPath(wisp, steam);
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final s = math.min(size.width / 320, size.height / 270);
    if (s <= 0) return;
    canvas.save();
    canvas.translate((size.width - 320 * s) / 2, (size.height - 270 * s) / 2);
    canvas.scale(s);

    // Soft blue blob behind the objects.
    canvas.drawCircle(const Offset(172, 132), 108, Paint()..color = blob);
    canvas.drawCircle(const Offset(76, 224), 26, Paint()..color = blob);

    // Sparkles and dots.
    _sparkle(canvas, const Offset(42, 62), 13, _blue);
    _sparkle(canvas, const Offset(280, 44), 11, _navy);
    _sparkle(canvas, const Offset(292, 178), 8, _blue);
    _sparkle(canvas, const Offset(160, 22), 7, _blue);
    _dot(canvas, const Offset(64, 110), 4, _lime);
    _dot(canvas, const Offset(276, 96), 3.5, _lime);
    _dot(canvas, const Offset(24, 170), 3.5, _blue);
    _dot(canvas, const Offset(236, 250), 4, _navy);

    // Notebook, tilted slightly counter-clockwise.
    canvas.save();
    canvas.translate(156, 128);
    canvas.rotate(-0.13);
    _drawNotebook(canvas);
    canvas.restore();

    // Cup at the bottom-left.
    canvas.save();
    canvas.translate(70, 206);
    _drawCup(canvas);
    canvas.restore();

    // Pen across the bottom-right corner of the notebook.
    canvas.save();
    canvas.translate(226, 180);
    canvas.rotate(0.62);
    _drawPen(canvas);
    canvas.restore();

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _StudyPainter oldDelegate) =>
      oldDelegate.blob != blob;
}

/// Small helper to build a rounded stroke paint.
class StrokePaint {
  StrokePaint(Color color, double width)
    : paint = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;

  final Paint paint;
}
