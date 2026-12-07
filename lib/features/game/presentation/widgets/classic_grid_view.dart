import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../domain/entities/game_cell.dart';

class ClassicGridView extends StatelessWidget {
  final int gridSize;
  final List<GameCell> cells;
  final ValueChanged<GameCell> onCellTapped;
  final String? wrongCellId;
  final int? hintCellValue;
  final bool useColorCells;

  const ClassicGridView({
    super.key,
    required this.gridSize,
    required this.cells,
    required this.onCellTapped,
    this.wrongCellId,
    this.hintCellValue,
    this.useColorCells = true,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final availableSize = constraints.maxWidth < constraints.maxHeight
            ? constraints.maxWidth
            : constraints.maxHeight;
        final gridDimension = availableSize - 8;
        final spacing = gridSize >= 6 ? 6.0 : 10.0;

        return RepaintBoundary(
          child: Center(
            child: SizedBox(
              width: gridDimension,
              height: gridDimension,
              child: GridView.builder(
                physics: const NeverScrollableScrollPhysics(),
                itemCount: cells.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: gridSize,
                  crossAxisSpacing: spacing,
                  mainAxisSpacing: spacing,
                  childAspectRatio: 1.0,
                ),
                itemBuilder: (context, index) {
                  final cell = cells[index];
                  return _ClassicCellWidget(
                    key: ValueKey(cell.id),
                    cell: cell,
                    isWrong: wrongCellId == cell.id,
                    isHinted: !cell.isCompleted && hintCellValue == cell.value,
                    useColorCells: useColorCells,
                    onTap: () => onCellTapped(cell),
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ClassicCellWidget extends StatelessWidget {
  final GameCell cell;
  final bool isWrong;
  final bool isHinted;
  final bool useColorCells;
  final VoidCallback onTap;

  const _ClassicCellWidget({
    super.key,
    required this.cell,
    required this.isWrong,
    required this.isHinted,
    required this.useColorCells,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    // State 2: Correctly tapped (dimmed tile with green check glow)
    if (cell.isCompleted) {
      return AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          color: const Color(0xFF0E1D21),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: const Color(0xFF22C55E).withValues(alpha: 0.45),
            width: 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF22C55E).withValues(alpha: 0.14),
              blurRadius: 10,
              spreadRadius: 0.5,
            ),
          ],
        ),
        child: Center(
          child: Icon(
            Icons.check_rounded,
            color: const Color(0xFF22C55E).withValues(alpha: 0.78),
            size: 22,
          ),
        ),
      );
    }

    // State 1 (Untapped) & State 3 (Wrong tap red outline / Hint cyan glow)
    final Color baseFill = useColorCells
        ? Color.alphaBlend(
            cell.color.withValues(alpha: 0.16),
            const Color(0xFF161B2E),
          )
        : const Color(0xFF161B2E);

    final Color borderColor = isWrong
        ? const Color(0xFFEF4444)
        : isHinted
            ? const Color(0xFF22D3EE)
            : (useColorCells
                ? cell.color.withValues(alpha: 0.42)
                : Colors.white.withValues(alpha: 0.12));

    final List<BoxShadow> shadows = isWrong
        ? [
            BoxShadow(
              color: const Color(0xFFEF4444).withValues(alpha: 0.45),
              blurRadius: 14,
              spreadRadius: 1,
            ),
          ]
        : isHinted
            ? [
                BoxShadow(
                  color: const Color(0xFF22D3EE).withValues(alpha: 0.50),
                  blurRadius: 16,
                  spreadRadius: 1.5,
                ),
              ]
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.28),
                  blurRadius: 6,
                  offset: const Offset(0, 3),
                ),
              ];

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        splashColor: const Color(0xFF22D3EE).withValues(alpha: 0.2),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          decoration: BoxDecoration(
            color: isWrong
                ? const Color(0xFF3A1522)
                : isHinted
                    ? const Color(0xFF15304A)
                    : baseFill,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: borderColor,
              width: (isWrong || isHinted) ? 2.2 : 1.15,
            ),
            boxShadow: shadows,
          ),
          child: Center(
            child: Transform.rotate(
              angle: cell.distractorAngle,
              child: Padding(
                padding: const EdgeInsets.all(4.0),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    cell.displayText,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.3,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ).animate().scale(duration: 140.ms, curve: Curves.easeOut);
  }
}
