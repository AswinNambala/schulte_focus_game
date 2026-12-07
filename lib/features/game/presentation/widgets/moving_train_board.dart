import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import '../../domain/entities/game_cell.dart';
import '../../domain/entities/game_config.dart';

/// Multi-lane horizontal Moving Train board:
/// - 3 to 5 horizontal tracks sliding in alternating directions (left, right, left, right...)
/// - Connected rounded train car tiles with small connector links & motion-blur trails
/// - Direction arrows at lane edges
/// - Tapping the target car shows a green burst, removes the car, and trailing cars
///   smoothly close the gap without stopping.
class MovingTrainBoard extends StatefulWidget {
  final GameConfig config;
  final List<GameCell> cells;
  final bool isPaused;
  final double speedMultiplier;
  final String? lastCorrectCellId;
  final int correctTapSeq;
  final String? lastWrongCellId;
  final int wrongTapSeq;
  final ValueChanged<GameCell> onCellTapped;

  const MovingTrainBoard({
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
  State<MovingTrainBoard> createState() => _MovingTrainBoardState();
}

class _TrainFeedback {
  final Offset pos;
  final Color color;
  double age = 0.0;
  _TrainFeedback({required this.pos, required this.color});
}

class _MovingTrainBoardState extends State<MovingTrainBoard>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  final ValueNotifier<int> _frameNotifier = ValueNotifier<int>(0);
  Duration _lastTick = Duration.zero;

  Size _boardSize = Size.zero;
  int _laneCount = 5;
  List<double> _laneOffsets = [];
  final Map<String, int> _cellLaneMap = {};
  final Map<String, double> _smoothedSlotX = {};
  final List<_TrainFeedback> _feedbacks = [];

  int _lastSeenCorrectSeq = 0;
  int _lastSeenWrongSeq = 0;
  String? _flashingWrongCellId;
  double _wrongFlashRemaining = 0.0;

  @override
  void initState() {
    super.initState();
    _assignLanes();
    _ticker = createTicker(_onTick)..start();
  }

  @override
  void didUpdateWidget(covariant MovingTrainBoard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.cells.length != widget.cells.length ||
        (widget.cells.isNotEmpty &&
            oldWidget.cells.isNotEmpty &&
            oldWidget.cells.first.id != widget.cells.first.id)) {
      _assignLanes();
      _smoothedSlotX.clear();
    }

    if (!_boardSize.isEmpty) {
      if (widget.correctTapSeq != _lastSeenCorrectSeq &&
          widget.lastCorrectCellId != null) {
        _lastSeenCorrectSeq = widget.correctTapSeq;
        final pos = _currentCellCenter(widget.lastCorrectCellId!);
        if (pos != null) {
          _feedbacks.add(_TrainFeedback(pos: pos, color: const Color(0xFF22C55E)));
        }
      }
      if (widget.wrongTapSeq != _lastSeenWrongSeq &&
          widget.lastWrongCellId != null) {
        _lastSeenWrongSeq = widget.wrongTapSeq;
        _flashingWrongCellId = widget.lastWrongCellId;
        _wrongFlashRemaining = 0.35;
        final pos = _currentCellCenter(widget.lastWrongCellId!);
        if (pos != null) {
          _feedbacks.add(_TrainFeedback(pos: pos, color: const Color(0xFFEF4444)));
        }
      }
    }
  }

  void _assignLanes() {
    final total = widget.cells.length;
    if (total <= 12) {
      _laneCount = 3;
    } else if (total <= 18) {
      _laneCount = 4;
    } else {
      _laneCount = 5;
    }

    _cellLaneMap.clear();
    for (int i = 0; i < widget.cells.length; i++) {
      _cellLaneMap[widget.cells[i].id] = i % _laneCount;
    }
    _laneOffsets = List<double>.generate(_laneCount, (i) => i * 37.0);
  }

  double _laneSpacing(Size size) {
    final maxPerLane = max(1, (widget.cells.length / _laneCount).ceil());
    final carW = _carWidth(size);
    return max(carW + 14.0, (size.width + carW) / maxPerLane);
  }

  double _carWidth(Size size) {
    final maxPerLane = max(1, (widget.cells.length / _laneCount).ceil());
    return ((size.width - 48) / max(maxPerLane, 4) - 10).clamp(44.0, 58.0);
  }

  double _carHeight(Size size) {
    final laneH = size.height / max(1, _laneCount);
    return (laneH * 0.56).clamp(38.0, 52.0);
  }

  double _wrapWidth(Size size) {
    final maxPerLane = max(1, (widget.cells.length / _laneCount).ceil());
    return max(size.width + _carWidth(size) + 20, maxPerLane * _laneSpacing(size));
  }

