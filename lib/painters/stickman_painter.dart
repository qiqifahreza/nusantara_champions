import 'dart:math';
import 'package:material_ui/material_ui.dart';
import '../models/element_type.dart';
import '../models/game_models.dart';
import '../services/mod_config_service.dart';

class StickmanDrawHelper {
  static void drawStickman({
    required Canvas canvas,
    required Offset footPos,
    required double scale,
    required ElementType element,
    required int facing,
    required ActionType action,
    required double actionProgress,
    required double animTime,
    bool isInvulnerable = false,
    bool isRage = false,
    bool isSlowed = false,
    bool isRooted = false,
    bool isShielded = false,
    bool isWeakened = false,
  }) {
    final mod = ModConfigService.instance;
    final sk = mod.stickman;
    final ov = mod.getElementOverride(element);

    canvas.save();
    canvas.translate(footPos.dx, footPos.dy);
    canvas.scale(facing * scale * sk.scaleMultiplier, scale * sk.scaleMultiplier);

    final primary = ov.primaryColor;
    final secondary = ov.secondaryColor;

    canvas.drawOval(
      Rect.fromCenter(center: const Offset(0, 2), width: 46, height: 10),
      Paint()..color = Colors.black.withValues(alpha: 0.45),
    );

    if (isRage) {
      final pulse = 1.0 + sin(animTime * 14) * 0.12;
      canvas.drawCircle(
        const Offset(0, -48),
        44 * pulse,
        Paint()
          ..shader = RadialGradient(
            colors: [
              sk.rageAuraColor.withValues(alpha: 0.48),
              const Color(0xFFFFAB00).withValues(alpha: 0.18),
              Colors.transparent,
            ],
          ).createShader(Rect.fromCircle(center: const Offset(0, -48), radius: 50)),
      );
    }

    if (isInvulnerable) {
      for (int g = 1; g <= 2; g++) {
        _drawSkeleton(
          canvas: canvas,
          offset: Offset(-g * 18.0, 0),
          action: action,
          progress: actionProgress,
          animTime: animTime,
          bodyColor: primary.withValues(alpha: 0.35 / g),
          auraColor: secondary.withValues(alpha: 0.4 / g),
          glowWidth: sk.glowWidth,
          glowBlur: sk.glowBlur,
          boneWidth: sk.boneWidth,
          headRadius: sk.headRadius,
          isRage: false,
        );
      }
    }

    _drawSkeleton(
      canvas: canvas,
      offset: Offset.zero,
      action: action,
      progress: actionProgress,
      animTime: animTime,
      bodyColor: isInvulnerable ? Colors.white.withValues(alpha: 0.75) : sk.bodyColor,
      auraColor: isRage ? sk.rageAuraColor : primary,
      glowWidth: isRage ? sk.glowWidth + 2.0 : sk.glowWidth,
      glowBlur: sk.glowBlur,
      boneWidth: sk.boneWidth,
      headRadius: sk.headRadius,
      isRage: isRage,
    );

    _drawElementAuraParticles(
      canvas: canvas,
      primary: primary,
      secondary: secondary,
      animTime: animTime,
      action: action,
      count: sk.auraParticleCount,
      particleSize: sk.auraParticleSize,
      speed: sk.auraParticleSpeed,
    );

    if (isShielded) {
      canvas.drawCircle(
        const Offset(0, -46),
        46,
        Paint()
          ..color = const Color(0xFFB87333).withValues(alpha: 0.35)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.5,
      );
    }
    if (isSlowed) {
      canvas.drawCircle(
        const Offset(0, -14),
        22,
        Paint()
          ..color = const Color(0xFF5CE1E6).withValues(alpha: 0.45)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5,
      );
    }
    if (isRooted) {
      final vinePaint = Paint()
        ..color = const Color(0xFF2E7D32)
        ..strokeWidth = 4.0
        ..style = PaintingStyle.stroke;
      canvas.drawArc(
        Rect.fromCenter(center: const Offset(0, -10), width: 38, height: 22),
        0,
        pi,
        false,
        vinePaint,
      );
      canvas.drawArc(
        Rect.fromCenter(center: const Offset(0, -22), width: 32, height: 18),
        0,
        pi,
        false,
        vinePaint,
      );
    }
    if (isWeakened) {
      canvas.drawCircle(
        const Offset(0, -88),
        6,
        Paint()..color = const Color(0xFF9B51E0),
      );
    }

    canvas.restore();
  }

