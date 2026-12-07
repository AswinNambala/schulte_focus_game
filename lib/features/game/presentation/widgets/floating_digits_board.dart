import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import '../../domain/entities/game_cell.dart';
import '../../domain/entities/game_config.dart';

class FloatingDigitsBoard extends StatefulWidget {
  final GameConfig config;
  final List<GameCell> cells;
  final bool isPaused;
  final String? lastCorrectCellId;
  final int correctTapSeq;
  final String? lastWrongCellId;
  final int wrongTapSeq;
  final ValueChanged<GameCell> onCellTapped;

  const FloatingDigitsBoard({
    super.key,
    required this.config,
    required this.cells,
    required this.isPaused,
    this.lastCorrectCellId,
    this.correctTapSeq = 0,
    this.lastWrongCellId,
    this.wrongTapSeq = 0,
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
  final double radiusScale;
  final double opacity;
  final List<Offset> trail = [];

  _FloatingBody({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.radiusScale,
    required this.opacity,
  });
}

class _BubbleEffect {
  final Offset pos;
  final Color color;
  final bool isBurst;
  double age = 0.0;

  _BubbleEffect({
    required this.pos,
    required this.color,
    required this.isBurst,
  });
}

class _StarParticle {
  final double xFrac;
  final double yFrac;
  final double radius;
  final double alpha;

  const _StarParticle(this.xFrac, this.yFrac, this.radius, this.alpha);
}

class _FloatingDigitsBoardState extends State<FloatingDigitsBoard>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  final ValueNotifier<int> _frameNotifier = ValueNotifier<int>(0);
  Duration _lastTick = Duration.zero;

  final Map<String, _FloatingBody> _bodies = {};
  final List<_BubbleEffect> _effects = [];
  late final List<_StarParticle> _stars;
  Size _arenaSize = Size.zero;
  double _baseRadius = 22.0;
  int _trailTickCounter = 0;

  int _lastSeenCorrectSeq = 0;
  int _lastSeenWrongSeq = 0;

  @override
  void initState() {
    super.initState();
    final rng = Random(42);
    _stars = List.generate(
      36,
      (_) => _StarParticle(
        rng.nextDouble(),
        rng.nextDouble(),
        0.8 + rng.nextDouble() * 1.4,
        0.12 + rng.nextDouble() * 0.25,
      ),
    );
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
      _effects.clear();
      if (!_arenaSize.isEmpty) {
        _initBodies(_arenaSize);
      }
    }

    if (widget.correctTapSeq != _lastSeenCorrectSeq &&
        widget.lastCorrectCellId != null) {
      _lastSeenCorrectSeq = widget.correctTapSeq;
      final b = _bodies[widget.lastCorrectCellId!];
      if (b != null) {
        _effects.add(
          _BubbleEffect(
            pos: Offset(b.x, b.y),
            color: const Color(0xFF22C55E),
            isBurst: true,
          ),
        );
      }
    }

    if (widget.wrongTapSeq != _lastSeenWrongSeq &&
        widget.lastWrongCellId != null) {
      _lastSeenWrongSeq = widget.wrongTapSeq;
      final b = _bodies[widget.lastWrongCellId!];
      if (b != null) {
        _effects.add(
          _BubbleEffect(
            pos: Offset(b.x, b.y),
            color: const Color(0xFFEF4444),
            isBurst: false,
          ),
        );
      }
    }
  }

