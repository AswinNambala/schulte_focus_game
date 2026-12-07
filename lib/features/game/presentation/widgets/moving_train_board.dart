import 'dart:math';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import '../../../../core/constants/app_colors.dart';
import '../../domain/entities/game_cell.dart';
import '../../domain/entities/game_config.dart';

class MovingTrainBoard extends StatefulWidget {
  final GameConfig config;
  final List<GameCell> cells;
  final bool isPaused;
  final ValueChanged<GameCell> onCellTapped;

  const MovingTrainBoard({
    super.key,
    required this.config,
    required this.cells,
    required this.isPaused,
    required this.onCellTapped,
  });

  @override
  State<MovingTrainBoard> createState() => _MovingTrainBoardState();
}

class _MovingTrainBoardState extends State<MovingTrainBoard>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  final ValueNotifier<int> _frameNotifier = ValueNotifier<int>(0);
  Duration _lastTick = Duration.zero;

  Size _boardSize = Size.zero;
  Path? _trackPath;
  PathMetric? _trackMetric;
  double _trackLength = 0.0;
  double _headDistance = 0.0;

  // Maps cell.id -> smoothed distance behind head so tapped carriages
  // disappear and trailing carriages glide forward smoothly to close the gap.
  final Map<String, double> _smoothedLagByCellId = {};
  double _carriageSpacing = 44.0;
  double _carriageRadius = 20.0;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick)..start();
  }

  @override
  void didUpdateWidget(covariant MovingTrainBoard oldWidget) {
    super.didUpdateWidget(oldWidget);
    // If cells were regenerated (restart), reset train positions
    if (oldWidget.cells.length != widget.cells.length ||
        (widget.cells.isNotEmpty &&
            oldWidget.cells.isNotEmpty &&
            oldWidget.cells.first.id != widget.cells.first.id)) {
      _smoothedLagByCellId.clear();
      _headDistance = 0.0;
    }
  }

  void _rebuildTrackIfNeeded(Size size) {
    if (size == _boardSize && _trackMetric != null) return;
    _boardSize = size;

    final pad = 34.0;
    final rect = Rect.fromLTWH(
      pad,
      pad,
      max(80.0, size.width - pad * 2),
      max(80.0, size.height - pad * 2),
    );
    final cornerR = min(rect.width, rect.height) * 0.38;

    final path = Path()
      ..addRRect(RRect.fromRectAndRadius(rect, Radius.circular(cornerR)));

    final metrics = path.computeMetrics().toList();
    if (metrics.isNotEmpty) {
      _trackPath = path;
      _trackMetric = metrics.first;
      _trackLength = _trackMetric!.length;

      // Fit all initial carriages comfortably around <= 88% of the loop
      final totalCars = max(1, widget.cells.length);
      final maxSpacing = (_trackLength * 0.88) / totalCars;
      _carriageSpacing = maxSpacing.clamp(30.0, 52.0);
      _carriageRadius = (_carriageSpacing * 0.43).clamp(14.5, 22.0);
    }
  }

  void _onTick(Duration elapsed) {
    if (_lastTick == Duration.zero) {
      _lastTick = elapsed;
      return;
    }
    final dt = ((elapsed - _lastTick).inMicroseconds / 1000000.0).clamp(0.0, 0.05);
    _lastTick = elapsed;

    if (widget.isPaused || _trackLength <= 0) return;

    // 1. Advance locomotive continuously around the closed loop
    _headDistance = (_headDistance + widget.config.motionSpeed * dt) % _trackLength;

    // 2. Smoothly close gaps whenever a carriage is removed (isCompleted == true)
    final activeCells = widget.cells.where((c) => !c.isCompleted).toList();
    final lerpFactor = 1.0 - exp(-10.0 * dt);

    for (int i = 0; i < activeCells.length; i++) {
      final cell = activeCells[i];
      final targetLag = i * _carriageSpacing;
      final currentLag = _smoothedLagByCellId[cell.id];
      if (currentLag == null) {
        _smoothedLagByCellId[cell.id] = targetLag;
      } else {
        _smoothedLagByCellId[cell.id] =
            currentLag + (targetLag - currentLag) * lerpFactor;
      }
    }

    // Remove completed IDs from tracking map
    _smoothedLagByCellId.removeWhere(
      (id, _) => !activeCells.any((c) => c.id == id),
    );

    _frameNotifier.value++;
  }

  Tangent? _carriageTangent(GameCell cell, int activeIndex) {
    if (_trackMetric == null || _trackLength <= 0) return null;
    final lag = _smoothedLagByCellId[cell.id] ?? (activeIndex * _carriageSpacing);
    double dist = (_headDistance - lag) % _trackLength;
    if (dist < 0) dist += _trackLength;
    return _trackMetric!.getTangentForOffset(dist);
  }

  void _handleTapDown(TapDownDetails details) {
    if (widget.isPaused || _trackMetric == null) return;
    final tapPos = details.localPosition;
    final hitRadius = _carriageRadius + 10.0;

    final activeCells = widget.cells.where((c) => !c.isCompleted).toList();
    GameCell? closest;
    double closestDist = double.infinity;

    for (int i = 0; i < activeCells.length; i++) {
      final cell = activeCells[i];
      final tangent = _carriageTangent(cell, i);
      if (tangent == null) continue;
      final dist = (tangent.position - tapPos).distance;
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
  void dispose() {
    _ticker.dispose();
    _frameNotifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final height = constraints.maxHeight;
        final size = Size(width, height);
        _rebuildTrackIfNeeded(size);

        return SizedBox(
          width: width,
          height: height,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: _handleTapDown,
            child: RepaintBoundary(
              child: CustomPaint(
                size: size,
                painter: _MovingTrainPainter(
                  repaint: _frameNotifier,
                  trackPath: _trackPath,
                  trackMetric: _trackMetric,
                  trackLength: _trackLength,
                  activeCells: widget.cells.where((c) => !c.isCompleted).toList(),
                  carriageRadius: _carriageRadius,
                  tangentBuilder: _carriageTangent,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _MovingTrainPainter extends CustomPainter {
  final Path? trackPath;
  final PathMetric? trackMetric;
  final double trackLength;
  final List<GameCell> activeCells;
  final double carriageRadius;
  final Tangent? Function(GameCell, int) tangentBuilder;

  _MovingTrainPainter({
    required super.repaint,
    required this.trackPath,
    required this.trackMetric,
    required this.trackLength,
    required this.activeCells,
    required this.carriageRadius,
    required this.tangentBuilder,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (trackPath == null || trackMetric == null || trackLength <= 0) return;

    // 1. Draw railway sleepers (ties)
    final sleeperPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.10)
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;

    const sleeperStep = 14.0;
    for (double d = 0; d < trackLength; d += sleeperStep) {
      final t = trackMetric!.getTangentForOffset(d);
      if (t == null) continue;
      final normal = Offset(-t.vector.dy, t.vector.dx);
      canvas.drawLine(
        t.position - normal * 7,
        t.position + normal * 7,
        sleeperPaint,
      );
    }

    // 2. Draw outer track rail
    final railPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0
      ..color = AppColors.primary.withValues(alpha: 0.30);
    canvas.drawPath(trackPath!, railPaint);

    // Compute positions of all active carriages
    final positions = <Tangent>[];
    for (int i = 0; i < activeCells.length; i++) {
      final t = tangentBuilder(activeCells[i], i);
      if (t != null) positions.add(t);
    }

    // 3. Draw couplers connecting adjacent carriages
    final couplerPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.45)
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round;

    for (int i = 0; i < positions.length - 1; i++) {
      final p1 = positions[i].position;
      final p2 = positions[i + 1].position;
      // Only connect when close enough (avoid drawing across loop wrap if huge)
      if ((p1 - p2).distance < carriageRadius * 4.5) {
        canvas.drawLine(p1, p2, couplerPaint);
      }
    }

    // 4. Draw each carriage (draw from tail to head so locomotive sits on top)
    final shadowPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.30)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);

    for (int i = positions.length - 1; i >= 0; i--) {
      final cell = activeCells[i];
      final t = positions[i];
      final isLocomotive = i == 0;
      final carW = carriageRadius * (isLocomotive ? 2.15 : 1.95);
      final carH = carriageRadius * 1.75;

      canvas.save();
      canvas.translate(t.position.dx, t.position.dy);
      canvas.rotate(-t.angle);

      final carRect = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset.zero, width: carW, height: carH),
        Radius.circular(isLocomotive ? 11 : 8),
      );

      // Shadow
      canvas.drawRRect(carRect.shift(const Offset(0, 2.5)), shadowPaint);

      // Carriage body
      final bodyPaint = Paint()
        ..color = cell.color
        ..style = PaintingStyle.fill;
      canvas.drawRRect(carRect, bodyPaint);

      // Border (gold accent on locomotive head)
      final borderPaint = Paint()
        ..color = isLocomotive
            ? Colors.amberAccent.withValues(alpha: 0.9)
            : Colors.white.withValues(alpha: 0.32)
        ..style = PaintingStyle.stroke
        ..strokeWidth = isLocomotive ? 2.2 : 1.3;
      canvas.drawRRect(carRect, borderPaint);

      // Small headlight dot on locomotive front
      if (isLocomotive) {
        final lightPaint = Paint()..color = Colors.amberAccent;
        canvas.drawCircle(Offset(carW / 2 - 3, 0), 3.0, lightPaint);
      }

      canvas.restore();

      // Draw upright text (or distractor angle) centered on carriage
      final textColor =
          ThemeData.estimateBrightnessForColor(cell.color) == Brightness.dark
              ? Colors.white
              : Colors.black87;
      final fontSize =
          (carriageRadius * (cell.displayText.length > 2 ? 0.72 : 0.94))
              .clamp(11.5, 20.0);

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
      canvas.translate(t.position.dx, t.position.dy);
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
  bool shouldRepaint(covariant _MovingTrainPainter oldDelegate) {
    return oldDelegate.activeCells.length != activeCells.length ||
        oldDelegate.carriageRadius != carriageRadius;
  }
}