  static void _drawSkeleton({
    required Canvas canvas,
    required Offset offset,
    required ActionType action,
    required double progress,
    required double animTime,
    required Color bodyColor,
    required Color auraColor,
    required double glowWidth,
    required double glowBlur,
    required double boneWidth,
    required double headRadius,
    required bool isRage,
  }) {
    canvas.save();
    canvas.translate(offset.dx, offset.dy);

    final breathe = sin(animTime * 5.0) * 2.0;

    Offset hip = Offset(0, -34 + breathe * 0.4);
    Offset shoulder = Offset(3, -64 + breathe);
    Offset head = Offset(4, -79 + breathe);

    Offset footL = const Offset(-13, 0);
    Offset kneeL = const Offset(-9, -17);
    Offset footR = const Offset(15, 0);
    Offset kneeR = const Offset(11, -17);

    Offset handL = Offset(18, -52 + breathe);
    Offset elbowL = Offset(9, -56 + breathe);
    Offset handR = Offset(22, -62 + breathe);
    Offset elbowR = Offset(12, -57 + breathe);

    switch (action) {
      case ActionType.idle:
        break;
      case ActionType.walk:
        final stride = sin(animTime * 14.0);
        hip = Offset(0, -33 + stride.abs() * 3);
        shoulder = Offset(7, -63 + stride.abs() * 3);
        head = Offset(9, -78 + stride.abs() * 3);
        footL = Offset(-16 * stride, -max(0, -stride) * 6);
        kneeL = Offset(-6 * stride + 4, -18);
        footR = Offset(16 * stride, -max(0, stride) * 6);
        kneeR = Offset(6 * stride + 4, -18);
        handL = Offset(14 - 10 * stride, -50);
        handR = Offset(16 + 10 * stride, -56);
        break;
      case ActionType.attack1:
        final thrust = sin(progress * pi);
        shoulder = Offset(8 + thrust * 6, -63);
        head = Offset(10 + thrust * 5, -78);
        handR = Offset(22 + thrust * 38, -64);
        elbowR = Offset(14 + thrust * 16, -63);
        handL = const Offset(4, -55);
        footR = const Offset(20, 0);
        break;
      case ActionType.attack2:
        final swing = sin(progress * pi);
        hip = Offset(-4, -36);
        shoulder = Offset(-8, -64);
        head = Offset(-7, -79);
        footR = Offset(15 + swing * 42, -10 - swing * 48);
        kneeR = Offset(10 + swing * 20, -24 - swing * 20);
        handR = Offset(18 + swing * 18, -56);
        handL = const Offset(-14, -54);
        break;
      case ActionType.attack3:
        final surge = sin(progress * pi);
        hip = Offset(6, -38 - surge * 6);
        shoulder = Offset(12, -67 - surge * 8);
        head = Offset(13, -82 - surge * 8);
        handR = Offset(26 + surge * 28, -76 - surge * 26);
        elbowR = Offset(18 + surge * 14, -68 - surge * 14);
        handL = Offset(20 + surge * 20, -56 - surge * 10);
        footR = const Offset(22, -4);
        footL = const Offset(-18, 0);
        break;
      case ActionType.dash:
        hip = const Offset(-6, -30);
        shoulder = const Offset(16, -54);
        head = const Offset(22, -67);
        footL = const Offset(-26, -4);
        footR = const Offset(8, -8);
        handL = const Offset(-18, -46);
        handR = const Offset(24, -48);
        break;
      case ActionType.skill2:
        final cast = sin(progress * pi);
        shoulder = Offset(10 * cast, -64);
        head = Offset(11 * cast, -79);
        handR = Offset(28 + cast * 24, -60);
        handL = Offset(26 + cast * 22, -52);
        break;
      case ActionType.rage:
        hip = const Offset(0, -32);
        shoulder = const Offset(0, -64);
        head = const Offset(0, -82);
        handL = const Offset(-22, -46);
        elbowL = const Offset(-14, -56);
        handR = const Offset(22, -46);
        elbowR = const Offset(14, -56);
        footL = const Offset(-20, 0);
        footR = const Offset(20, 0);
        break;
      case ActionType.hit:
        hip = const Offset(-6, -33);
        shoulder = const Offset(-14, -60);
        head = const Offset(-17, -74);
        handR = const Offset(8, -50);
        handL = const Offset(-6, -46);
        break;
      case ActionType.ko:
        hip = const Offset(-18, -8);
        shoulder = const Offset(-46, -12);
        head = const Offset(-58, -14);
        footL = const Offset(10, -2);
        kneeL = const Offset(-4, -5);
        footR = const Offset(22, -2);
        kneeR = const Offset(4, -6);
        handL = const Offset(-38, -2);
        elbowL = const Offset(-42, -7);
        handR = const Offset(-28, -4);
        elbowR = const Offset(-36, -10);
        break;
    }

    final glowPaint = Paint()
      ..color = auraColor.withValues(alpha: 0.72)
      ..strokeWidth = glowWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, glowBlur);

