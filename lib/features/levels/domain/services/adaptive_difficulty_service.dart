import '../../../../core/constants/app_constants.dart';
import '../../../game/domain/entities/game_config.dart';
import '../../../game/domain/services/table_generator_service.dart';
import '../entities/level_info.dart';

class AdaptiveDifficultyService {
  /// Generates the 50-level progressive campaign interleaving
  /// Classic Grid, Concentric Rotating Circles, Moving Train, and Floating Digits.
  static List<LevelInfo> getDefaultLevels() {
    // Interleaved mode pattern per 10-level tier so all 4 mechanics stay fresh
    const List<GameMode> tierPattern = [
      GameMode.classic,          // x1
      GameMode.concentricCircle, // x2
      GameMode.movingTrain,      // x3
      GameMode.floatingDigits,   // x4
      GameMode.classic,          // x5
      GameMode.concentricCircle, // x6
      GameMode.movingTrain,      // x7
      GameMode.floatingDigits,   // x8
      GameMode.concentricCircle, // x9
      GameMode.classic,          // x0 (Tier boss)
    ];

    return List.generate(AppConstants.maxLevel, (index) {
      final level = index + 1;
      final tier = index ~/ 10; // 0..4 (Foundation -> Mastery)
      final posInTier = index % 10; // 0..9

      // Level 1 always opens with Classic 3x3 as an approachable onboarding level
      final GameMode mode = level == 1 ? GameMode.classic : tierPattern[posInTier];

      // Progressive difficulty modifiers
      final bool distractors = level >= 12;
      final bool alternateRings = true; // Alternating CW / CCW on every concentric ring
      final double rotationSpeed = 0.28 + (tier * 0.14) + (posInTier * 0.015);
      final double motionSpeed = 52.0 + (tier * 18.0) + (posInTier * 2.2);

      int gridSize;
      int totalCells;
      List<int> ringCapacities = const [];
      int ringCount = 2;
      int targetSeconds;

      switch (mode) {
        case GameMode.classic:
          if (level <= 5) {
            gridSize = 3; // 9 cells
            targetSeconds = 18 - (level ~/ 3);
          } else if (level <= 15) {
            gridSize = 4; // 16 cells
            targetSeconds = 36 - (tier * 2);
          } else if (level <= 30) {
            gridSize = 5; // 25 cells
            targetSeconds = 58 - (tier * 3);
          } else if (level <= 44) {
            gridSize = 6; // 36 cells
            targetSeconds = 92 - ((level - 31) ~/ 3) * 2;
          } else {
            gridSize = 7; // 49 cells
            targetSeconds = 135 - ((level - 45) * 2);
          }
          totalCells = gridSize * gridSize;
          break;

        case GameMode.concentricCircle:
          // Scale from 10 cells (2 rings) up to 36 cells (4 rings)
          final baseCells = 10 + (tier * 6) + (posInTier >= 5 ? 3 : 0);
          totalCells = baseCells.clamp(10, 36);
          ringCapacities = TableGeneratorService.computeRingCapacities(totalCells);
          ringCount = ringCapacities.length;
          gridSize = 5;
          // ~2.2s - 2.6s per cell depending on tier & rotation speed
          targetSeconds = (totalCells * (2.5 - tier * 0.1)).round().clamp(20, 95);
          break;

        case GameMode.movingTrain:
          // Scale from 9 carriages up to 28 carriages
          final baseCars = 9 + (tier * 4) + (posInTier >= 6 ? 2 : 0);
          totalCells = baseCars.clamp(9, 28);
          gridSize = 5;
          targetSeconds = (totalCells * (2.6 - tier * 0.12)).round().clamp(22, 85);
          break;

        case GameMode.floatingDigits:
          // Scale from 9 floating digits up to 30 floating digits
          final baseFloaters = 9 + (tier * 5) + (posInTier >= 7 ? 2 : 0);
          totalCells = baseFloaters.clamp(9, 30);
          gridSize = 5;
          targetSeconds = (totalCells * (2.7 - tier * 0.12)).round().clamp(22, 90);
          break;
      }

      return LevelInfo(
        levelNumber: level,
        mode: mode,
        gridSize: gridSize,
        ringCount: ringCount,
        ringCapacities: ringCapacities,
        totalCells: totalCells,
        targetTimeSeconds: targetSeconds,
        hasDistractors: distractors,
        alternateRingDirections: alternateRings,
        rotationSpeed: rotationSpeed,
        motionSpeed: motionSpeed,
        isUnlocked: level == 1,
        stars: 0,
      );
    });
  }

  /// Adaptive Logic:
  /// - Under target time with <= 1 error: level up
  /// - Over target time limit OR 3+ errors: level down / fail
  /// - Otherwise: stay at same level
  static LevelOutcome evaluateOutcome({
    required int completionTimeMs,
    required int errors,
    required int targetTimeSeconds,
    required int currentLevel,
  }) {
    final targetTimeMs = targetTimeSeconds * 1000;

    if (completionTimeMs > targetTimeMs || errors >= 3) {
      return currentLevel > 1 ? LevelOutcome.levelDown : LevelOutcome.sameLevel;
    } else if (completionTimeMs <= targetTimeMs && errors <= 1) {
      return currentLevel < AppConstants.maxLevel
          ? LevelOutcome.levelUp
          : LevelOutcome.sameLevel;
    } else {
      return LevelOutcome.sameLevel;
    }
  }

  /// Calculates stars earned (0 to 3):
  /// - Exceeded target time limit: 0 stars (Level Failed / Not Cleared)
  /// - Completed in <= 75% of target time with <= 1 error: 3 stars
  /// - Completed in <= 90% of target time with <= 2 errors: 2 stars
  /// - Completed within 100% of target time: 1 star
  static int calculateStars({
    required int completionTimeMs,
    required int errors,
    required int targetTimeSeconds,
  }) {
    final targetTimeMs = targetTimeSeconds * 1000;

    if (completionTimeMs > targetTimeMs) {
      return 0;
    }

    if (completionTimeMs <= (targetTimeMs * 0.75) && errors <= 1) {
      return 3;
    } else if (completionTimeMs <= (targetTimeMs * 0.90) && errors <= 2) {
      return 2;
    } else {
      return 1;
    }
  }
}
