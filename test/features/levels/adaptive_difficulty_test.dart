import 'package:flutter_test/flutter_test.dart';
import 'package:schulte_focus/core/constants/app_constants.dart';
import 'package:schulte_focus/features/game/domain/entities/game_config.dart';
import 'package:schulte_focus/features/levels/domain/entities/level_info.dart';
import 'package:schulte_focus/features/levels/domain/services/adaptive_difficulty_service.dart';

void main() {
  group('AdaptiveDifficultyService Tests', () {
    test('generates 50 progressive interleaved levels with level 1 unlocked and strict time limits', () {
      final levels = AdaptiveDifficultyService.getDefaultLevels();
      expect(levels.length, AppConstants.maxLevel);
      expect(levels.length, 50);
      expect(levels.first.levelNumber, 1);
      expect(levels.first.isUnlocked, true);
      expect(levels.last.levelNumber, 50);
      expect(levels.last.isUnlocked, false);

      // Every level has a positive time limit
      for (final lvl in levels) {
        expect(lvl.targetTimeSeconds, greaterThan(0));
        expect(lvl.totalCells, greaterThan(0));
      }

      // All 4 game modes are interleaved across Levels 1..50
      final modesPresent = levels.map((l) => l.mode).toSet();
      expect(modesPresent, containsAll(GameMode.values));

      // Concentric circle levels have strictly inner-to-outer growing ring capacities
      final circleLevels =
          levels.where((l) => l.mode == GameMode.concentricCircle);
      for (final lvl in circleLevels) {
        expect(lvl.ringCapacities, isNotEmpty);
        expect(
          lvl.ringCapacities.reduce((a, b) => a + b),
          lvl.totalCells,
        );
        for (int i = 1; i < lvl.ringCapacities.length; i++) {
          expect(
            lvl.ringCapacities[i],
            greaterThanOrEqualTo(lvl.ringCapacities[i - 1]),
          );
        }
      }
    });

    test('evaluates LevelOutcome.levelUp when finish under target time with <= 1 error', () {
      final outcome = AdaptiveDifficultyService.evaluateOutcome(
        completionTimeMs: 25000,
        errors: 1,
        targetTimeSeconds: 30,
        currentLevel: 5,
      );

      expect(outcome, LevelOutcome.levelUp);
    });

    test('evaluates LevelOutcome.sameLevel at max level (50)', () {
      final outcome = AdaptiveDifficultyService.evaluateOutcome(
        completionTimeMs: 20000,
        errors: 0,
        targetTimeSeconds: 30,
        currentLevel: AppConstants.maxLevel,
      );

      expect(outcome, LevelOutcome.sameLevel);
    });

    test('evaluates LevelOutcome.levelDown when taking > target time', () {
      final outcome = AdaptiveDifficultyService.evaluateOutcome(
        completionTimeMs: 46000,
        errors: 0,
        targetTimeSeconds: 30,
        currentLevel: 5,
      );

      expect(outcome, LevelOutcome.levelDown);
    });

    test('evaluates LevelOutcome.levelDown when making 3 or more errors', () {
      final outcome = AdaptiveDifficultyService.evaluateOutcome(
        completionTimeMs: 20000,
        errors: 3,
        targetTimeSeconds: 30,
        currentLevel: 5,
      );

      expect(outcome, LevelOutcome.levelDown);
    });

    test('evaluates LevelOutcome.sameLevel when completed within target time with 2 errors', () {
      final outcome = AdaptiveDifficultyService.evaluateOutcome(
        completionTimeMs: 28000,
        errors: 2,
        targetTimeSeconds: 30,
        currentLevel: 5,
      );

      expect(outcome, LevelOutcome.sameLevel);
    });

    test('calculates stars accurately (3 stars, 2 stars, 1 star, and 0 stars on timeout)', () {
      expect(
        AdaptiveDifficultyService.calculateStars(
          completionTimeMs: 20000,
          errors: 0,
          targetTimeSeconds: 30,
        ),
        3,
      );

      expect(
        AdaptiveDifficultyService.calculateStars(
          completionTimeMs: 26000,
          errors: 2,
          targetTimeSeconds: 30,
        ),
        2,
      );

      expect(
        AdaptiveDifficultyService.calculateStars(
          completionTimeMs: 29500,
          errors: 0,
          targetTimeSeconds: 30,
        ),
        1,
      );

      expect(
        AdaptiveDifficultyService.calculateStars(
          completionTimeMs: 35000,
          errors: 0,
          targetTimeSeconds: 30,
        ),
        0,
      );
    });
  });
}
