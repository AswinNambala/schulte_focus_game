import 'package:equatable/equatable.dart';

enum TableType { number, letter }

enum GameMode {
  classic,
  concentricCircle,
  movingTrain,
  floatingDigits;

  String get displayName {
    switch (this) {
      case GameMode.classic:
        return 'Classic Grid';
      case GameMode.concentricCircle:
        return 'Rotating Circles';
      case GameMode.movingTrain:
        return 'Moving Train';
      case GameMode.floatingDigits:
        return 'Floating Digits';
    }
  }

  String get shortLabel {
    switch (this) {
      case GameMode.classic:
        return 'Classic';
      case GameMode.concentricCircle:
        return 'Circles';
      case GameMode.movingTrain:
        return 'Train';
      case GameMode.floatingDigits:
        return 'Floating';
    }
  }

  static GameMode fromString(String? value) {
    switch (value) {
      case 'concentricCircle':
      case 'circular3d': // Legacy backwards compatibility
        return GameMode.concentricCircle;
      case 'movingTrain':
        return GameMode.movingTrain;
      case 'floatingDigits':
        return GameMode.floatingDigits;
      case 'classic':
      default:
        return GameMode.classic;
    }
  }
}

class GameConfig extends Equatable {
  final TableType tableType;
  final GameMode mode;
  final int gridSize; // For classic (3 => 3x3, 4 => 4x4, 5 => 5x5, etc.)
  final int ringCount; // For concentric circles (2, 3, or 4)
  final List<int> ringCapacities; // Explicit inner-to-outer ring sizes
  final int totalCells;
  final int level;
  final int targetTimeSeconds;
  final bool colorCells;
  final bool colorblindPalette;
  final bool distractorRotations;
  final bool autoRotation;
  final bool alternateRingDirections;
  final double rotationSpeed; // Radians/sec for concentric circles
  final double motionSpeed; // Unified speed scalar (px/s for train & floating)

  const GameConfig({
    this.tableType = TableType.number,
    this.mode = GameMode.classic,
    this.gridSize = 5,
    this.ringCount = 2,
    this.ringCapacities = const [],
    int? totalCells,
    this.level = 1,
    this.targetTimeSeconds = 60,
    this.colorCells = true,
    this.colorblindPalette = false,
    this.distractorRotations = false,
    this.autoRotation = false,
    this.alternateRingDirections = false,
    this.rotationSpeed = 0.35,
    this.motionSpeed = 70.0,
  }) : totalCells = totalCells ??
            (mode == GameMode.classic
                ? gridSize * gridSize
                : (ringCount == 1 ? 8 : (ringCount == 2 ? 12 : (ringCount == 3 ? 21 : 32))));

  GameConfig copyWith({
    TableType? tableType,
    GameMode? mode,
    int? gridSize,
    int? ringCount,
    List<int>? ringCapacities,
    int? totalCells,
    int? level,
    int? targetTimeSeconds,
    bool? colorCells,
    bool? colorblindPalette,
    bool? distractorRotations,
    bool? autoRotation,
    bool? alternateRingDirections,
    double? rotationSpeed,
    double? motionSpeed,
  }) {
    return GameConfig(
      tableType: tableType ?? this.tableType,
      mode: mode ?? this.mode,
      gridSize: gridSize ?? this.gridSize,
      ringCount: ringCount ?? this.ringCount,
      ringCapacities: ringCapacities ?? this.ringCapacities,
      totalCells: totalCells ?? this.totalCells,
      level: level ?? this.level,
      targetTimeSeconds: targetTimeSeconds ?? this.targetTimeSeconds,
      colorCells: colorCells ?? this.colorCells,
      colorblindPalette: colorblindPalette ?? this.colorblindPalette,
      distractorRotations: distractorRotations ?? this.distractorRotations,
      autoRotation: autoRotation ?? this.autoRotation,
      alternateRingDirections: alternateRingDirections ?? this.alternateRingDirections,
      rotationSpeed: rotationSpeed ?? this.rotationSpeed,
      motionSpeed: motionSpeed ?? this.motionSpeed,
    );
  }

  @override
  List<Object?> get props => [
        tableType,
        mode,
        gridSize,
        ringCount,
        ringCapacities,
        totalCells,
        level,
        targetTimeSeconds,
        colorCells,
        colorblindPalette,
        distractorRotations,
        autoRotation,
        alternateRingDirections,
        rotationSpeed,
        motionSpeed,
      ];
}
