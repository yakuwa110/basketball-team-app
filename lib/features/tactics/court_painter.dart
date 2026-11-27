import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import 'tactic_models.dart';

/// ハーフコート（上エンドライン・下センターライン）／オールコート（1800x1000比率）描画 Painter
class BasketballCourtPainter extends CustomPainter {
  final String courtType; // 'half' | 'full'
  final List<BoardStroke> strokes;
  final BoardStroke? activeStroke;
  final bool showStrokes;

  const BasketballCourtPainter({
    required this.courtType,
    required this.strokes,
    this.activeStroke,
    this.showStrokes = true,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final bgPaint = Paint()..color = AppColors.courtWood;
    final outerRect = Rect.fromLTWH(0, 0, size.width, size.height);
    canvas.drawRRect(RRect.fromRectAndRadius(outerRect, const Radius.circular(10)), bgPaint);

    final linePaint = Paint()
      ..color = AppColors.courtLine
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;

    const pad = 12.0;
    final courtRect = Rect.fromLTRB(pad, pad, size.width - pad, size.height - pad);
    canvas.drawRect(courtRect, linePaint);

    if (courtType == 'full') {
      _drawFullCourt(canvas, courtRect, linePaint);
    } else {
      _drawHalfCourt(canvas, courtRect, linePaint);
    }

    if (showStrokes) {
      for (final stroke in strokes) {
        _drawStroke(canvas, size, stroke);
      }
    }
    if (activeStroke != null) {
      _drawStroke(canvas, size, activeStroke!);
    }
  }

  /// オールコート描画（W1800 x H1000 基準・FIBA実寸プロポーション）
  void _drawFullCourt(Canvas canvas, Rect r, Paint paint) {
    final cx = r.center.dx;
    final cy = r.center.dy;
    final w = r.width;
    final h = r.height;

    canvas.drawLine(Offset(cx, r.top), Offset(cx, r.bottom), paint);
    canvas.drawCircle(Offset(cx, cy), h * 0.12, paint);

    final boardOffset = w * (1.20 / 28.0);
    final hoopOffset = w * (1.575 / 28.0);
    final paintDepth = w * (5.80 / 28.0);
    final paintHalfH = h * (2.45 / 15.0);
    final ftRadius = h * (1.65 / 15.0);
    final noChargeR = h * (1.25 / 15.0);
    final tpRadius = h * (6.75 / 15.0);
    final tpSideOffset = h * (6.60 / 15.0);
    final tpStraightDx = math.sqrt(math.max(0.0, tpRadius * tpRadius - tpSideOffset * tpSideOffset));

    final singleMarkPositions = [1.75, 3.85, 4.70];
    final markTickLen = h * 0.016;
    final blockPaint = Paint()
      ..color = AppColors.courtLine
      ..style = PaintingStyle.fill;

    final ringPaint = Paint()
      ..color = AppColors.accentOrange
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4;

    // 左側コート
    final leftPaintRect = Rect.fromLTRB(r.left, cy - paintHalfH, r.left + paintDepth, cy + paintHalfH);
    canvas.drawRect(leftPaintRect, paint);

    for (final m in singleMarkPositions) {
      final mx = r.left + w * (m / 28.0);
      canvas.drawLine(Offset(mx, cy - paintHalfH), Offset(mx, cy - paintHalfH - markTickLen), paint);
      canvas.drawLine(Offset(mx, cy + paintHalfH), Offset(mx, cy + paintHalfH + markTickLen), paint);
    }
    final leftBlockStart = r.left + w * (2.60 / 28.0);
    final leftBlockEnd = r.left + w * (3.00 / 28.0);
    canvas.drawRect(Rect.fromLTRB(leftBlockStart, cy - paintHalfH - markTickLen, leftBlockEnd, cy - paintHalfH), blockPaint);
    canvas.drawRect(Rect.fromLTRB(leftBlockStart, cy + paintHalfH, leftBlockEnd, cy + paintHalfH + markTickLen), blockPaint);

    canvas.drawArc(
      Rect.fromCircle(center: Offset(leftPaintRect.right, cy), radius: ftRadius),
      -math.pi / 2,
      math.pi,
      false,
      paint,
    );

    final leftBoardX = r.left + boardOffset;
    final leftHoopX = r.left + hoopOffset;
    canvas.drawLine(Offset(leftBoardX, cy - h * 0.06), Offset(leftBoardX, cy + h * 0.06), paint..strokeWidth = 3.0);
    paint.strokeWidth = 2.2;

    canvas.drawLine(Offset(leftBoardX, cy - noChargeR), Offset(leftHoopX, cy - noChargeR), paint);
    canvas.drawLine(Offset(leftBoardX, cy + noChargeR), Offset(leftHoopX, cy + noChargeR), paint);
    canvas.drawArc(
      Rect.fromCircle(center: Offset(leftHoopX, cy), radius: noChargeR),
      -math.pi / 2,
      math.pi,
      false,
      paint,
    );

    final leftJoinX = leftHoopX + tpStraightDx;
    final leftTpPath = Path()
      ..moveTo(r.left, cy - tpSideOffset)
      ..lineTo(leftJoinX, cy - tpSideOffset)
      ..arcToPoint(
        Offset(leftJoinX, cy + tpSideOffset),
        radius: Radius.circular(tpRadius),
        clockwise: true,
      )
      ..lineTo(r.left, cy + tpSideOffset);
    canvas.drawPath(leftTpPath, paint);
    canvas.drawCircle(Offset(leftHoopX, cy), 7, ringPaint);

    // 右側コート
    final rightPaintRect = Rect.fromLTRB(r.right - paintDepth, cy - paintHalfH, r.right, cy + paintHalfH);
    canvas.drawRect(rightPaintRect, paint);

    for (final m in singleMarkPositions) {
      final mx = r.right - w * (m / 28.0);
      canvas.drawLine(Offset(mx, cy - paintHalfH), Offset(mx, cy - paintHalfH - markTickLen), paint);
      canvas.drawLine(Offset(mx, cy + paintHalfH), Offset(mx, cy + paintHalfH + markTickLen), paint);
    }
    final rightBlockStart = r.right - w * (3.00 / 28.0);
    final rightBlockEnd = r.right - w * (2.60 / 28.0);
    canvas.drawRect(Rect.fromLTRB(rightBlockStart, cy - paintHalfH - markTickLen, rightBlockEnd, cy - paintHalfH), blockPaint);
    canvas.drawRect(Rect.fromLTRB(rightBlockStart, cy + paintHalfH, rightBlockEnd, cy + paintHalfH + markTickLen), blockPaint);

    canvas.drawArc(
      Rect.fromCircle(center: Offset(rightPaintRect.left, cy), radius: ftRadius),
      math.pi / 2,
      math.pi,
      false,
      paint,
    );

    final rightBoardX = r.right - boardOffset;
    final rightHoopX = r.right - hoopOffset;
    canvas.drawLine(Offset(rightBoardX, cy - h * 0.06), Offset(rightBoardX, cy + h * 0.06), paint..strokeWidth = 3.0);
    paint.strokeWidth = 2.2;

    canvas.drawLine(Offset(rightBoardX, cy - noChargeR), Offset(rightHoopX, cy - noChargeR), paint);
    canvas.drawLine(Offset(rightBoardX, cy + noChargeR), Offset(rightHoopX, cy + noChargeR), paint);
    canvas.drawArc(
      Rect.fromCircle(center: Offset(rightHoopX, cy), radius: noChargeR),
      math.pi / 2,
      math.pi,
      false,
      paint,
    );

    final rightJoinX = rightHoopX - tpStraightDx;
    final rightTpPath = Path()
      ..moveTo(r.right, cy - tpSideOffset)
      ..lineTo(rightJoinX, cy - tpSideOffset)
      ..arcToPoint(
        Offset(rightJoinX, cy + tpSideOffset),
        radius: Radius.circular(tpRadius),
        clockwise: false,
      )
      ..lineTo(r.right, cy + tpSideOffset);
    canvas.drawPath(rightTpPath, paint);
    canvas.drawCircle(Offset(rightHoopX, cy), 7, ringPaint);
  }

  /// ハーフコート描画（上：エンドライン / 下：センターライン・FIBA 15m x 14m 基準）
  void _drawHalfCourt(Canvas canvas, Rect r, Paint paint) {
    final cx = r.center.dx;
    final w = r.width;
    final h = r.height;

    final boardOffset = h * (1.20 / 14.0);
    final hoopOffset = h * (1.575 / 14.0);
    final paintDepth = h * (5.80 / 14.0);
    final paintHalfW = w * (2.45 / 15.0);
    final ftRadius = w * (1.65 / 15.0);
    final noChargeR = w * (1.25 / 15.0);
    final tpRadius = w * (6.75 / 15.0);
    final tpSideOffset = w * (6.60 / 15.0);
    final tpStraightDy = math.sqrt(math.max(0.0, tpRadius * tpRadius - tpSideOffset * tpSideOffset));

    final paintRect = Rect.fromLTRB(cx - paintHalfW, r.top, cx + paintHalfW, r.top + paintDepth);
    canvas.drawRect(paintRect, paint);

    final singleMarkPositions = [1.75, 3.85, 4.70];
    final markTickLen = w * 0.016;
    final blockPaint = Paint()
      ..color = AppColors.courtLine
      ..style = PaintingStyle.fill;

    for (final m in singleMarkPositions) {
      final my = r.top + h * (m / 14.0);
      canvas.drawLine(Offset(cx - paintHalfW, my), Offset(cx - paintHalfW - markTickLen, my), paint);
      canvas.drawLine(Offset(cx + paintHalfW, my), Offset(cx + paintHalfW + markTickLen, my), paint);
    }
    final blockTop = r.top + h * (2.60 / 14.0);
    final blockBottom = r.top + h * (3.00 / 14.0);
    canvas.drawRect(Rect.fromLTRB(cx - paintHalfW - markTickLen, blockTop, cx - paintHalfW, blockBottom), blockPaint);
    canvas.drawRect(Rect.fromLTRB(cx + paintHalfW, blockTop, cx + paintHalfW + markTickLen, blockBottom), blockPaint);

    canvas.drawArc(
      Rect.fromCircle(center: Offset(cx, paintRect.bottom), radius: ftRadius),
      0,
      math.pi,
      false,
      paint,
    );

    final boardY = r.top + boardOffset;
    final hoopY = r.top + hoopOffset;
    canvas.drawLine(Offset(cx - w * 0.06, boardY), Offset(cx + w * 0.06, boardY), paint..strokeWidth = 3.0);
    paint.strokeWidth = 2.2;

    canvas.drawLine(Offset(cx - noChargeR, boardY), Offset(cx - noChargeR, hoopY), paint);
    canvas.drawLine(Offset(cx + noChargeR, boardY), Offset(cx + noChargeR, hoopY), paint);
    canvas.drawArc(
      Rect.fromCircle(center: Offset(cx, hoopY), radius: noChargeR),
      0,
      math.pi,
      false,
      paint,
    );

    final joinY = hoopY + tpStraightDy;
    final tpPath = Path()
      ..moveTo(cx - tpSideOffset, r.top)
      ..lineTo(cx - tpSideOffset, joinY)
      ..arcToPoint(
        Offset(cx + tpSideOffset, joinY),
        radius: Radius.circular(tpRadius),
        clockwise: false,
      )
      ..lineTo(cx + tpSideOffset, r.top);
    canvas.drawPath(tpPath, paint);

    canvas.drawArc(
      Rect.fromCircle(center: Offset(cx, r.bottom), radius: w * (1.80 / 15.0)),
      math.pi,
      math.pi,
      false,
      paint,
    );

    final ringPaint = Paint()
      ..color = AppColors.accentOrange
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;
    canvas.drawCircle(Offset(cx, hoopY), 7.5, ringPaint);
  }

  void _drawStroke(Canvas canvas, Size size, BoardStroke stroke) {
    if (stroke.points.length < 2) return;
    final pts = stroke.points.map((p) => Offset(p.dx * size.width, p.dy * size.height)).toList();

    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = stroke.resolveColor();

    if (stroke.lineType == 'pass') {
      // 破線パスライン
      _drawDashedPolyline(canvas, pts, paint, dashLen: 8, gapLen: 6);
    } else if (stroke.lineType == 'dribble') {
      // ドリブル波線（ジグザグウェーブ）
      _drawWavePolyline(canvas, pts, paint);
    } else {
      // カッティング（実線矢印）・スクリーン（実線Tバー）・フリーハンド
      final path = Path()..moveTo(pts.first.dx, pts.first.dy);
      for (int i = 1; i < pts.length; i++) {
        path.lineTo(pts[i].dx, pts[i].dy);
      }
      canvas.drawPath(path, paint);
    }

    if (stroke.lineType == 'freehand') return;

    // 終点矢印またはスクリーンTバー（終端付近の方向ベクトルを計算）
    Offset p1 = pts[pts.length - 2];
    final Offset p2 = pts.last;
    for (int i = pts.length - 2; i >= 0; i--) {
      if ((p2 - pts[i]).distance > 6.0) {
        p1 = pts[i];
        break;
      }
    }
    final angle = math.atan2(p2.dy - p1.dy, p2.dx - p1.dx);

    if (stroke.lineType == 'screen') {
      final perp = angle + math.pi / 2;
      canvas.drawLine(
        Offset(p2.dx + math.cos(perp) * 13, p2.dy + math.sin(perp) * 13),
        Offset(p2.dx - math.cos(perp) * 13, p2.dy - math.sin(perp) * 13),
        paint..strokeWidth = 4.2,
      );
    } else {
      const arrowLen = 12.0;
      canvas.drawLine(
        p2,
        Offset(p2.dx - arrowLen * math.cos(angle - 0.5), p2.dy - arrowLen * math.sin(angle - 0.5)),
        paint,
      );
      canvas.drawLine(
        p2,
        Offset(p2.dx - arrowLen * math.cos(angle + 0.5), p2.dy - arrowLen * math.sin(angle + 0.5)),
        paint,
      );
    }
  }

  void _drawDashedPolyline(Canvas canvas, List<Offset> pts, Paint paint, {double dashLen = 8, double gapLen = 6}) {
    for (int i = 0; i < pts.length - 1; i++) {
      final start = pts[i];
      final end = pts[i + 1];
      final total = (end - start).distance;
      if (total == 0) continue;
      final dir = (end - start) / total;
      double dist = 0;
      while (dist < total) {
        final next = math.min(dist + dashLen, total);
        canvas.drawLine(start + dir * dist, start + dir * next, paint);
        dist += dashLen + gapLen;
      }
    }
  }

  void _drawWavePolyline(Canvas canvas, List<Offset> pts, Paint paint) {
    final path = Path()..moveTo(pts.first.dx, pts.first.dy);
    double accum = 0.0;
    for (int i = 0; i < pts.length - 1; i++) {
      final p0 = pts[i];
      final p1 = pts[i + 1];
      final segLen = (p1 - p0).distance;
      if (segLen == 0) continue;
      final dir = (p1 - p0) / segLen;
      final perp = Offset(-dir.dy, dir.dx);
      const step = 4.0;
      double d = 0;
      while (d < segLen) {
        d = math.min(d + step, segLen);
        accum += step;
        final base = p0 + dir * d;
        final waveOffset = (d >= segLen - 8) ? 0.0 : math.sin(accum * 0.45) * 4.5;
        final pt = base + perp * waveOffset;
        path.lineTo(pt.dx, pt.dy);
      }
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant BasketballCourtPainter oldDelegate) => true;
}
