import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import '../../../../core/constants/app_colors.dart';
import '../../domain/entities/game_cell.dart';
import '../../domain/entities/game_config.dart';

class ConcentricCircleBoard extends StatefulWidget {
  final GameConfig config;
  final List<GameCell> cells;
  final bool isPaused;
  final ValueChanged<GameCell> onCellTapped;

  const ConcentricCircleBoard({
    super.key,
    required this.config,
    required this.cells,
    required this.isPaused,
    required this.onCellTapped,
  });

  @override
  State<ConcentricCircleBoard> createState() => _ConcentricCircleBoardState();
}

class _ConcentricCircleBoardState extends State<ConcentricCircleBoard>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  final ValueNotifier<double> _elapsedSec = ValueNotifier<double>(0.0);
  Duration _lastTick = Duration.zero;
  Size _boardSize = Size.zero;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick)..start();
  }

  void _onTick(Duration elapsed) {
    if (_lastTick == Duration.zero) {
      _lastTick = elapsed;
      return;
    }
    final dt = ((elapsed - _lastTick).inMicroseconds / 1000000.0).clamp(0.0, 0.05);
    _lastTick = elapsed;

    if (!widget.isPaused) {
      _elapsedSec.value += dt;
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _elapsedSec.dispose();
    super.dispose();
  }

  int _resolveRingCount() {
    if (widget.cells.isEmpty) return max(1, widget.config.ringCount);
    int maxRing = 0;
    for (final c in widget.cells) {
      if (c.ringIndex > maxRing) maxRing = c.ringIndex;
    }
    return maxRing + 1;
  }

  _RingGeometry _computeGeometry(Size size) {
    final ringCount = _resolveRingCount();
    final center = Offset(size.width / 2, size.height / 2);
    final minDim = min(size.width, size.height);
    final outerLimit = (minDim / 2) - 24;

    // Count items per ring to compute safe node radius
    final counts = List<int>.filled(ringCount, 0);
    for (final cell in widget.cells) {
      if (cell.ringIndex >= 0 && cell.ringIndex < ringCount) {
        counts[cell.ringIndex]++;
      }
    }

    final radii = List<double>.filled(ringCount, 0.0);
    if (ringCount == 1) {
      radii[0] = outerLimit * 0.65;
    } else {
      final minR = max(44.0, outerLimit * 0.28);
      final maxR = max(minR + 24.0, outerLimit * 0.90);
      final step = (maxR - minR) / (ringCount - 1);
      for (int i = 0; i < ringCount; i++) {
        radii[i] = minR + step * i;
      }
    }

    // Compute comfortable node radius so nodes never overlap radially or tangentially
    double radialLimit = ringCount > 1 ? (radii[1] - radii[0]) * 0.44 : 28.0;
    double tangentialLimit = 28.0;
    for (int i = 0; i < ringCount; i++) {
      final count = max(1, counts[i]);
      final circumference = 2 * pi * radii[i];
      final maxRForRing = (circumference / count) * 0.43;
      if (maxRForRing < tangentialLimit) tangentialLimit = maxRForRing;
    }
    final nodeRadius = min(26.0, min(radialLimit, tangentialLimit)).clamp(15.0, 26.0);

    return _RingGeometry(
      center: center,
      radii: radii,
      nodeRadius: nodeRadius,
      ringCount: ringCount,
    );
  }

  Offset _cellPosition(GameCell cell, _RingGeometry geo, double t) {
    final rIdx = cell.ringIndex.clamp(0, geo.ringCount - 1);
    final radius = geo.radii[rIdx];
    final dir = (widget.config.alternateRingDirections && rIdx.isOdd) ? -1.0 : 1.0;
    // Slight angular speed difference per ring adds engaging orbital motion
    final speedFactor = 1.0 - (rIdx * 0.12);
    final angle = cell.polarAngle + (t * widget.config.rotationSpeed * speedFactor * dir);
    return Offset(
      geo.center.dx + radius * cos(angle),
      geo.center.dy + radius * sin(angle),
    );
  }

  void _handleTapDown(TapDownDetails details) {
    if (widget.isPaused || _boardSize.isEmpty) return;
    final geo = _computeGeometry(_boardSize);
    final t = _elapsedSec.value;
    final tapPos = details.localPosition;
    final hitRadius = geo.nodeRadius + 9.0;

    GameCell? closest;
    double closestDist = double.infinity;

    for (final cell in widget.cells) {
      if (cell.isCompleted) continue;
      final pos = _cellPosition(cell, geo, t);
      final dist = (pos - tapPos).distance;
      if (dist <= hitRadius && dist < closestDist) {
        closestDist = dist;
        closest = cell;
      }
    }

    if (closest != null) {
      widget.onCellTapped(closest);
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final dim = min(constraints.maxWidth, constraints.maxHeight);
        _boardSize = Size(dim, dim);
        final geo = _computeGeometry(_boardSize);

        return Center(
          child: SizedBox(
            width: dim,
            height: dim,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: _handleTapDown,
              child: RepaintBoundary(
                child: CustomPaint(
                  size: _boardSize,
                  painter: _ConcentricCirclePainter(
                    elapsedSec: _elapsedSec,
                    cells: widget.cells,
                    config: widget.config,
                    geometry: geo,
                    positionBuilder: _cellPosition,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _RingGeometry {
  final Offset center;
  final List<double> radii;
  final double nodeRadius;
  final int ringCount;

  const _RingGeometry({
    required this.center,
    required this.radii,
    required this.nodeRadius,
    required this.ringCount,
  });
}

class _ConcentricCirclePainter extends CustomPainter {
  final ValueNotifier<double> elapsedSec;
  final List<GameCell> cells;
  final GameConfig config;
  final _RingGeometry geometry;
  final Offset Function(GameCell, _RingGeometry, double) positionBuilder;

  _ConcentricCirclePainter({
    required this.elapsedSec,
    required this.cells,
    required this.config,
    required this.geometry,
    required this.positionBuilder,
  }) : super(repaint: elapsedSec);

  @override
  void paint(Canvas canvas, Size size) {
    final t = elapsedSec.value;

    // 1. Draw concentric orbital ring guides
    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = AppColors.primary.withValues(alpha: 0.22);

    for (final r in geometry.radii) {
      canvas.drawCircle(geometry.center, r, ringPaint);
    }

    // 2. Draw center peripheral-vision focus anchor
    final anchorGlow = Paint()
      ..color = AppColors.primary.withValues(alpha: 0.18)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(geometry.center, 10, anchorGlow);

    final anchorDot = Paint()
      ..color = AppColors.primary
      ..style = PaintingStyle.fill;
    canvas.drawCircle(geometry.center, 4, anchorDot);

    // 3. Draw active circular digit nodes
    final shadowPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.28)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);

    for (final cell in cells) {
      if (cell.isCompleted) continue;

      final pos = positionBuilder(cell, geometry, t);
      final r = geometry.nodeRadius;

      // Shadow
      canvas.drawCircle(pos + const Offset(0, 2.5), r, shadowPaint);

      // Node fill
      final fillPaint = Paint()
        ..color = cell.color
        ..style = PaintingStyle.fill;
      canvas.drawCircle(pos, r, fillPaint);

      // Subtle rim highlight
      final rimPaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.28)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4;
      canvas.drawCircle(pos, r, rimPaint);

      // Text
      final textColor =
          ThemeData.estimateBrightnessForColor(cell.color) == Brightness.dark
              ? Colors.white
              : Colors.black87;

      final fontSize = (r * (cell.displayText.length > 2 ? 0.72 : 0.92))
          .clamp(12.0, 21.0);

      final textPainter = TextPainter(
        text: TextSpan(
          text: cell.displayText,
          style: TextStyle(
            color: textColor,
            fontSize: fontSize,
            fontWeight: FontWeight.bold,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      canvas.save();
      canvas.translate(pos.dx, pos.dy);
      if (cell.distractorAngle != 0.0) {
        canvas.rotate(cell.distractorAngle);
      }
      textPainter.paint(
        canvas,
        Offset(-textPainter.width / 2, -textPainter.height / 2),
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConcentricCirclePainter oldDelegate) {
    return oldDelegate.cells != cells ||
        oldDelegate.config != config ||
        oldDelegate.geometry.nodeRadius != geometry.nodeRadius;
  }
}
