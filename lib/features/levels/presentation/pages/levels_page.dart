import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_constants.dart';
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
  static const Color _bgDark = Color(0xFF0B1020);
  static const Color _cardSurface = Color(0xFF141B30);
  static const Color _mutedSlate = Color(0xFF94A3B8);

  TableType _selectedTableType = TableType.number;
  GameMode? _selectedModeFilter; // null = All modes

  @override
  void initState() {
    super.initState();
    context.read<LevelBloc>().add(LoadLevelsEvent());
  }

  Color _modeAccent(GameMode? mode) {
    switch (mode) {
      case GameMode.classic:
        return const Color(0xFF60A5FA);
      case GameMode.concentricCircle:
        return const Color(0xFF22D3EE);
      case GameMode.movingTrain:
        return const Color(0xFFFB923C);
      case GameMode.floatingDigits:
        return const Color(0xFFE879F9);
      case null:
        return const Color(0xFF38BDF8);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgDark,
      body: SafeArea(
        bottom: false,
        child: BlocBuilder<LevelBloc, LevelState>(
          builder: (context, state) {
            if (state.status == LevelStatus.loading && state.levels.isEmpty) {
              return const Center(
                child: CircularProgressIndicator(color: Color(0xFF22D3EE)),
              );
            }

            final totalStars = state.levels.fold<int>(
              0,
              (sum, lvl) => sum + lvl.stars,
            );
            final maxStars = AppConstants.maxLevel * 3;

            final filteredLevels = _selectedModeFilter == null
                ? state.levels
                : state.levels
                    .where((l) => l.mode == _selectedModeFilter)
                    .toList();

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header Row: Title + Progress Pill
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Training Levels',
                            style: TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                              letterSpacing: -0.5,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            '50 progressive focus challenges',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: _mutedSlate,
                            ),
                          ),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: _cardSurface,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.09),
                            width: 1,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.star_rounded,
                              color: Color(0xFFFBBF24),
                              size: 16,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '$totalStars/$maxStars',
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                // Gradient Pill Segmented Toggle (Numbers 123 / Letters ABC)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  child: _buildTableTypeToggle(),
                ),
                const SizedBox(height: 12),

                // Mode Filter Pills
                SizedBox(
                  height: 38,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    children: [
                      _buildFilterPill(null, 'All Modes', Icons.apps_rounded),
                      const SizedBox(width: 8),
                      _buildFilterPill(
                        GameMode.classic,
                        GameMode.classic.shortLabel,
                        Icons.dialpad_rounded,
                      ),
                      const SizedBox(width: 8),
                      _buildFilterPill(
                        GameMode.concentricCircle,
                        GameMode.concentricCircle.shortLabel,
                        Icons.donut_large_rounded,
                      ),
                      const SizedBox(width: 8),
                      _buildFilterPill(
                        GameMode.movingTrain,
                        GameMode.movingTrain.shortLabel,
                        Icons.train_rounded,
                      ),
                      const SizedBox(width: 8),
                      _buildFilterPill(
                        GameMode.floatingDigits,
                        GameMode.floatingDigits.shortLabel,
                        Icons.bubble_chart_rounded,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // 3-Column Level Cards Grid
                Expanded(
                  child: GridView.builder(
                    padding: const EdgeInsets.fromLTRB(18, 4, 18, 110),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10,
                      childAspectRatio: 0.80,
                    ),
                    itemCount: filteredLevels.length,
                    itemBuilder: (context, index) {
                      final level = filteredLevels[index];
                      final isCurrent =
                          level.levelNumber == state.highestUnlocked;
                      return _LevelCard(
                        level: level,
                        isCurrent: isCurrent,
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
      ),
    );
  }

  Widget _buildTableTypeToggle() {
    return Container(
      height: 44,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: _cardSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.08),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          _buildSegmentOption(
            type: TableType.number,
            label: 'Numbers (123)',
            icon: Icons.tag_rounded,
          ),
          _buildSegmentOption(
            type: TableType.letter,
            label: 'Letters (ABC)',
            icon: Icons.sort_by_alpha_rounded,
          ),
        ],
      ),
    );
  }

  Widget _buildSegmentOption({
    required TableType type,
    required String label,
    required IconData icon,
  }) {
    final isSelected = _selectedTableType == type;
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          setState(() {
            _selectedTableType = type;
          });
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            gradient: isSelected
                ? const LinearGradient(
                    colors: [Color(0xFF6366F1), Color(0xFF22D3EE)],
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                  )
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 16,
                color: isSelected ? _bgDark : _mutedSlate,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: isSelected ? _bgDark : _mutedSlate,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFilterPill(GameMode? mode, String label, IconData icon) {
    final isSelected = _selectedModeFilter == mode;
    final accent = _modeAccent(mode);

    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedModeFilter = mode;
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected ? accent.withValues(alpha: 0.16) : _cardSurface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isSelected
                ? accent.withValues(alpha: 0.6)
                : Colors.white.withValues(alpha: 0.08),
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 14,
              color: isSelected ? accent : _mutedSlate,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: isSelected ? Colors.white : _mutedSlate,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LevelCard extends StatelessWidget {
  final LevelInfo level;
  final bool isCurrent;
  final VoidCallback onTap;

  const _LevelCard({
    required this.level,
    required this.isCurrent,
    required this.onTap,
  });

  static const Color _cardSurface = Color(0xFF141B30);
  static const Color _lockedSurface = Color(0xFF0E1426);
  static const Color _mutedSlate = Color(0xFF94A3B8);

  Color _modeAccent(GameMode mode) {
    switch (mode) {
      case GameMode.classic:
        return const Color(0xFF60A5FA);
      case GameMode.concentricCircle:
        return const Color(0xFF22D3EE);
      case GameMode.movingTrain:
        return const Color(0xFFFB923C);
      case GameMode.floatingDigits:
        return const Color(0xFFE879F9);
    }
  }

  Color _modeGlow(GameMode mode) {
    switch (mode) {
      case GameMode.classic:
        return const Color(0xFF1D4ED8);
      case GameMode.concentricCircle:
        return const Color(0xFF0E7490);
      case GameMode.movingTrain:
        return const Color(0xFFC2410C);
      case GameMode.floatingDigits:
        return const Color(0xFF9333EA);
    }
  }

  IconData _modeIcon(GameMode mode) {
    switch (mode) {
      case GameMode.classic:
        return Icons.dialpad_rounded;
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
    final glow = _modeGlow(level.mode);
    final sizeLabel = level.mode == GameMode.classic
        ? '${level.gridSize}×${level.gridSize}'
        : '${level.totalCells}';

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            color: isUnlocked ? null : _lockedSurface,
            gradient: isUnlocked
                ? RadialGradient(
                    center: const Alignment(0.85, -0.85),
                    radius: 1.4,
                    colors: [
                      glow.withValues(alpha: isCurrent ? 0.36 : 0.22),
                      _cardSurface,
                    ],
                  )
                : null,
            border: Border.all(
              color: isCurrent
                  ? accent.withValues(alpha: 0.75)
                  : (isUnlocked
                      ? Colors.white.withValues(alpha: 0.10)
                      : Colors.white.withValues(alpha: 0.05)),
              width: isCurrent ? 1.5 : 1,
            ),
            boxShadow: isCurrent
                ? [
                    BoxShadow(
                      color: accent.withValues(alpha: 0.18),
                      blurRadius: 14,
                      offset: const Offset(0, 6),
                    ),
                  ]
                : null,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (isUnlocked) ...[
                    // Mode Badge Pill
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(10),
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
                    const SizedBox(height: 6),
                    Text(
                      'LVL ${level.levelNumber}',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$sizeLabel • ${level.targetTimeSeconds}s',
                      style: const TextStyle(
                        fontSize: 10.5,
                        color: _mutedSlate,
                      ),
                    ),
                    const SizedBox(height: 6),
                    // Stars
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(3, (starIdx) {
                        final earned = starIdx < level.stars;
                        return Icon(
                          earned
                              ? Icons.star_rounded
                              : Icons.star_outline_rounded,
                          color: earned
                              ? const Color(0xFFFBBF24)
                              : Colors.white.withValues(alpha: 0.25),
                          size: 15,
                        );
                      }),
                    ),
                    // Best Time Pill
                    if (level.bestTimeMs != null) ...[
                      const SizedBox(height: 5),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF0F2E2A),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.bolt_rounded,
                              size: 11,
                              color: Color(0xFF22C55E),
                            ),
                            const SizedBox(width: 2),
                            Text(
                              _formatBestTime(level.bestTimeMs!),
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF22C55E),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ] else ...[
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.05),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.lock_rounded,
                        color: Color(0xFF475569),
                        size: 17,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'LVL ${level.levelNumber}',
                      style: const TextStyle(
                        color: Color(0xFF64748B),
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      level.mode.shortLabel,
                      style: const TextStyle(
                        color: Color(0xFF475569),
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
    ).animate().fadeIn(duration: 180.ms);
  }
}
