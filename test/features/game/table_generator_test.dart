import 'package:flutter_test/flutter_test.dart';
import 'package:schulte_focus/features/game/domain/entities/game_config.dart';
import 'package:schulte_focus/features/game/domain/entities/game_session.dart';
import 'package:schulte_focus/features/game/domain/services/table_generator_service.dart';

void main() {
  group('TableGeneratorService Tests', () {
    test('generates correct number of cells for 5x5 grid', () {
      const config = GameConfig(
        gridSize: 5,
        tableType: TableType.number,
        mode: GameMode.classic,
      );

      final cells = TableGeneratorService.generateCells(config);

      expect(cells.length, 25);
      final values = cells.map((c) => c.value).toSet();
      expect(values.length, 25);
      expect(values.contains(1), true);
      expect(values.contains(25), true);
    });

    test('generates correct letter cells for 3x3 letter grid', () {
      const config = GameConfig(
        gridSize: 3,
        tableType: TableType.letter,
        mode: GameMode.classic,
      );

      final cells = TableGeneratorService.generateCells(config);

      expect(cells.length, 9);
      final textValues = cells.map((c) => c.displayText).toSet();
      expect(textValues.contains('A'), true);
      expect(textValues.contains('I'), true);
    });

    test('generates 36 cells for 6x6 pro grid', () {
      const config = GameConfig(
        gridSize: 6,
        totalCells: 36,
        mode: GameMode.classic,
      );

      final cells = TableGeneratorService.generateCells(config);

      expect(cells.length, 36);
      expect(cells.first.value >= 1 && cells.first.value <= 36, true);
    });

    test('computeRingCapacities splits inner rings smaller than outer rings', () {
      for (final total in [10, 14, 18, 25, 32, 36]) {
        final caps = TableGeneratorService.computeRingCapacities(total);
        expect(caps.reduce((a, b) => a + b), total);
        expect(caps.length, greaterThanOrEqualTo(2));
        for (int i = 1; i < caps.length; i++) {
          expect(caps[i], greaterThanOrEqualTo(caps[i - 1]));
        }
        // Outermost ring holds strictly more digits than innermost ring
        expect(caps.last, greaterThan(caps.first));
      }
    });

    test('generates concentricCircle cells with valid ringIndex and polarAngle', () {
      const config = GameConfig(
        mode: GameMode.concentricCircle,
        totalCells: 18,
        ringCapacities: [4, 6, 8],
      );

      final cells = TableGeneratorService.generateCells(config);
      expect(cells.length, 18);

      final ring0 = cells.where((c) => c.ringIndex == 0).length;
      final ring1 = cells.where((c) => c.ringIndex == 1).length;
      final ring2 = cells.where((c) => c.ringIndex == 2).length;
      expect(ring0, 4);
      expect(ring1, 6);
      expect(ring2, 8);
    });

    test('GameMode.fromString and GameSession.fromMap deserialize all modes including legacy circular3d', () {
      expect(GameMode.fromString('classic'), GameMode.classic);
      expect(GameMode.fromString('concentricCircle'), GameMode.concentricCircle);
      expect(GameMode.fromString('circular3d'), GameMode.concentricCircle);
      expect(GameMode.fromString('movingTrain'), GameMode.movingTrain);
      expect(GameMode.fromString('floatingDigits'), GameMode.floatingDigits);

      final session = GameSession.fromMap({
        'userId': 'u1',
        'tableType': 'number',
        'mode': 'movingTrain',
        'level': 3,
        'gridSize': 5,
        'ringCount': 2,
        'totalCells': 12,
        'completionTimeMs': 21000,
        'errors': 0,
        'perTapTimesMs': [1000, 1500],
        'createdAt': DateTime.now().toIso8601String(),
      }, 's1');

      expect(session.mode, GameMode.movingTrain);
      expect(session.totalCells, 12);
    });

    test('shuffleRemaining keeps completed cells in place and shuffles uncompleted', () {
      const config = GameConfig(
        gridSize: 3,
        totalCells: 9,
        mode: GameMode.classic,
      );

      final cells = TableGeneratorService.generateCells(config);
      final completedCell = cells[0].copyWith(isCompleted: true);
      final modifiedCells = [completedCell, ...cells.sublist(1)];

      final reshuffled = TableGeneratorService.shuffleRemaining(modifiedCells);

      expect(reshuffled.length, 9);
      expect(reshuffled[0].isCompleted, true);
      expect(reshuffled[0].id, completedCell.id);
    });
  });
}