  void _onTick(Duration elapsed) {
    if (_lastTick == Duration.zero) {
      _lastTick = elapsed;
      return;
    }
    final dt = ((elapsed - _lastTick).inMicroseconds / 1000000.0).clamp(0.0, 0.05);
    _lastTick = elapsed;

    if (widget.isPaused || _boardSize.isEmpty) return;

    final wrapW = _wrapWidth(_boardSize);
    final baseSpeed = widget.config.motionSpeed * widget.speedMultiplier;
    final spacing = _laneSpacing(_boardSize);
    final lerpFactor = 1.0 - exp(-10.0 * dt);

    // 1. Advance each lane in alternating directions (left, right, left, right...)
    for (int lane = 0; lane < _laneCount; lane++) {
      final dir = lane.isEven ? -1.0 : 1.0;
      final laneSpeed = baseSpeed * (1.0 + (lane % 2) * 0.12);
      _laneOffsets[lane] = (_laneOffsets[lane] + dir * laneSpeed * dt) % wrapW;
      if (_laneOffsets[lane] < 0) _laneOffsets[lane] += wrapW;
    }

    // 2. Smoothly close gaps within each lane when a car is tapped
    for (int lane = 0; lane < _laneCount; lane++) {
      final activeInLane = widget.cells
          .where((c) => !c.isCompleted && _cellLaneMap[c.id] == lane)
          .toList();

      for (int idx = 0; idx < activeInLane.length; idx++) {
        final cell = activeInLane[idx];
        final targetSlot = idx * spacing;
        final current = _smoothedSlotX[cell.id];
        if (current == null) {
          _smoothedSlotX[cell.id] = targetSlot;
        } else {
          _smoothedSlotX[cell.id] = current + (targetSlot - current) * lerpFactor;
        }
      }
    }

    // Cleanup completed cell slots
    final activeIds = widget.cells.where((c) => !c.isCompleted).map((c) => c.id).toSet();
    _smoothedSlotX.removeWhere((id, _) => !activeIds.contains(id));

    // Update feedback animations
    if (_wrongFlashRemaining > 0) {
      _wrongFlashRemaining = max(0.0, _wrongFlashRemaining - dt);
      if (_wrongFlashRemaining == 0) _flashingWrongCellId = null;
    }
    for (final f in _feedbacks) {
      f.age += dt;
    }
    _feedbacks.removeWhere((f) => f.age >= 0.42);

    _frameNotifier.value++;
  }

  Offset? _currentCellCenter(String cellId) {
    if (_boardSize.isEmpty) return null;
    final lane = _cellLaneMap[cellId];
    if (lane == null) return null;
    final wrapW = _wrapWidth(_boardSize);
    final carW = _carWidth(_boardSize);
    final slot = _smoothedSlotX[cellId] ?? 0.0;
    double x = (_laneOffsets[lane] + slot) % wrapW;
    if (x < 0) x += wrapW;
    x -= carW * 0.5;
    final laneH = _boardSize.height / _laneCount;
    final y = laneH * lane + laneH / 2;
    return Offset(x, y);
  }

