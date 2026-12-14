import 'dart:math';
import 'package:material_ui/material_ui.dart';
import '../services/mod_config_service.dart';

class TempleHallPainter extends CustomPainter {
  final double animTime;
  final Color color1;
  final Color color2;

  const TempleHallPainter({
    required this.animTime,
    this.color1 = const Color(0xFF1A1815),
    this.color2 = const Color(0xFF2F2A24),
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final bgPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [color1, color2, color1],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), bgPaint);

    final linePaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.45)
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;

    final pillarPaint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFF3E3831), Color(0xFF211D19)],
      ).createShader(Rect.fromLTWH(0, 0, w, h));

    final floorPath = Path()
      ..moveTo(0, h)
      ..lineTo(w * 0.36, h * 0.58)
      ..lineTo(w * 0.64, h * 0.58)
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(
      floorPath,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [Color(0xFF2A2622), Color(0xFF141210)],
        ).createShader(Rect.fromLTWH(0, h * 0.55, w, h * 0.45)),
    );

    for (int i = 1; i <= 6; i++) {
      final t = i / 6.0;
      final y = h * 0.58 + (h * 0.42) * (t * t);
      canvas.drawLine(
        Offset(w * (0.36 - 0.36 * t), y),
        Offset(w * (0.64 + 0.36 * t), y),
        linePaint,
      );
    }

    for (final side in [-1.0, 1.0]) {
      for (int i = 0; i < 3; i++) {
        final depth = i * 0.11;
        final x = side < 0 ? w * (0.14 + depth) : w * (0.86 - depth);
        final pw = w * (0.06 - i * 0.014);
        final topY = h * (0.08 + i * 0.12);
        final botY = h * (0.94 - i * 0.10);
        final rect = Rect.fromCenter(
          center: Offset(x, (topY + botY) / 2),
          width: pw,
          height: botY - topY,
        );
        canvas.drawRect(rect, pillarPaint);
        canvas.drawRect(rect, linePaint);
      }
    }

    final archRect = Rect.fromCenter(
      center: Offset(w * 0.5, h * 0.48),
      width: w * 0.16,
      height: h * 0.28,
    );
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        archRect,
        topLeft: const Radius.circular(60),
        topRight: const Radius.circular(60),
      ),
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFFFFB74D).withValues(alpha: 0.35),
            const Color(0xFF1C1714),
          ],
        ).createShader(archRect),
    );

    _drawTorch(canvas, Offset(w * 0.11, h * 0.40), 1.0);
    _drawTorch(canvas, Offset(w * 0.89, h * 0.40), 1.0);
    _drawTorch(canvas, Offset(w * 0.28, h * 0.46), 0.72);
    _drawTorch(canvas, Offset(w * 0.72, h * 0.46), 0.72);
  }

  void _drawTorch(Canvas canvas, Offset pos, double scale) {
    final flicker = sin(animTime * 11.0 + pos.dx) * 3.0 * scale;
    final glowRadius = (65.0 + flicker * 2) * scale;

    canvas.drawCircle(
      pos.translate(0, -14 * scale),
      glowRadius,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFFFF9800).withValues(alpha: 0.42),
            const Color(0xFFFF5722).withValues(alpha: 0.12),
            Colors.transparent,
          ],
        ).createShader(Rect.fromCircle(center: pos, radius: glowRadius)),
    );

    canvas.drawRect(
      Rect.fromCenter(center: pos.translate(0, 6 * scale), width: 6 * scale, height: 22 * scale),
      Paint()..color = const Color(0xFF4A3B2C),
    );

    final flamePath = Path()
      ..moveTo(pos.dx - 7 * scale, pos.dy - 4 * scale)
      ..quadraticBezierTo(
        pos.dx - 9 * scale,
        pos.dy - 20 * scale,
        pos.dx + flicker * 0.5,
        pos.dy - 30 * scale + flicker * 0.4,
      )
      ..quadraticBezierTo(
        pos.dx + 9 * scale,
        pos.dy - 20 * scale,
        pos.dx + 7 * scale,
        pos.dy - 4 * scale,
      )
      ..close();
    canvas.drawPath(
      flamePath,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [Color(0xFFFF5722), Color(0xFFFFC107), Colors.white],
        ).createShader(Rect.fromCircle(center: pos, radius: 26 * scale)),
    );
  }

  @override
  bool shouldRepaint(covariant TempleHallPainter oldDelegate) =>
      oldDelegate.animTime != animTime ||
      oldDelegate.color1 != color1 ||
      oldDelegate.color2 != color2;
}

class BattleStagePainter extends CustomPainter {
  final MapModConfig mapConfig;
  final double animTime;

  const BattleStagePainter({required this.mapConfig, required this.animTime});