    final bonePaint = Paint()
      ..color = bodyColor
      ..strokeWidth = boneWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    void drawLimb(List<Offset> pts) {
      final path = Path()..moveTo(pts.first.dx, pts.first.dy);
      for (int i = 1; i < pts.length; i++) {
        path.lineTo(pts[i].dx, pts[i].dy);
      }
      canvas.drawPath(path, glowPaint);
      canvas.drawPath(path, bonePaint);
    }

    drawLimb([hip, kneeL, footL]);
    drawLimb([hip, kneeR, footR]);
    drawLimb([hip, shoulder]);
    drawLimb([shoulder, elbowL, handL]);
    drawLimb([shoulder, elbowR, handR]);

    canvas.drawCircle(
      head,
      headRadius + 0.5,
      Paint()
        ..color = auraColor.withValues(alpha: 0.75)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, glowBlur),
    );
    canvas.drawCircle(head, headRadius, Paint()..color = bodyColor);

    if (isRage && action != ActionType.ko) {
      canvas.drawCircle(head.translate(3.5, -1), 2.3, Paint()..color = const Color(0xFFFFEA00));
    }

    if (action == ActionType.attack1 || action == ActionType.attack2 || action == ActionType.attack3) {
      final arcAlpha = sin(progress * pi).clamp(0.0, 1.0);
      final arcRadius = action == ActionType.attack3 ? 46.0 : 34.0;
      canvas.drawArc(
        Rect.fromCircle(center: shoulder.translate(18, 6), radius: arcRadius),
        -0.9,
        1.8,
        false,
        Paint()
          ..color = auraColor.withValues(alpha: arcAlpha * 0.85)
          ..strokeWidth = action == ActionType.attack3 ? 7.5 : 4.5
          ..strokeCap = StrokeCap.round
          ..style = PaintingStyle.stroke,
      );
    }

    canvas.restore();
  }

  static void _drawElementAuraParticles({
    required Canvas canvas,
    required Color primary,
    required Color secondary,
    required double animTime,
    required ActionType action,
    required int count,
    required double particleSize,
    required double speed,
  }) {
    if (action == ActionType.ko) return;
    for (int i = 0; i < count; i++) {
      final phase = animTime * speed + i * 1.1;
      final px = sin(phase * 1.3) * 18 + (i.isEven ? 14 : -10);
      final py = -18 - ((phase * 18) % 68);
      final radius = particleSize + (i % 3) * 0.9;
      canvas.drawCircle(
        Offset(px, py),
        radius,
        Paint()..color = (i.isEven ? primary : secondary).withValues(alpha: 0.75),
      );
    }
  }
}