  void _initBodies(Size size) {
    _arenaSize = size;
    final count = max(1, widget.cells.length);
    final areaPerCell = (size.width * size.height) / count;
    _baseRadius = (sqrt(areaPerCell) * 0.26).clamp(16.0, 25.0);

    final cols =
        max(2, sqrt(count * (size.width / max(1.0, size.height))).ceil());
    final rows = max(2, (count / cols).ceil());
    final cellW = (size.width - _baseRadius * 2.4) / cols;
    final cellH = (size.height - _baseRadius * 2.4) / rows;
    final random = Random();
    final speed = widget.config.motionSpeed;

    for (int i = 0; i < widget.cells.length; i++) {
      final cell = widget.cells[i];
      if (_bodies.containsKey(cell.id)) continue;

      final col = i % cols;
      final row = i ~/ cols;
      final jitterX = (random.nextDouble() - 0.5) * cellW * 0.35;
      final jitterY = (random.nextDouble() - 0.5) * cellH * 0.35;

      final x = (_baseRadius * 1.2 + col * cellW + cellW / 2 + jitterX)
          .clamp(
            _baseRadius + 4,
            max(_baseRadius + 4, size.width - _baseRadius - 4),
          )
          .toDouble();
      final y = (_baseRadius * 1.2 + row * cellH + cellH / 2 + jitterY)
          .clamp(
            _baseRadius + 4,
            max(_baseRadius + 4, size.height - _baseRadius - 4),
          )
          .toDouble();

      final angle = random.nextDouble() * 2 * pi;
      _bodies[cell.id] = _FloatingBody(
        x: x,
        y: y,
        vx: cos(angle) * speed,
        vy: sin(angle) * speed,
        radiusScale: 0.90 + random.nextDouble() * 0.22,
        opacity: 0.84 + random.nextDouble() * 0.16,
      );
    }
  }