  @override
  void paint(Canvas canvas, Size size) {
    switch (mapConfig.type) {
      case 'procedural_mountain':
        _paintMountainClouds(canvas, size);
        break;
      case 'procedural_temple':
        _paintTempleArena(canvas, size);
        break;
      case 'procedural_volcano':
        _paintVolcanoTwilight(canvas, size);
        break;
      case 'image':
        _paintGroundOverlayOnly(canvas, size);
        break;
      default:
        _paintCustomGradientMap(canvas, size);
        break;
    }
  }

  void _paintGroundOverlayOnly(Canvas canvas, Size size) {
    final groundY = size.height * 0.80;
    canvas.drawRect(
      Rect.fromLTWH(0, groundY, size.width, size.height - groundY),
      Paint()..color = mapConfig.groundColor.withValues(alpha: 0.82),
    );
    canvas.drawLine(
      Offset(0, groundY),
      Offset(size.width, groundY),
      Paint()
        ..color = mapConfig.groundLineColor
        ..strokeWidth = 2.5,
    );
  }

  void _paintCustomGradientMap(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, h),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [mapConfig.skyTopColor, mapConfig.skyBottomColor],
        ).createShader(Rect.fromLTWH(0, 0, w, h)),
    );
    _paintGroundOverlayOnly(canvas, size);
  }

  void _paintMountainClouds(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final groundY = h * 0.80;

    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, h),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [mapConfig.skyTopColor, const Color(0xFF1F4E79), mapConfig.skyBottomColor],
        ).createShader(Rect.fromLTWH(0, 0, w, h)),
    );

    final mtnPath = Path()
      ..moveTo(0, groundY)
      ..lineTo(w * 0.14, h * 0.56)
      ..lineTo(w * 0.28, h * 0.68)
      ..lineTo(w * 0.48, h * 0.49)
      ..lineTo(w * 0.68, h * 0.66)
      ..lineTo(w * 0.86, h * 0.52)
      ..lineTo(w, groundY)
      ..close();
    canvas.drawPath(mtnPath, Paint()..color = const Color(0xFF284664).withValues(alpha: 0.75));

    final cloudPaint = Paint()..color = Colors.white.withValues(alpha: 0.72);
    final shadowCloudPaint = Paint()..color = const Color(0xFFB5CCE0).withValues(alpha: 0.65);
    for (int i = 0; i < 14; i++) {
      final offset = ((i * 97 + animTime * 14) % (w + 160)) - 80;
      final cy = h * (0.58 + (i % 3) * 0.06);
      final r = 34.0 + (i % 4) * 14.0;
      canvas.drawCircle(Offset(offset, cy + 8), r, shadowCloudPaint);
      canvas.drawCircle(Offset(offset, cy), r, cloudPaint);
    }

    final floorRect = Rect.fromLTWH(0, groundY, w, h - groundY);
    canvas.drawRect(
      floorRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [mapConfig.groundColor, const Color(0xFF1B1C20)],
        ).createShader(floorRect),
    );
    canvas.drawLine(
      Offset(0, groundY),
      Offset(w, groundY),
      Paint()
        ..color = mapConfig.groundLineColor
        ..strokeWidth = 2.5,
    );
  }

  void _paintTempleArena(Canvas canvas, Size size) {
    TempleHallPainter(
      animTime: animTime,
      color1: mapConfig.skyTopColor,
      color2: mapConfig.skyBottomColor,
    ).paint(canvas, size);
    _paintGroundOverlayOnly(canvas, size);
  }

  void _paintVolcanoTwilight(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final groundY = h * 0.80;

    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, h),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [mapConfig.skyTopColor, const Color(0xFF6A1B4D), const Color(0xFFD95B43), mapConfig.skyBottomColor],
        ).createShader(Rect.fromLTWH(0, 0, w, h)),
    );

    canvas.drawCircle(
      Offset(w * 0.5, h * 0.45),
      h * 0.16,
      Paint()
        ..shader = RadialGradient(
          colors: [const Color(0xFFFFF3C4), const Color(0xFFFF9800).withValues(alpha: 0.0)],
        ).createShader(Rect.fromCircle(center: Offset(w * 0.5, h * 0.45), radius: h * 0.18)),
    );

    final volPath = Path()
      ..moveTo(0, groundY)
      ..lineTo(w * 0.25, h * 0.52)
      ..lineTo(w * 0.34, h * 0.52)
      ..lineTo(w * 0.50, h * 0.71)
      ..lineTo(w * 0.72, h * 0.48)
      ..lineTo(w * 0.80, h * 0.48)
      ..lineTo(w, groundY)
      ..close();
    canvas.drawPath(volPath, Paint()..color = const Color(0xFF21111C));

    _paintGroundOverlayOnly(canvas, size);
  }

  @override
  bool shouldRepaint(covariant BattleStagePainter oldDelegate) =>
      oldDelegate.animTime != animTime || oldDelegate.mapConfig.id != mapConfig.id;
}
