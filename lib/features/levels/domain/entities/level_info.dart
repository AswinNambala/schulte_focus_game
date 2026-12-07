import 'package:equatable/equatable.dart';
import '../../../game/domain/entities/game_config.dart';

enum LevelOutcome {
  levelUp,
  sameLevel,
  levelDown,
}

class LevelInfo extends Equatable {
  final int levelNumber;
  final GameMode mode;
  final int gridSize;
  final int ringCount;
  final List<int> ringCapacities;
  final int totalCells;
  final int targetTimeSeconds;
  final bool hasDistractors;
  final bool alternateRingDirections;
  final double rotationSpeed;
  final double motionSpeed;
  final bool isUnlocked;
  final int stars;
  final int? bestTimeMs;

  const LevelInfo({
    required this.levelNumber,
    this.mode = GameMode.classic,
    required this.gridSize,
    required this.ringCount,
    this.ringCapacities = const [],
    int? totalCells,
    required this.targetTimeSeconds,
    this.hasDistractors = false,
    this.alternateRingDirections = false,
    this.rotationSpeed = 0.35,
    this.motionSpeed = 70.0,
    this.isUnlocked = false,
    this.stars = 0,
    this.bestTimeMs,
  }) : totalCells = totalCells ?? (gridSize * gridSize);

  GameConfig toGameConfig({
    TableType tableType = TableType.number,
    GameMode? mode,
    bool colorCells = true,
    bool colorblindPalette = false,
    bool autoRotation = true,
  }) {
    final resolvedMode = mode ?? this.mode;
    return GameConfig(
      tableType: tableType,
      mode: resolvedMode,
      gridSize: gridSize,
      ringCount: ringCount,
      ringCapacities: ringCapacities,
      totalCells: totalCells,
      level: levelNumber,
      targetTimeSeconds: targetTimeSeconds,
      colorCells: colorCells,
      colorblindPalette: colorblindPalette,
      distractorRotations: hasDistractors,
      autoRotation: autoRotation,
      alternateRingDirections: alternateRingDirections,
      rotationSpeed: rotationSpeed,
      motionSpeed: motionSpeed,
    );
  }

  LevelInfo copyWith({
    int? levelNumber,
    GameMode? mode,
    int? gridSize,
    int? ringCount,
    List<int>? ringCapacities,
    int? totalCells,
    int? targetTimeSeconds,
    bool? hasDistractors,
    bool? alternateRingDirections,
    double? rotationSpeed,
    double? motionSpeed,
    bool? isUnlocked,
    int? stars,
    int? bestTimeMs,
  }) {
    return LevelInfo(
      levelNumber: levelNumber ?? this.levelNumber,
      mode: mode ?? this.mode,
      gridSize: gridSize ?? this.gridSize,
      ringCount: ringCount ?? this.ringCount,
      ringCapacities: ringCapacities ?? this.ringCapacities,
      totalCells: totalCells ?? this.totalCells,
      targetTimeSeconds: targetTimeSeconds ?? this.targetTimeSeconds,
      hasDistractors: hasDistractors ?? this.hasDistractors,
      alternateRingDirections:
          alternateRingDirections ?? this.alternateRingDirections,
      rotationSpeed: rotationSpeed ?? this.rotationSpeed,
      motionSpeed: motionSpeed ?? this.motionSpeed,
      isUnlocked: isUnlocked ?? this.isUnlocked,
      stars: stars ?? this.stars,
      bestTimeMs: bestTimeMs ?? this.bestTimeMs,
    );
  }

  @override
  List<Object?> get props => [
        levelNumber,
        mode,
        gridSize,
        ringCount,
        ringCapacities,
        totalCells,
        targetTimeSeconds,
        hasDistractors,
        alternateRingDirections,
        rotationSpeed,
        motionSpeed,
        isUnlocked,
        stars,
        bestTimeMs,
      ];
}
