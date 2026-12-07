import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/router/app_router.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../levels/domain/services/adaptive_difficulty_service.dart';
import '../../../levels/presentation/bloc/level_bloc.dart';
import '../../../levels/presentation/bloc/level_event.dart';
import '../../../reports/presentation/bloc/report_bloc.dart';
import '../../../reports/presentation/bloc/report_event.dart';
import '../../../settings/presentation/bloc/settings_cubit.dart';
import '../../domain/entities/game_config.dart';
import '../bloc/game_bloc.dart';
import '../bloc/game_event.dart';
import '../bloc/game_state.dart';
import '../widgets/classic_grid_view.dart';
import '../widgets/concentric_circle_board.dart';
import '../widgets/floating_digits_board.dart';
import '../widgets/game_pause_dialog.dart';
import '../widgets/game_result_dialog.dart';
import '../widgets/moving_train_board.dart';

class GamePage extends StatelessWidget {
  final GameConfig config;

  const GamePage({super.key, required this.config});

  @override
  Widget build(BuildContext context) {
    final userId = context.read<AuthBloc>().state.user?.uid ?? '';
    final settings = context.read<SettingsCubit>().state;
    final effectiveConfig = config.copyWith(
      colorCells: settings.colorCells,
      colorblindPalette: settings.colorblindPalette,
    );

    return BlocProvider<GameBloc>(
      create: (_) =>
          GameBloc(userId: userId)..add(GameInitRequested(effectiveConfig)),
      child: const _GameView(),
    );
  }
}

class _GameView extends StatefulWidget {
  const _GameView();

  @override
  State<_GameView> createState() => _GameViewState();
}

enum _SpeedPreset {
  slow('Slow', 0.65),
  medium('Medium', 1.0),
  fast('Fast', 1.55);

  final String label;
  final double multiplier;
  const _SpeedPreset(this.label, this.multiplier);
}

class _GameViewState extends State<_GameView> {
  static const Color _bgDark = Color(0xFF0F1220);
  static const Color _cardSurface = Color(0xFF161B2E);
  static const Color _mutedSlate = Color(0xFF94A3B8);

