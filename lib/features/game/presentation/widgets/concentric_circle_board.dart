import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import '../../domain/entities/game_cell.dart';
import '../../domain/entities/game_config.dart';

class ConcentricCircleBoard extends StatefulWidget {
  final GameConfig config;
  final List<GameCell> cells;
  final bool isPaused;
  final double speedMultiplier;
  final String? lastCorrectCellId;
  final int correctTapSeq;
  final String? lastWrongCellId;
  final int wrongTapSeq;
  final ValueChanged<GameCell> onCellTapped;

  const ConcentricCircleBoard({
    super.key,
    required this.config,
    required this.cells,
    required this.isPaused,
    this.speedMultiplier = 1.0,
    this.lastCorrectCellId,
    this.correctTapSeq = 0,
    this.lastWrongCellId,
    this.wrongTapSeq = 0,
    required this.onCellTapped,
  });

  @override
  State<ConcentricCircleBoard> createState() => _ConcentricCircleBoardState();
}

class _RingBurst {
  final Offset pos;
  final Color color;
  double age = 0.0;
  _RingBurst({required this.pos, required this.color});
}

class _ConcentricCircleBoardState extends State<ConcentricCircleBoard>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  final ValueNotifier<double> _phaseSec = ValueNotifier<double>(0.0);
  Duration _lastTick = Duration.zero;
  Size _boardSize = Size.zero;

  final List<_RingBurst> _bursts = [];
  int _lastSeenCorrectSeq = 0;
  int _lastSeenWrongSeq = 0;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick)..start();
  }

  @override
  void didUpdateWidget(covariant ConcentricCircleBoard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_boardSize.isEmpty) {
      if (widget.correctTapSeq != _lastSeenCorrectSeq &&
          widget.lastCorrectCellId != null) {
        _lastSeenCorrectSeq = widget.correctTapSeq;
        _spawnBurstForCell(widget.lastCorrectCellId!, const Color(0xFF22C55E));
      }
      if (widget.wrongTapSeq != _lastSeenWrongSeq &&
          widget.lastWrongCellId != null) {
        _lastSeenWrongSeq = widget.wrongTapSeq;
        _spawnBurstForCell(widget.lastWrongCellId!, const Color(0xFFEF4444));
      }
    }
  }

  void _spawnBurstForCell(String cellId, Color color) {
    final cell = widget.cells.where((c) => c.id == cellId).firstOrNull;
    if (cell == null) return;
    final geo = _computeGeometry(_boardSize);
    final pos = _cellPosition(cell, geo, _phaseSec.value);
    _bursts.add(_RingBurst(pos: pos, color: color));
  }

  void _onTick(Duration elapsed) {
    if (_lastTick == Duration.zero) {
      _lastTick = elapsed;
      return;
    }
    final dt = ((elapsed - _lastTick).inMicroseconds / 1000000.0).clamp(0.0, 0.05);
    _lastTick = elapsed;

    if (!widget.isPaused) {
      _phaseSec.value += dt * widget.speedMultiplier;
      for (final b in _bursts) {
        b.age += dt;
      }
      _bursts.removeWhere((b) => b.age >= 0.45);
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _phaseSec.dispose();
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
    final outerLimit = (minDim / 2) - 22;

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
      final minR = max(46.0, outerLimit * 0.30);
      final maxR = max(minR + 28.0, outerLimit * 0.90);
      final step = (maxR - minR) / (ringCount - 1);
      for (int i = 0; i < ringCount; i++) {
        radii[i] = minR + step * i;
      }
    }

    double radialLimit = ringCount > 1 ? (radii[1] - radii[0]) * 0.43 : 27.0;
    double tangentialLimit = 27.0;
    for (int i = 0; i < ringCount; i++) {
      final count = max(1, counts[i]);
      final circumference = 2 * pi * radii[i];
      final maxRForRing = (circumference / count) * 0.42;
      if (maxRForRing < tangentialLimit) tangentialLimit = maxRForRing;
    }
    final nodeRadius =
        min(25.0, min(radialLimit, tangentialLimit)).clamp(15.0, 25.0);

    return _RingGeometry(
      center: center,
      radii: radii,
      nodeRadius: nodeRadius,
      ringCount: ringCount,
    );
  }

  double _ringDirection(int ringIndex) {
    // Always alternate opposite directions between rings for hypnotic readability
    return ringIndex.isOdd ? -1.0 : 1.0;
  }

  Offset _cellPosition(GameCell cell, _RingGeometry geo, double t) {
    final rIdx = cell.ringIndex.clamp(0, geo.ringCount - 1);
    final radius = geo.radii[rIdx];
    final dir = _ringDirection(rIdx);
    final speedFactor = 1.0 - (rIdx * 0.10);
    final angle =
        cell.polarAngle + (t * widget.config.rotationSpeed * speedFactor * dir);
    return Offset(
      geo.center.dx + radius * cos(angle),
      geo.center.dy + radius * sin(angle),
    );
  }

  void _handleTapDown(TapDownDetails details) {
    if (widget.isPaused || _boardSize.isEmpty) return;
    final geo = _computeGeometry(_boardSize);
    final t = _phaseSec.value;
    final tapPos = details.localPosition;
    final hitRadius = geo.nodeRadius + 10.0;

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
                    phaseSec: _phaseSec,
                    cells: widget.cells,
                    config: widget.config,
                    geometry: geo,
                    bursts: _bursts,
                    ringDirection: _ringDirection,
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
  final ValueNotifier<double> phaseSec;
  final List<GameCell> cells;
  final GameConfig config;
  final _RingGeometry geometry;
  final List<_RingBurst> bursts;
  final double Function(int) ringDirection;
  final Offset Function(GameCell, _RingGeometry, double) positionBuilder;

  _ConcentricCirclePainter({
    required this.phaseSec,
    required this.cells,
    required this.config,
    required this.geometry,
    required this.bursts,
    required this.ringDirection,
    required this.positionBuilder,
  }) : super(repaint: phaseSec);

  @override
  void paint(Canvas canvas, Size size) {
    final t = phaseSec.value;
    final center = geometry.center;
    final maxR = geometry.radii.isNotEmpty ? geometry.radii.last : size.width * 0.4;

    // 1. Faint violet-to-cyan radial glow behind the rings
    final bgGlow = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFF7C3AED).withValues(alpha: 0.16),
          const Color(0xFF06B6D4).withValues(alpha: 0.08),
          Colors.transparent,
        ],
        stops: const [0.0, 0.55, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: maxR + 26));
    canvas.drawCircle(center, maxR + 26, bgGlow);

    // 2. Draw orbital rings + curved directional motion arcs & arrowheads
    for (int i = 0; i < geometry.radii.length; i++) {
      final r = geometry.radii[i];
      final dir = ringDirection(i);
      final ringColor =
          i.isEven ? const Color(0xFF818CF8) : const Color(0xFF22D3EE);

      final ringPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = ringColor.withValues(alpha: 0.22);
      canvas.drawCircle(center, r, ringPaint);

      // Draw 3 motion-trail arcs with arrowheads matching this ring's exact CW / CCW speed
      final speedFactor = 1.0 - (i * 0.10);
      final arcPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round
        ..color = ringColor.withValues(alpha: 0.55);

      for (int a = 0; a < 3; a++) {
        final baseAngle =
            (a * 2 * pi / 3) + (t * config.rotationSpeed * speedFactor * dir);
        const sweep = 0.34;
        final startAngle = dir > 0 ? baseAngle - sweep : baseAngle;
        canvas.drawArc(
          Rect.fromCircle(center: center, radius: r),
          startAngle,
          sweep,
          false,
          arcPaint,
        );

        // Arrowhead at the leading tip pointing strictly CW (+1) or CCW (-1)
        final tip = Offset(
          center.dx + r * cos(baseAngle),
          center.dy + r * sin(baseAngle),
        );
        final tangentAngle = baseAngle + (dir > 0 ? pi / 2 : -pi / 2);
        const arrowLen = 6.5;
        final p1 = tip -
            Offset(
              cos(tangentAngle - 0.52) * arrowLen,
              sin(tangentAngle - 0.52) * arrowLen,
            );
        final p2 = tip -
            Offset(
              cos(tangentAngle + 0.52) * arrowLen,
              sin(tangentAngle + 0.52) * arrowLen,
            );
        canvas.drawLine(tip, p1, arcPaint);
        canvas.drawLine(tip, p2, arcPaint);
      }
    }

    // 3. Center eye-anchor glowing dot
    canvas.drawCircle(
      center,
      12,
      Paint()..color = const Color(0xFF22D3EE).withValues(alpha: 0.18),
    );
    canvas.drawCircle(
      center,
      4.5,
      Paint()..color = const Color(0xFF22D3EE),
    );

    // 4. Draw tap bursts (green just-tapped highlight / red wrong-tap ripple)
    for (final b in bursts) {
      final p = (b.age / 0.45).clamp(0.0, 1.0);
      final burstR = geometry.nodeRadius * (1.0 + p * 0.9);
      final burstPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.0 * (1.0 - p)
        ..color = b.color.withValues(alpha: (1.0 - p) * 0.85);
      canvas.drawCircle(b.pos, burstR, burstPaint);
    }

    // 5. Draw active circular digit tiles
    final shadowPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.35)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);

    for (final cell in cells) {
      if (cell.isCompleted) continue;

      final pos = positionBuilder(cell, geometry, t);
      final r = geometry.nodeRadius;
      final ringAccent = cell.ringIndex.isEven
          ? const Color(0xFF818CF8)
          : const Color(0xFF22D3EE);
      final tileColor = config.colorCells
          ? Color.alphaBlend(
              cell.color.withValues(alpha: 0.24),
              const Color(0xFF161B2E),
            )
          : const Color(0xFF161B2E);

      canvas.drawCircle(pos + const Offset(0, 2.5), r, shadowPaint);
      canvas.drawCircle(pos, r, Paint()..color = tileColor);

      canvas.drawCircle(
        pos,
        r,
        Paint()
          ..color = (config.colorCells ? cell.color : ringAccent)
              .withValues(alpha: 0.72)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6,
      );

      final fontSize = (r * (cell.displayText.length > 2 ? 0.72 : 0.92))
          .clamp(12.0, 20.0);

      final textPainter = TextPainter(
        text: TextSpan(
          text: cell.displayText,
          style: TextStyle(
            color: Colors.white,
            fontSize: fontSize,
            fontWeight: FontWeight.w800,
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
