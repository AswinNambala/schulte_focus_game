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
import '../widgets/game_hud.dart';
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
      create: (_) => GameBloc(userId: userId)..add(GameInitRequested(effectiveConfig)),
      child: const _GameView(),
    );
  }
}

class _GameView extends StatefulWidget {
  const _GameView();

  @override
  State<_GameView> createState() => _GameViewState();
}

class _GameViewState extends State<_GameView> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (mounted) {
        context.read<GameBloc>().add(GameStartRequested());
      }
    });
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
            bloc.add(GameRestartRequested());
            bloc.add(GameStartRequested());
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
            context.read<GameBloc>().add(GameRestartRequested());
            context.read<GameBloc>().add(GameStartRequested());
          },
          onContinue: () {
            Navigator.of(dialogContext).pop();
            context.go(AppRoutes.levels);
          },
        );
      },
    );
  }

  Widget _buildGameBoard(BuildContext context, GameState state) {
    final isPaused = state.status != GameStatus.running;
    void onTap(cell) => context.read<GameBloc>().add(GameCellTapped(cell));

    switch (state.config.mode) {
      case GameMode.concentricCircle:
        return ConcentricCircleBoard(
          config: state.config,
          cells: state.cells,
          isPaused: isPaused,
          onCellTapped: onTap,
        );
      case GameMode.movingTrain:
        return MovingTrainBoard(
          config: state.config,
          cells: state.cells,
          isPaused: isPaused,
          onCellTapped: onTap,
        );
      case GameMode.floatingDigits:
        return FloatingDigitsBoard(
          config: state.config,
          cells: state.cells,
          isPaused: isPaused,
          onCellTapped: onTap,
        );
      case GameMode.classic:
        return Center(
          child: ClassicGridView(
            gridSize: state.config.gridSize,
            cells: state.cells,
            onCellTapped: onTap,
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<GameBloc, GameState>(
      listenWhen: (prev, curr) => prev.status != curr.status,
      listener: (context, state) {
        if (state.status == GameStatus.completed || state.status == GameStatus.timeUp) {
          final session = state.completedSession;
          int? previousBestTimeMs;

          if (session != null) {
            // Capture previous best time for this level before updating LevelBloc
            if (session.level > 0) {
              final levels = context.read<LevelBloc>().state.levels;
              for (final lvl in levels) {
                if (lvl.levelNumber == session.level) {
                  previousBestTimeMs = lvl.bestTimeMs;
                  break;
                }
              }
            }

            // 1. Only store progress and update streak if level was cleared (stars >= 1 and level > 0)
            if (state.stars >= 1 && session.level > 0) {
              context.read<LevelBloc>().add(
                    LevelCompletedEvent(
                      session: session,
                      targetTimeSeconds: state.config.targetTimeSeconds,
                    ),
                  );
              context.read<SettingsCubit>().recordGamePlayed();
            }
            // 2. Always record session in ReportBloc for analytics
            context.read<ReportBloc>().add(RecordSessionEvent(session));
          }
          _showResultDialog(state, previousBestTimeMs: previousBestTimeMs);
        }
      },
      builder: (context, state) {
        return PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, _) {
            if (didPop) return;
            _showPauseDialog();
          },
          child: Scaffold(
            body: Stack(
              children: [
                SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    child: Column(
                      children: [
                        GameHud(
                          nextTarget: state.nextTargetText,
                          elapsedMs: state.elapsedMs,
                          targetTimeSeconds: state.config.targetTimeSeconds,
                          errors: state.errors,
                          onPause: _showPauseDialog,
                        ),
                        const SizedBox(height: 12),
                        // Prominent Next Target Display (Number or Letter to select)
                        _buildTargetBanner(context, state),
                        const SizedBox(height: 12),
                        Expanded(
                          child: _buildGameBoard(context, state),
                        ),
                      ],
                    ),
                  ),
                ),

                // Wrong Tap Red Flash Overlay
                if (state.hasWrongTapFlash)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: Container(
                        color: AppColors.error.withValues(alpha: 0.25),
                      )
                          .animate()
                          .fadeIn(duration: 80.ms)
                          .fadeOut(duration: 200.ms),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildTargetBanner(BuildContext context, GameState state) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isNumber = state.config.tableType == TableType.number;
    final label = isNumber ? 'FIND NUMBER' : 'FIND LETTER';

    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: AppColors.primary.withValues(alpha: 0.35),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.1),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isNumber ? Icons.tag_rounded : Icons.sort_by_alpha_rounded,
              size: 20,
              color: AppColors.primary,
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2,
                    color: isDark ? Colors.grey[300] : Colors.grey[700],
                  ),
                ),
                Text(
                  state.config.level > 0
                      ? 'Lvl ${state.config.level} • ${state.config.mode.shortLabel}'
                      : state.config.mode.displayName,
                  style: TextStyle(
                    fontSize: 10,
                    color: Colors.grey[500],
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(width: 14),
            Container(
              key: ValueKey(state.nextTargetText),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.primary, AppColors.secondary],
                ),
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.35),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Text(
                state.nextTargetText,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            )
                .animate(key: ValueKey(state.nextTargetText))
                .scale(duration: 200.ms, curve: Curves.easeOutBack),
          ],
        ),
      ),
    );
  }
}
