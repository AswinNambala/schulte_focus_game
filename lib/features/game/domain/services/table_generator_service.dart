import 'dart:math';
import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../entities/game_cell.dart';
import '../entities/game_config.dart';

class TableGeneratorService {
  static const List<String> letters = [
    'A', 'B', 'C', 'D', 'E', 'F', 'G', 'H', 'I', 'J', 'K', 'L', 'M',
    'N', 'O', 'P', 'Q', 'R', 'S', 'T', 'U', 'V', 'W', 'X', 'Y', 'Z',
  ];

  /// Computes inner-to-outer ring capacities such that smaller inner rings
  /// hold fewer digits and outer rings hold progressively more digits,
  /// summing exactly to [totalCells].
  static List<int> computeRingCapacities(int totalCells) {
    if (totalCells <= 6) {
      return [totalCells];
    }

    int ringCount;
    if (totalCells <= 14) {
      ringCount = 2;
    } else if (totalCells <= 27) {
      ringCount = 3;
    } else {
      ringCount = 4;
    }

    // Arithmetic progression weights proportional to circumference (1, 2, 3, 4)
    final weights = List<int>.generate(ringCount, (i) => i + 1);
    final weightSum = weights.reduce((a, b) => a + b);

    final capacities = List<int>.filled(ringCount, 0);
    int assigned = 0;

    for (int i = 0; i < ringCount; i++) {
      final share = (totalCells * weights[i] / weightSum).floor();
      // Keep innermost ring >= 3 so it forms a clear circle
      capacities[i] = max(i == 0 ? 3 : capacities[i - 1] + 1, share);
      assigned += capacities[i];
    }

    // Adjust remainder starting from outermost ring so strict ordering is preserved
    int diff = totalCells - assigned;
    if (diff > 0) {
      int idx = ringCount - 1;
      while (diff > 0) {
        capacities[idx]++;
        diff--;
        idx = idx > 0 ? idx - 1 : ringCount - 1;
      }
    } else if (diff < 0) {
      int idx = ringCount - 1;
      while (diff < 0) {
        final minAllowed = idx == 0 ? 3 : capacities[idx - 1] + 1;
        if (capacities[idx] > minAllowed) {
          capacities[idx]--;
          diff++;
        }
        idx = idx > 0 ? idx - 1 : ringCount - 1;
        if (capacities.every((c) => c <= 3)) break;
      }
    }

    // Final guarantee: strictly non-decreasing (inner <= outer)
    capacities.sort();
    return capacities;
  }

  static List<GameCell> generateCells(GameConfig config) {
    final int count = config.totalCells;
    final Random random = Random();
    final List<Color> palette = config.colorblindPalette
        ? AppColors.colorblindPalette
        : AppColors.curatedPalette;

    final List<GameCell> cells = [];

    for (int i = 1; i <= count; i++) {
      String text;
      if (config.tableType == TableType.number) {
        text = i.toString();
      } else {
        if (i <= 26) {
          text = letters[i - 1];
        } else {
          final first = letters[(i - 1) ~/ 26 - 1];
          final second = letters[(i - 1) % 26];
          text = '$first$second';
        }
      }

      final Color color = config.colorCells
          ? palette[(i - 1) % palette.length]
          : AppColors.primary;

      double distractor = 0.0;
      if (config.distractorRotations) {
        final angles = [0.0, pi / 2, pi, 3 * pi / 2];
        distractor = angles[random.nextInt(angles.length)];
      }

      cells.add(
        GameCell(
          id: 'cell_$i',
          value: i,
          displayText: text,
          color: color,
          distractorAngle: distractor,
        ),
      );
    }

    cells.shuffle(random);

    if (config.mode == GameMode.concentricCircle) {
      final capacities = config.ringCapacities.isNotEmpty &&
              config.ringCapacities.reduce((a, b) => a + b) == count
          ? config.ringCapacities
          : computeRingCapacities(count);

      final List<GameCell> assignedCells = [];
      int cursor = 0;
      for (int ringIdx = 0; ringIdx < capacities.length; ringIdx++) {
        final ringSize = capacities[ringIdx];
        for (int pos = 0; pos < ringSize && cursor < cells.length; pos++) {
          final angle = (2 * pi * pos) / ringSize;
          assignedCells.add(
            cells[cursor].copyWith(
              ringIndex: ringIdx,
              polarAngle: angle,
            ),
          );
          cursor++;
        }
      }
      return assignedCells;
    }

    return cells;
  }

  /// Shuffles active cells in classic mode after each correct tap
  static List<GameCell> shuffleRemaining(List<GameCell> cells) {
    final random = Random();
    final remaining = cells.where((c) => !c.isCompleted).toList()..shuffle(random);
    int remainingIdx = 0;

    return cells.map((c) {
      if (c.isCompleted) return c;
      return remaining[remainingIdx++];
    }).toList();
  }
}