  void _onTick(Duration elapsed) {
    if (_lastTick == Duration.zero) {
      _lastTick = elapsed;
      return;
    }
    final dt =
        ((elapsed - _lastTick).inMicroseconds / 1000000.0).clamp(0.0, 0.033);
    _lastTick = elapsed;

    if (widget.isPaused || _arenaSize.isEmpty) return;

    final fixedSpeed = widget.config.motionSpeed;
    final activeCells = widget.cells.where((c) => !c.isCompleted).toList();
    _trailTickCounter++;

    // 1. Move & bounce off arena walls
    for (final cell in activeCells) {
      final body = _bodies[cell.id];
      if (body == null) continue;
      final r = _baseRadius * body.radiusScale;
      final minX = r + 5;
      final maxX = max(minX + 1, _arenaSize.width - r - 5);
      final minY = r + 5;
      final maxY = max(minY + 1, _arenaSize.height - r - 5);

      if (_trailTickCounter % 2 == 0) {
        body.trail.add(Offset(body.x, body.y));
        if (body.trail.length > 5) {
          body.trail.removeAt(0);
        }
      }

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

    // 2. Elastic collision & separation so bubbles never hide numbers
    for (int i = 0; i < activeCells.length; i++) {
      final b1 = _bodies[activeCells[i].id];
      if (b1 == null) continue;
      final r1 = _baseRadius * b1.radiusScale;
      for (int j = i + 1; j < activeCells.length; j++) {
        final b2 = _bodies[activeCells[j].id];
        if (b2 == null) continue;
        final r2 = _baseRadius * b2.radiusScale;
        final minDist = (r1 + r2) * 1.06;

        final dx = b2.x - b1.x;
        final dy = b2.y - b1.y;
        final distSq = dx * dx + dy * dy;

        if (distSq > 0.0001 && distSq < minDist * minDist) {
          final dist = sqrt(distSq);
          final nx = dx / dist;
          final ny = dy / dist;

          final overlap = (minDist - dist) * 0.5;
          b1.x = (b1.x - nx * overlap)
              .clamp(r1 + 5, max(r1 + 5, _arenaSize.width - r1 - 5))
              .toDouble();
          b1.y = (b1.y - ny * overlap)
              .clamp(r1 + 5, max(r1 + 5, _arenaSize.height - r1 - 5))
              .toDouble();
          b2.x = (b2.x + nx * overlap)
              .clamp(r2 + 5, max(r2 + 5, _arenaSize.width - r2 - 5))
              .toDouble();
          b2.y = (b2.y + ny * overlap)
              .clamp(r2 + 5, max(r2 + 5, _arenaSize.height - r2 - 5))
              .toDouble();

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

    // 3. Re-normalize velocity to exact constant fixedSpeed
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

    // 4. Advance burst/ripple effects
    for (final e in _effects) {
      e.age += dt;
    }
    _effects.removeWhere((e) => e.age >= 0.45);

    _frameNotifier.value++;
  }

  void _handleTapDown(TapDownDetails details) {
    if (widget.isPaused || _arenaSize.isEmpty) return;
    final tapPos = details.localPosition;

    GameCell? closest;
    double closestDist = double.infinity;

    for (final cell in widget.cells) {
      if (cell.isCompleted) continue;
      final body = _bodies[cell.id];
      if (body == null) continue;
      final hitRadius = _baseRadius * body.radiusScale + 10.0;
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
              color: Colors.white.withValues(alpha: 0.08),
              width: 1.2,
            ),
            gradient: const RadialGradient(
              center: Alignment.center,
              radius: 1.0,
              colors: [
                Color(0xFF141A33),
                Color(0xFF0D1122),
              ],
            ),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(21),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: _handleTapDown,
              child: RepaintBoundary(
                child: CustomPaint(
                  size: size,
                  painter: _FloatingDigitsPainter(
                    repaint: _frameNotifier,
                    cells: widget.cells,
                    config: widget.config,
                    bodies: _bodies,
                    stars: _stars,
                    effects: _effects,
                    baseRadius: _baseRadius,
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
  final GameConfig config;
  final Map<String, _FloatingBody> bodies;
  final List<_StarParticle> stars;
  final List<_BubbleEffect> effects;
  final double baseRadius;

  _FloatingDigitsPainter({
    required super.repaint,
    required this.cells,
    required this.config,
    required this.bodies,
    required this.stars,
    required this.effects,
    required this.baseRadius,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // 1. Subtle starfield / ambient particles
    for (final s in stars) {
      canvas.drawCircle(
        Offset(s.xFrac * size.width, s.yFrac * size.height),
        s.radius,
        Paint()..color = Colors.white.withValues(alpha: s.alpha),
      );
    }

    // 2. Green burst & red ripple effects
    for (final e in effects) {
      final p = (e.age / 0.45).clamp(0.0, 1.0);
      final ringR = baseRadius * (1.0 + p * 1.15);
      canvas.drawCircle(
        e.pos,
        ringR,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.0 * (1.0 - p)
          ..color = e.color.withValues(alpha: (1.0 - p) * 0.9),
      );
      if (e.isBurst) {
        // 6 small radial burst particles
        for (int k = 0; k < 6; k++) {
          final ang = (2 * pi * k) / 6;
          final dist = baseRadius * (0.6 + p * 1.4);
          final pt = e.pos + Offset(cos(ang) * dist, sin(ang) * dist);
          canvas.drawCircle(
            pt,
            3.0 * (1.0 - p),
            Paint()..color = e.color.withValues(alpha: (1.0 - p) * 0.95),
          );
        }
      }
    }

    // 3. Draw glowing bubbles with faint motion trails
    final shadowPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.34)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);

    for (final cell in cells) {
      if (cell.isCompleted) continue;
      final body = bodies[cell.id];
      if (body == null) continue;

      final r = baseRadius * body.radiusScale;
      final pos = Offset(body.x, body.y);
      final bubbleAccent =
          config.colorCells ? cell.color : const Color(0xFF22D3EE);

      // Faint motion trail
      for (int i = 0; i < body.trail.length; i++) {
        final frac = (i + 1) / (body.trail.length + 1);
        canvas.drawCircle(
          body.trail[i],
          r * (0.45 + frac * 0.35),
          Paint()..color = bubbleAccent.withValues(alpha: frac * 0.12),
        );
      }

      // Soft drop shadow
      canvas.drawCircle(pos + const Offset(0, 3), r, shadowPaint);

      // Glowing bubble gradient fill
      final fillPaint = Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.35, -0.35),
          radius: 1.0,
          colors: [
            bubbleAccent.withValues(alpha: 0.42 * body.opacity),
            const Color(0xFF161B2E).withValues(alpha: 0.94 * body.opacity),
          ],
        ).createShader(Rect.fromCircle(center: pos, radius: r));
      canvas.drawCircle(pos, r, fillPaint);

      // Glowing rim
      canvas.drawCircle(
        pos,
        r,
        Paint()
          ..color = bubbleAccent.withValues(alpha: 0.72 * body.opacity)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6,
      );

      // Crisp digit label
      final fontSize =
          (r * (cell.displayText.length > 2 ? 0.72 : 0.92)).clamp(12.0, 22.0);
      final textPainter = TextPainter(
        text: TextSpan(
          text: cell.displayText,
          style: TextStyle(
            color: Colors.white.withValues(alpha: body.opacity),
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
  bool shouldRepaint(covariant _FloatingDigitsPainter oldDelegate) => true;
}
