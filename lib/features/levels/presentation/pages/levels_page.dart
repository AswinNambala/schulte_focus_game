import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/router/app_router.dart';
import '../../../game/domain/entities/game_config.dart';
import '../../domain/entities/level_info.dart';
import '../bloc/level_bloc.dart';
import '../bloc/level_event.dart';
import '../bloc/level_state.dart';

class LevelsPage extends StatefulWidget {
  const LevelsPage({super.key});

  @override
  State<LevelsPage> createState() => _LevelsPageState();
}

class _LevelsPageState extends State<LevelsPage> {
  TableType _selectedTableType = TableType.number;
  GameMode? _selectedModeFilter; // null = All modes

  @override
  void initState() {
    super.initState();
    context.read<LevelBloc>().add(LoadLevelsEvent());
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Training Levels (1–50)'),
      ),
      body: BlocBuilder<LevelBloc, LevelState>(
        builder: (context, state) {
          if (state.status == LevelStatus.loading && state.levels.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }

          final filteredLevels = _selectedModeFilter == null
              ? state.levels
              : state.levels
                  .where((l) => l.mode == _selectedModeFilter)
                  .toList();

          return Column(
            children: [
              // Table Type Selector
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 6),
                child: SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<TableType>(
                    showSelectedIcon: false,
                    style: const ButtonStyle(
                      visualDensity: VisualDensity.compact,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    segments: const [
                      ButtonSegment(
                        value: TableType.number,
                        label: Text('Numbers (123)'),
                        icon: Icon(Icons.tag_rounded, size: 16),
                      ),
                      ButtonSegment(
                        value: TableType.letter,
                        label: Text('Letters (ABC)'),
                        icon: Icon(Icons.sort_by_alpha_rounded, size: 16),
                      ),
                    ],
                    selected: {_selectedTableType},
                    onSelectionChanged: (set) {
                      setState(() {
                        _selectedTableType = set.first;
                      });
                    },
                  ),
                ),
              ),

              // Mode Filter Chips
              SizedBox(
                height: 44,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    _buildFilterChip(null, 'All Modes', Icons.apps_rounded),
                    const SizedBox(width: 8),
                    _buildFilterChip(
                      GameMode.classic,
                      GameMode.classic.shortLabel,
                      Icons.grid_4x4_rounded,
                    ),
                    const SizedBox(width: 8),
                    _buildFilterChip(
                      GameMode.concentricCircle,
                      GameMode.concentricCircle.shortLabel,
                      Icons.donut_large_rounded,
                    ),
                    const SizedBox(width: 8),
                    _buildFilterChip(
                      GameMode.movingTrain,
                      GameMode.movingTrain.shortLabel,
                      Icons.train_rounded,
                    ),
                    const SizedBox(width: 8),
                    _buildFilterChip(
                      GameMode.floatingDigits,
                      GameMode.floatingDigits.shortLabel,
                      Icons.bubble_chart_rounded,
                    ),
                  ],
                ),
              ),

              // Level Cards Grid
              Expanded(
                child: GridView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    childAspectRatio: 0.84,
                  ),
                  itemCount: filteredLevels.length,
                  itemBuilder: (context, index) {
                    final level = filteredLevels[index];
                    return _LevelCard(
                      level: level,
                      isDark: isDark,
                      onTap: () {
                        if (level.isUnlocked) {
                          final config = level.toGameConfig(
                            tableType: _selectedTableType,
                          );
                          context.push(AppRoutes.game, extra: config);
                        } else {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Level ${level.levelNumber} is locked! Complete Level ${level.levelNumber - 1} to unlock.',
                              ),
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                        }
                      },
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildFilterChip(GameMode? mode, String label, IconData icon) {
    final selected = _selectedModeFilter == mode;
    return FilterChip(
      selected: selected,
      showCheckmark: false,
      avatar: Icon(icon, size: 15),
      label: Text(label, style: const TextStyle(fontSize: 12)),
      visualDensity: VisualDensity.compact,
      onSelected: (_) {
        setState(() {
          _selectedModeFilter = mode;
        });
      },
    );
  }
}

class _LevelCard extends StatelessWidget {
  final LevelInfo level;
  final bool isDark;
  final VoidCallback onTap;

  const _LevelCard({
    required this.level,
    required this.isDark,
    required this.onTap,
  });

  Color _modeAccent(GameMode mode) {
    switch (mode) {
      case GameMode.classic:
        return AppColors.primary;
      case GameMode.concentricCircle:
        return Colors.cyanAccent.shade400;
      case GameMode.movingTrain:
        return Colors.orangeAccent;
      case GameMode.floatingDigits:
        return Colors.purpleAccent;
    }
  }

  IconData _modeIcon(GameMode mode) {
    switch (mode) {
      case GameMode.classic:
        return Icons.grid_4x4_rounded;
      case GameMode.concentricCircle:
        return Icons.donut_large_rounded;
      case GameMode.movingTrain:
        return Icons.train_rounded;
      case GameMode.floatingDigits:
        return Icons.bubble_chart_rounded;
    }
  }

  String _formatBestTime(int ms) {
    final seconds = ms / 1000.0;
    return '${seconds.toStringAsFixed(1)}s';
  }

  @override
  Widget build(BuildContext context) {
    final isUnlocked = level.isUnlocked;
    final accent = _modeAccent(level.mode);
    final sizeLabel = level.mode == GameMode.classic
        ? '${level.gridSize}x${level.gridSize}'
        : '${level.totalCells} items';

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Ink(
          decoration: BoxDecoration(
            color: isUnlocked
                ? (isDark ? AppColors.darkSurface : AppColors.lightSurface)
                : (isDark ? Colors.grey[900] : Colors.grey[200]),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isUnlocked
                  ? accent.withValues(alpha: 0.45)
                  : Colors.grey.withValues(alpha: 0.2),
              width: 1.5,
            ),
            boxShadow: isUnlocked
                ? [
                    BoxShadow(
                      color: accent.withValues(alpha: 0.1),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : null,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (isUnlocked) ...[
                    // Mode Pill
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(_modeIcon(level.mode), size: 11, color: accent),
                          const SizedBox(width: 3),
                          Text(
                            level.mode.shortLabel,
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w700,
                              color: accent,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'LVL ${level.levelNumber}',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$sizeLabel • ${level.targetTimeSeconds}s',
                      style: TextStyle(
                        fontSize: 10.5,
                        color: Colors.grey[400],
                      ),
                    ),
                    const SizedBox(height: 5),
                    // Stars
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(3, (starIdx) {
                        final earned = starIdx < level.stars;
                        return Icon(
                          earned
                              ? Icons.star_rounded
                              : Icons.star_outline_rounded,
                          color: earned ? Colors.amber : Colors.grey[600],
                          size: 15,
                        );
                      }),
                    ),
                    // Best Time Badge
                    if (level.bestTimeMs != null) ...[
                      const SizedBox(height: 4),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.bolt_rounded,
                            size: 11,
                            color: AppColors.success,
                          ),
                          const SizedBox(width: 2),
                          Text(
                            _formatBestTime(level.bestTimeMs!),
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: AppColors.success,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ] else ...[
                    Icon(
                      Icons.lock_rounded,
                      color: Colors.grey[600],
                      size: 24,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Lvl ${level.levelNumber}',
                      style: TextStyle(
                        color: Colors.grey[500],
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      level.mode.shortLabel,
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontSize: 10,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    ).animate().scale(duration: 180.ms);
  }
}