/// Rocky mound + huge outlined PLAYER1/PLAYER2 watermark behind stickman (matches Slide 5)
class ElementPreviewStickmanPainter extends CustomPainter {
  final String label;
  final ElementType element;
  final int facing;
  final double animTime;

  const ElementPreviewStickmanPainter({
    required this.label,
    required this.element,
    required this.facing,
    required this.animTime,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final mod = ModConfigService.instance;
    final sk = mod.stickman;
    final primary = mod.primaryColorOf(element);
    final w = size.width;
    final h = size.height;

    final rockTopY = h * 0.67;
    final stickScale = (min(w / 150.0, h / 210.0)).clamp(0.85, 2.15);

    // 1. Huge Outlined PLAYER1 / PLAYER2 watermark behind upper stickman
    final fontSize = (w * 0.22).clamp(24.0, 56.0);
    final strokeTp = TextPainter(
      text: TextSpan(
        text: label,
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: FontWeight.w900,
          letterSpacing: 1.5,
          foreground: Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3.2
            ..color = Colors.white.withValues(alpha: 0.45),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    final fillTp = TextPainter(
      text: TextSpan(
        text: label,
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: FontWeight.w900,
          letterSpacing: 1.5,
          color: Colors.black.withValues(alpha: 0.35),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    final labelPos = Offset(
      (w - strokeTp.width) / 2,
      (rockTopY - 96 * stickScale).clamp(6.0, h * 0.35),
    );
    fillTp.paint(canvas, labelPos);
    strokeTp.paint(canvas, labelPos);

    // 2. Wide, rugged rocky boulder mound (matches Slide 5)
    final moundPath = Path()
      ..moveTo(w * 0.04, h)
      ..lineTo(w * 0.06, rockTopY + h * 0.14)
      ..lineTo(w * 0.14, rockTopY + h * 0.03)
      ..lineTo(w * 0.30, rockTopY - 4)
      ..lineTo(w * 0.50, rockTopY - 8)
      ..lineTo(w * 0.72, rockTopY - 3)
      ..lineTo(w * 0.88, rockTopY + h * 0.04)
      ..lineTo(w * 0.95, rockTopY + h * 0.16)
      ..lineTo(w * 0.96, h)
      ..close();

    canvas.drawPath(
      moundPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [sk.pedestalTopColor, sk.pedestalBottomColor, Colors.black],
        ).createShader(Rect.fromLTWH(0, rockTopY - 10, w, h - rockTopY + 10)),
    );

    // Craggy rock facet highlights
    final ridgePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.12)
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;
    canvas.drawLine(Offset(w * 0.22, rockTopY + 10), Offset(w * 0.42, h * 0.86), ridgePaint);
    canvas.drawLine(Offset(w * 0.76, rockTopY + 8), Offset(w * 0.58, h * 0.90), ridgePaint);

    // Elemental top rim glow on the boulder
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.14, rockTopY + h * 0.03)
        ..lineTo(w * 0.30, rockTopY - 4)
        ..lineTo(w * 0.50, rockTopY - 8)
        ..lineTo(w * 0.72, rockTopY - 3)
        ..lineTo(w * 0.88, rockTopY + h * 0.04),
      Paint()
        ..color = primary.withValues(alpha: 0.72)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.2
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );

    // 3. Stickman standing on top of the boulder
    StickmanDrawHelper.drawStickman(
      canvas: canvas,
      footPos: Offset(w * 0.5, rockTopY - 4),
      scale: stickScale,
      element: element,
      facing: facing,
      action: ActionType.idle,
      actionProgress: 0.0,
      animTime: animTime,
    );
  }

  @override
  bool shouldRepaint(covariant ElementPreviewStickmanPainter oldDelegate) =>
      oldDelegate.element != element ||
      oldDelegate.animTime != animTime ||
      oldDelegate.facing != facing ||
      oldDelegate.label != label;
}
