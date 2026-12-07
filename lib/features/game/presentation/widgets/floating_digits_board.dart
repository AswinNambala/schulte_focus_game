import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import '../../../../core/constants/app_colors.dart';
import '../../domain/entities/game_cell.dart';
import '../../domain/entities/game_config.dart';

class FloatingDigitsBoard extends StatefulWidget {
  final GameConfig config;
  final List<GameCell> cells;
  final bool isPaused;
  final ValueChanged<GameCell> onCellTapped;

  const FloatingDigitsBoard({
    super.key,
    required this.config,
    required this.cells,
    required this.isPaused,
    required this.onCellTapped,
  });

  @override
  State<FloatingDigitsBoard> createState() => _FloatingDigitsBoardState();
}

class _FloatingBody {
  double x;
  double y;
  double vx;
  double vy;

  _FloatingBody({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
  });
}

class _FloatingDigitsBoardState extends State<FloatingDigitsBoard>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  final ValueNotifier<int> _frameNotifier = ValueNotifier<int>(0);
  Duration _lastTick = Duration.zero;

  final Map<String, _FloatingBody> _bodies = {};
  Size _arenaSize = Size.zero;
  double _nodeRadius = 22.0;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick)..start();
  }

  @override
  void didUpdateWidget(covariant FloatingDigitsBoard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.cells.length != widget.cells.length ||
        (widget.cells.isNotEmpty &&
            oldWidget.cells.isNotEmpty &&
            oldWidget.cells.first.id != widget.cells.first.id)) {
      _bodies.clear();
      if (!_arenaSize.isEmpty) {
        _initBodies(_arenaSize);
      }
    }
  }

  void _initBodies(Size size) {
    _arenaSize = size;
    final count = max(1, widget.cells.length);
    final areaPerCell = (size.width * size.height) / count;
    _nodeRadius = (sqrt(areaPerCell) * 0.27).clamp(16.0, 26.0);

    final cols = max(2, sqrt(count * (size.width / max(1.0, size.height))).ceil());
    final rows = max(2, (count / cols).ceil());
    final cellW = (size.width - _nodeRadius * 2) / cols;
    final cellH = (size.height - _nodeRadius * 2) / rows;
    final random = Random();
    final speed = widget.config.motionSpeed;

    for (int i = 0; i < widget.cells.length; i++) {
      final cell = widget.cells[i];
      if (_bodies.containsKey(cell.id)) continue;

      final col = i % cols;
      final row = i ~/ cols;
      final jitterX = (random.nextDouble() - 0.5) * cellW * 0.35;
      final jitterY = (random.nextDouble() - 0.5) * cellH * 0.35;

      final x = (_nodeRadius + col * cellW + cellW / 2 + jitterX)
          .clamp(_nodeRadius + 2, max(_nodeRadius + 2, size.width - _nodeRadius - 2))
          .toDouble();
      final y = (_nodeRadius + row * cellH + cellH / 2 + jitterY)
          .clamp(_nodeRadius + 2, max(_nodeRadius + 2, size.height - _nodeRadius - 2))
          .toDouble();

      final angle = random.nextDouble() * 2 * pi;
      _bodies[cell.id] = _FloatingBody(
        x: x,
        y: y,
        vx: cos(angle) * speed,
        vy: sin(angle) * speed,
      );
    }
  }

  void _onTick(Duration elapsed) {
    if (_lastTick == Duration.zero) {
      _lastTick = elapsed;
      return;
    }
    final dt = ((elapsed - _lastTick).inMicroseconds / 1000000.0).clamp(0.0, 0.033);
    _lastTick = elapsed;

    if (widget.isPaused || _arenaSize.isEmpty) return;

    final fixedSpeed = widget.config.motionSpeed;
    final minX = _nodeRadius + 4;
    final maxX = max(minX + 1, _arenaSize.width - _nodeRadius - 4);
    final minY = _nodeRadius + 4;
    final maxY = max(minY + 1, _arenaSize.height - _nodeRadius - 4);

    final activeCells = widget.cells.where((c) => !c.isCompleted).toList();

    // 1. Integrate positions and bounce off walls
    for (final cell in activeCells) {
      final body = _bodies[cell.id];
      if (body == null) continue;

      body.x += body.vx * dt;
      body.y += body.vy * dt;

      if (body.x < minX) {
        body.x = minX;
        body.vx = body.vx.abs();
      } else if (body.x > maxX) {
        body.x = maxX;
        body.vx = -body.vx.abs();
      }

      if (body.y < minY) {
        body.y = minY;
        body.vy = body.vy.abs();
      } else if (body.y > maxY) {
        body.y = maxY;
        body.vy = -body.vy.abs();
      }
    }

    // 2. Pairwise elastic collision & separation so digits never stack
    final minDist = _nodeRadius * 2.08;
    for (int i = 0; i < activeCells.length; i++) {
      final b1 = _bodies[activeCells[i].id];
      if (b1 == null) continue;
      for (int j = i + 1; j < activeCells.length; j++) {
        final b2 = _bodies[activeCells[j].id];
        if (b2 == null) continue;

        final dx = b2.x - b1.x;
        final dy = b2.y - b1.y;
        final distSq = dx * dx + dy * dy;

        if (distSq > 0.0001 && distSq < minDist * minDist) {
          final dist = sqrt(distSq);
          final nx = dx / dist;
          final ny = dy / dist;

          // Push apart equally
          final overlap = (minDist - dist) * 0.5;
          b1.x = (b1.x - nx * overlap).clamp(minX, maxX);
          b1.y = (b1.y - ny * overlap).clamp(minY, maxY);
          b2.x = (b2.x + nx * overlap).clamp(minX, maxX);
          b2.y = (b2.y + ny * overlap).clamp(minY, maxY);

          // Elastic impulse along normal
          final rvx = b2.vx - b1.vx;
          final rvy = b2.vy - b1.vy;
          final velAlongNormal = rvx * nx + rvy * ny;
          if (velAlongNormal < 0) {
            b1.vx += velAlongNormal * nx;
            b1.vy += velAlongNormal * ny;
            b2.vx -= velAlongNormal * nx;
            b2.vy -= velAlongNormal * ny;
          }
        }
      }
    }

    // 3. Strictly re-normalize every velocity vector to exact fixedSpeed
    for (final cell in activeCells) {
      final body = _bodies[cell.id];
      if (body == null) continue;
      final mag = sqrt(body.vx * body.vx + body.vy * body.vy);
      if (mag > 0.001) {
        body.vx = (body.vx / mag) * fixedSpeed;
        body.vy = (body.vy / mag) * fixedSpeed;
      } else {
        body.vx = fixedSpeed;
        body.vy = 0;
      }
    }

    _frameNotifier.value++;
  }

  void _handleTapDown(TapDownDetails details) {
    if (widget.isPaused || _arenaSize.isEmpty) return;
    final tapPos = details.localPosition;
    final hitRadius = _nodeRadius + 10.0;

    GameCell? closest;
    double closestDist = double.infinity;

    for (final cell in widget.cells) {
      if (cell.isCompleted) continue;
      final body = _bodies[cell.id];
      if (body == null) continue;
      final dist = (Offset(body.x, body.y) - tapPos).distance;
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
        final size = Size(constraints.maxWidth, constraints.maxHeight);
        if (_arenaSize != size || _bodies.isEmpty) {
          _initBodies(size);
        }

        return Container(
          width: size.width,
          height: size.height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: AppColors.primary.withValues(alpha: 0.25),
              width: 1.5,
            ),
            color: AppColors.darkSurface.withValues(alpha: 0.45),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: _handleTapDown,
              child: RepaintBoundary(
                child: CustomPaint(
                  size: size,
                  painter: _FloatingDigitsPainter(
                    repaint: _frameNotifier,
                    cells: widget.cells,
                    bodies: _bodies,
                    nodeRadius: _nodeRadius,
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

class _FloatingDigitsPainter extends CustomPainter {
  final List<GameCell> cells;
  final Map<String, _FloatingBody> bodies;
  final double nodeRadius;

  _FloatingDigitsPainter({
    required super.repaint,
    required this.cells,
    required this.bodies,
    required this.nodeRadius,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final shadowPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.28)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);

    for (final cell in cells) {
      if (cell.isCompleted) continue;
      final body = bodies[cell.id];
      if (body == null) continue;

      final pos = Offset(body.x, body.y);

      // Shadow
      canvas.drawCircle(pos + const Offset(0, 2.5), nodeRadius, shadowPaint);

      // Bubble fill
      final fillPaint = Paint()
        ..color = cell.color
        ..style = PaintingStyle.fill;
      canvas.drawCircle(pos, nodeRadius, fillPaint);

      // Glossy rim
      final rimPaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.30)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5;
      canvas.drawCircle(pos, nodeRadius, rimPaint);

      // Digit text
      final textColor =
          ThemeData.estimateBrightnessForColor(cell.color) == Brightness.dark
              ? Colors.white
              : Colors.black87;
      final fontSize =
          (nodeRadius * (cell.displayText.length > 2 ? 0.72 : 0.92))
              .clamp(12.0, 22.0);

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
  bool shouldRepaint(covariant _FloatingDigitsPainter oldDelegate) {
    return oldDelegate.cells != cells || oldDelegate.nodeRadius != nodeRadius;
  }
}