  void _handleTapDown(TapDownDetails details) {
    if (widget.isPaused || _boardSize.isEmpty) return;
    final tap = details.localPosition;
    final halfW = _carWidth(_boardSize) * 0.5 + 8.0;
    final halfH = _carHeight(_boardSize) * 0.5 + 8.0;

    GameCell? closest;
    double closestDist = double.infinity;

    for (final cell in widget.cells) {
      if (cell.isCompleted) continue;
      final pos = _currentCellCenter(cell.id);
      if (pos == null) continue;
      if ((tap.dx - pos.dx).abs() <= halfW && (tap.dy - pos.dy).abs() <= halfH) {
        final d = (tap - pos).distance;
        if (d < closestDist) {
          closestDist = d;
          closest = cell;
        }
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
        final size = Size(constraints.maxWidth, constraints.maxHeight);
        _boardSize = size;

        return ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: _handleTapDown,
            child: RepaintBoundary(
              child: CustomPaint(
                size: size,
                painter: _HorizontalTrainPainter(
                  repaint: _frameNotifier,
                  cells: widget.cells,
                  config: widget.config,
                  laneCount: _laneCount,
                  cellLaneMap: _cellLaneMap,
                  laneOffsets: _laneOffsets,
                  smoothedSlotX: _smoothedSlotX,
                  carW: _carWidth(size),
                  carH: _carHeight(size),
                  wrapW: _wrapWidth(size),
                  flashingWrongCellId: _flashingWrongCellId,
                  feedbacks: _feedbacks,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _HorizontalTrainPainter extends CustomPainter {
  final List<GameCell> cells;
  final GameConfig config;
  final int laneCount;
  final Map<String, int> cellLaneMap;
  final List<double> laneOffsets;
  final Map<String, double> smoothedSlotX;
  final double carW;
  final double carH;
  final double wrapW;
  final String? flashingWrongCellId;
  final List<_TrainFeedback> feedbacks;

  _HorizontalTrainPainter({
    required super.repaint,
    required this.cells,
    required this.config,
    required this.laneCount,
    required this.cellLaneMap,
    required this.laneOffsets,
    required this.smoothedSlotX,
    required this.carW,
    required this.carH,
    required this.wrapW,
    required this.flashingWrongCellId,
    required this.feedbacks,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final laneH = size.height / max(1, laneCount);

    for (int lane = 0; lane < laneCount; lane++) {
      final y = laneH * lane + laneH / 2;
      final movingLeft = lane.isEven;
      final laneAccent =
          movingLeft ? const Color(0xFF818CF8) : const Color(0xFF22D3EE);

      // 1. Thin horizontal track line
      final trackPaint = Paint()
        ..color = laneAccent.withValues(alpha: 0.22)
        ..strokeWidth = 2.0;
      canvas.drawLine(Offset(14, y), Offset(size.width - 14, y), trackPaint);

      // Direction edge chevrons (‹ on left for left-moving, › on right for right-moving)
      final arrowPainter = TextPainter(
        text: TextSpan(
          text: movingLeft ? '‹' : '›',
          style: TextStyle(
            color: laneAccent.withValues(alpha: 0.65),
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      arrowPainter.paint(
        canvas,
        Offset(
          movingLeft ? 4 : size.width - arrowPainter.width - 4,
          y - arrowPainter.height / 2,
        ),
      );

      // Gather active cars in this lane
      final activeCars = cells
          .where((c) => !c.isCompleted && cellLaneMap[c.id] == lane)
          .toList();

      final carPositions = <(GameCell, double)>[];
      for (int i = 0; i < activeCars.length; i++) {
        final cell = activeCars[i];
        final slot = smoothedSlotX[cell.id] ?? (i * (carW + 14.0));
        double x = (laneOffsets[lane] + slot) % wrapW;
        if (x < 0) x += wrapW;
        x -= carW * 0.5;
        carPositions.add((cell, x));
      }

      // 2. Draw small connector links between adjacent cars on screen
      final linkPaint = Paint()
        ..color = laneAccent.withValues(alpha: 0.55)
        ..strokeWidth = 3.0
        ..strokeCap = StrokeCap.round;

      for (int i = 0; i < carPositions.length - 1; i++) {
        final x1 = carPositions[i].$2;
        final x2 = carPositions[i + 1].$2;
        if ((x2 - x1).abs() < carW * 2.2) {
          canvas.drawLine(Offset(x1, y), Offset(x2, y), linkPaint);
        }
      }

      // 3. Draw motion-blur trails and train car tiles
      for (final entry in carPositions) {
        final cell = entry.$1;
        final x = entry.$2;
        if (x < -carW || x > size.width + carW) continue;

        final isWrong = flashingWrongCellId == cell.id;

        // Subtle motion-blur trail behind car
        final trailSign = movingLeft ? 1.0 : -1.0;
        final trailRect = Rect.fromCenter(
          center: Offset(x + trailSign * (carW * 0.42), y),
          width: carW * 0.75,
          height: carH * 0.65,
        );
        final trailPaint = Paint()
          ..shader = LinearGradient(
            begin: movingLeft ? Alignment.centerLeft : Alignment.centerRight,
            end: movingLeft ? Alignment.centerRight : Alignment.centerLeft,
            colors: [
              laneAccent.withValues(alpha: 0.22),
              Colors.transparent,
            ],
          ).createShader(trailRect);
        canvas.drawRRect(
          RRect.fromRectAndRadius(trailRect, const Radius.circular(10)),
          trailPaint,
        );

        // Car body
        final carRect = RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(x, y), width: carW, height: carH),
          const Radius.circular(13),
        );

        final fillColor = isWrong
            ? const Color(0xFF3A1522)
            : (config.colorCells
                ? Color.alphaBlend(
                    cell.color.withValues(alpha: 0.20),
                    const Color(0xFF161B2E),
                  )
                : const Color(0xFF161B2E));

        canvas.drawRRect(
          carRect.shift(const Offset(0, 3)),
          Paint()
            ..color = Colors.black.withValues(alpha: 0.32)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
        );
        canvas.drawRRect(carRect, Paint()..color = fillColor);
        canvas.drawRRect(
          carRect,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = isWrong ? 2.2 : 1.4
            ..color = isWrong
                ? const Color(0xFFEF4444)
                : (config.colorCells ? cell.color : laneAccent)
                    .withValues(alpha: 0.65),
        );

        // Digit label
        final tp = TextPainter(
          text: TextSpan(
            text: cell.displayText,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();

        canvas.save();
        canvas.translate(x, y);
        if (cell.distractorAngle != 0.0) {
          canvas.rotate(cell.distractorAngle);
        }
        tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
        canvas.restore();
      }
    }

    // 4. Draw tap feedback bursts (green burst / red ripple)
    for (final f in feedbacks) {
      final p = (f.age / 0.42).clamp(0.0, 1.0);
      final r = (carH * 0.55) * (1.0 + p * 0.85);
      canvas.drawCircle(
        f.pos,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.0 * (1.0 - p)
          ..color = f.color.withValues(alpha: (1.0 - p) * 0.85),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _HorizontalTrainPainter oldDelegate) => true;
}