  _SpeedPreset _speedPreset = _SpeedPreset.medium;
  int? _hintTargetValue;
  Timer? _hintTimer;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (mounted) {
        context.read<GameBloc>().add(GameStartRequested());
      }
    });
  }

  @override
  void dispose() {
    _hintTimer?.cancel();
    super.dispose();
  }

  void _triggerHint(GameState state) {
    if (state.status != GameStatus.running) return;
    _hintTimer?.cancel();
    setState(() {
      _hintTargetValue = state.nextTargetValue;
    });
    _hintTimer = Timer(const Duration(milliseconds: 1200), () {
      if (mounted) {
        setState(() {
          _hintTargetValue = null;
        });
      }
    });
  }

  void _restartGame() {
    _hintTimer?.cancel();
    setState(() {
      _hintTargetValue = null;
    });
    final bloc = context.read<GameBloc>();
    bloc.add(GameRestartRequested());
    bloc.add(GameStartRequested());
  }

  void _showPauseDialog() {
    final bloc = context.read<GameBloc>();
    bloc.add(GamePauseRequested());

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return GamePauseDialog(
          onResume: () {
            Navigator.of(dialogContext).pop();
            bloc.add(GameResumeRequested());
          },
          onRestart: () {
            Navigator.of(dialogContext).pop();
            _restartGame();
          },
          onQuit: () {
            Navigator.of(dialogContext).pop();
            context.go(AppRoutes.home);
          },
        );
      },
    );
  }

  void _showResultDialog(GameState state, {int? previousBestTimeMs}) {
    final session = state.completedSession;
    if (session == null) return;

    VoidCallback? nextLevelAction;
    if (session.level > 0 &&
        session.level < AppConstants.maxLevel &&
        state.stars >= 1) {
      nextLevelAction = () {
        Navigator.of(context).pop();
        final defaultLevels = AdaptiveDifficultyService.getDefaultLevels();
        final nextLevel = defaultLevels.firstWhere(
          (l) => l.levelNumber == session.level + 1,
          orElse: () => defaultLevels.first,
        );
        final nextConfig = nextLevel.toGameConfig(tableType: session.tableType);
        context.pushReplacement(AppRoutes.game, extra: nextConfig);
      };
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return GameResultDialog(
          session: session,
          stars: state.stars,
          previousBestTimeMs: previousBestTimeMs,
          onNextLevel: nextLevelAction,
          onPlayAgain: () {
            Navigator.of(dialogContext).pop();
            _restartGame();
          },
          onContinue: () {
            Navigator.of(dialogContext).pop();
            context.go(AppRoutes.levels);
          },
        );
      },
    );
  }

  String _modeTitle(GameConfig config) {
    switch (config.mode) {
      case GameMode.classic:
        return config.tableType == TableType.letter
            ? 'Classic ABC'
            : 'Classic 123';
      case GameMode.concentricCircle:
        return 'Rotating Circles';
      case GameMode.movingTrain:
        return 'Moving Train';
      case GameMode.floatingDigits:
        return 'Floating Digits';
    }
  }

  String _formatTime(int ms) {
    final totalSeconds = ms ~/ 1000;
    final minutes = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (totalSeconds % 60).toString().padLeft(2, '0');
    final tenths = ((ms % 1000) ~/ 100).toString();
    return '$minutes:$seconds.$tenths';
  }

  Widget _buildGameBoard(BuildContext context, GameState state) {
    final isPaused = state.status != GameStatus.running;
    void onTap(cell) {
      if (_hintTargetValue != null && cell.value == _hintTargetValue) {
        setState(() => _hintTargetValue = null);
      }
      context.read<GameBloc>().add(GameCellTapped(cell));
    }

    switch (state.config.mode) {
      case GameMode.concentricCircle:
        return ConcentricCircleBoard(
          config: state.config,
          cells: state.cells,
          isPaused: isPaused,
          speedMultiplier: _speedPreset.multiplier,
          lastCorrectCellId: state.lastCorrectCellId,
          correctTapSeq: state.correctTapSeq,
          lastWrongCellId: state.lastWrongCellId,
          wrongTapSeq: state.wrongTapSeq,
          onCellTapped: onTap,
        );
      case GameMode.movingTrain:
        return MovingTrainBoard(
          config: state.config,
          cells: state.cells,
          isPaused: isPaused,
          speedMultiplier: _speedPreset.multiplier,
          lastCorrectCellId: state.lastCorrectCellId,
          correctTapSeq: state.correctTapSeq,
          lastWrongCellId: state.lastWrongCellId,
          wrongTapSeq: state.wrongTapSeq,
          onCellTapped: onTap,
        );
      case GameMode.floatingDigits:
        return FloatingDigitsBoard(
          config: state.config,
          cells: state.cells,
          isPaused: isPaused,
          lastCorrectCellId: state.lastCorrectCellId,
          correctTapSeq: state.correctTapSeq,
          lastWrongCellId: state.lastWrongCellId,
          wrongTapSeq: state.wrongTapSeq,
          onCellTapped: onTap,
        );
      case GameMode.classic:
        return ClassicGridView(
          gridSize: state.config.gridSize,
          cells: state.cells,
          wrongCellId: state.lastWrongCellId,
          hintCellValue: _hintTargetValue,
          useColorCells: state.config.colorCells,
          onCellTapped: onTap,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<GameBloc, GameState>(
      listenWhen: (prev, curr) => prev.status != curr.status,
      listener: (context, state) {
        if (state.status == GameStatus.completed ||
            state.status == GameStatus.timeUp) {
          final session = state.completedSession;
          int? previousBestTimeMs;

          if (session != null) {
            if (session.level > 0) {
              final levels = context.read<LevelBloc>().state.levels;
              for (final lvl in levels) {
                if (lvl.levelNumber == session.level) {
                  previousBestTimeMs = lvl.bestTimeMs;
                  break;
                }
              }
            }

            if (state.stars >= 1 && session.level > 0) {
              context.read<LevelBloc>().add(
                    LevelCompletedEvent(
                      session: session,
                      targetTimeSeconds: state.config.targetTimeSeconds,
                    ),
                  );
              context.read<SettingsCubit>().recordGamePlayed();
            }
            context.read<ReportBloc>().add(RecordSessionEvent(session));
          }
          _showResultDialog(state, previousBestTimeMs: previousBestTimeMs);
        }
      },
      builder: (context, state) {
        final mode = state.config.mode;
        final showProgressBar =
            mode == GameMode.classic || mode == GameMode.floatingDigits;
        final showSpeedSelector =
            mode == GameMode.concentricCircle || mode == GameMode.movingTrain;

        return PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, _) {
            if (didPop) return;
            _showPauseDialog();
          },
          child: Scaffold(
            backgroundColor: _bgDark,
            body: Stack(
              children: [
                SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    child: Column(
                      children: [
                        // 1. Top Bar (Back, Mode Title, Pause)
                        _buildTopBar(state),
                        const SizedBox(height: 12),

                        // 2. Stats Row (Mono Timer, Find Next Chip, Mistakes)
                        _buildStatsRow(state),
                        const SizedBox(height: 14),

                        // 3. Main Playfield
                        Expanded(
                          child: _buildGameBoard(context, state),
                        ),
                        const SizedBox(height: 12),

                        // 4. Mode-specific indicator (Progress bar OR Speed chips)
                        if (showProgressBar) _buildProgressBar(state),
                        if (showSpeedSelector) _buildSpeedSelector(),
                        const SizedBox(height: 12),

                        // 5. Bottom Controls (Hint/Restart for Classic; Pause/Restart for others)
                        _buildBottomActions(state),
                      ],
                    ),
                  ),
                ),

                // Subtle Wrong-Tap Edge Flash
                if (state.hasWrongTapFlash)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: Container(
                        color: AppColors.error.withValues(alpha: 0.14),
                      )
                          .animate()
                          .fadeIn(duration: 70.ms)
                          .fadeOut(duration: 180.ms),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildTopBar(GameState state) {
    return Row(
      children: [
        _circleActionButton(
          icon: Icons.arrow_back_rounded,
          onTap: _showPauseDialog,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            children: [
              Text(
                _modeTitle(state.config),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                  letterSpacing: -0.2,
                ),
              ),
              if (state.config.level > 0)
                Text(
                  'Level ${state.config.level}',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF22D3EE),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        _circleActionButton(
          icon: Icons.pause_rounded,
          onTap: _showPauseDialog,
        ),
      ],
    );
  }

  Widget _circleActionButton({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Ink(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: _cardSurface,
            shape: BoxShape.circle,
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.09),
              width: 1,
            ),
          ),
          child: Icon(icon, color: Colors.white, size: 20),
        ),
      ),
    );
  }

  Widget _buildStatsRow(GameState state) {
    final targetSec = state.config.targetTimeSeconds;
    final hasLimit = targetSec > 0;
    final remainingMs = hasLimit
        ? (targetSec * 1000 - state.elapsedMs).clamp(0, targetSec * 1000)
        : state.elapsedMs;
    final isLowTime = hasLimit && remainingMs <= 5000;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: _cardSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.08),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          // Timer (Large Monospace Digits)
          Expanded(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  isLowTime ? Icons.alarm_on_rounded : Icons.timer_outlined,
                  size: 16,
                  color: isLowTime
                      ? const Color(0xFFEF4444)
                      : const Color(0xFF22D3EE),
                ),
                const SizedBox(width: 5),
                Flexible(
                  child: Text(
                    _formatTime(hasLimit ? remainingMs : state.elapsedMs),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color:
                          isLowTime ? const Color(0xFFEF4444) : Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Glowing "Find next: X" Target Chip
          Container(
            key: ValueKey(state.nextTargetText),
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 6),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF7C3AED), Color(0xFF06B6D4)],
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
              ),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF06B6D4).withValues(alpha: 0.35),
                  blurRadius: 12,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Find next: ',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Colors.white70,
                  ),
                ),
                Text(
                  state.nextTargetText,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          )
              .animate(key: ValueKey(state.nextTargetText))
              .scale(duration: 180.ms, curve: Curves.easeOutBack),

          // Mistakes Counter
          Expanded(
            child: Align(
              alignment: Alignment.centerRight,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: state.errors > 0
                      ? const Color(0xFFEF4444).withValues(alpha: 0.16)
                      : Colors.white.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: state.errors > 0
                        ? const Color(0xFFEF4444).withValues(alpha: 0.45)
                        : Colors.transparent,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.close_rounded,
                      size: 14,
                      color: state.errors > 0
                          ? const Color(0xFFF87171)
                          : _mutedSlate,
                    ),
                    const SizedBox(width: 3),
                    Text(
                      '${state.errors}',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: state.errors > 0
                            ? const Color(0xFFF87171)
                            : _mutedSlate,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProgressBar(GameState state) {
    final total = state.config.totalCells;
    final done = state.completedCount;
    final fraction = total > 0 ? (done / total).clamp(0.0, 1.0) : 0.0;

    return Row(
      children: [
        Expanded(
          child: Container(
            height: 7,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(8),
            ),
            child: FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: fraction,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF7C3AED), Color(0xFF22D3EE)],
                  ),
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Text(
          '$done/$total',
          style: const TextStyle(
            fontFamily: 'monospace',
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: _mutedSlate,
          ),
        ),
      ],
    );
  }

  Widget _buildSpeedSelector() {
    return Container(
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
        children: _SpeedPreset.values.map((preset) {
          final isSelected = _speedPreset == preset;
          return Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => setState(() => _speedPreset = preset),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(vertical: 7),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  gradient: isSelected
                      ? const LinearGradient(
                          colors: [Color(0xFF7C3AED), Color(0xFF22D3EE)],
                        )
                      : null,
                ),
                alignment: Alignment.center,
                child: Text(
                  preset.label,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight:
                        isSelected ? FontWeight.w800 : FontWeight.w500,
                    color: isSelected ? _bgDark : _mutedSlate,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildBottomActions(GameState state) {
    final isClassic = state.config.mode == GameMode.classic;

    return Row(
      children: [
        Expanded(
          child: SizedBox(
            height: 46,
            child: OutlinedButton.icon(
              icon: Icon(
                isClassic
                    ? Icons.lightbulb_outline_rounded
                    : Icons.pause_rounded,
                size: 18,
                color: isClassic ? const Color(0xFF22D3EE) : Colors.white,
              ),
              label: Text(
                isClassic ? 'Hint' : 'Pause',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: isClassic ? const Color(0xFF22D3EE) : Colors.white,
                ),
              ),
              style: OutlinedButton.styleFrom(
                backgroundColor: _cardSurface,
                side: BorderSide(
                  color: isClassic
                      ? const Color(0xFF22D3EE).withValues(alpha: 0.35)
                      : Colors.white.withValues(alpha: 0.12),
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              onPressed: isClassic
                  ? () => _triggerHint(state)
                  : _showPauseDialog,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: SizedBox(
            height: 46,
            child: OutlinedButton.icon(
              icon: const Icon(
                Icons.refresh_rounded,
                size: 18,
                color: Colors.white,
              ),
              label: const Text(
                'Restart',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              style: OutlinedButton.styleFrom(
                backgroundColor: _cardSurface,
                side: BorderSide(
                  color: Colors.white.withValues(alpha: 0.12),
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              onPressed: _restartGame,
            ),
          ),
        ),
      ],
    );
  }
}
