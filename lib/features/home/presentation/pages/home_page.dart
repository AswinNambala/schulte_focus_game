import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/router/app_router.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../../../game/domain/entities/game_config.dart';
import '../../../levels/presentation/bloc/level_bloc.dart';
import '../../../levels/presentation/bloc/level_state.dart';
import '../../../reports/presentation/bloc/report_bloc.dart';
import '../../../reports/presentation/bloc/report_state.dart';
import '../../../settings/domain/entities/app_settings.dart';
import '../../../settings/presentation/bloc/settings_cubit.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  static const Color _bgDark = Color(0xFF0B1020);
  static const Color _cardSurface = Color(0xFF141B30);
  static const Color _mutedSlate = Color(0xFF94A3B8);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgDark,
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          color: const Color(0xFF22D3EE),
          backgroundColor: _cardSurface,
          onRefresh: () async {},
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 108),
            children: [
              // Top Brand Header + Circular Settings Button
              _buildTopHeader(context),
              const SizedBox(height: 22),

              // Greeting & Subtitle
              _buildWelcomeHeader(context),
              const SizedBox(height: 14),

              // Inline Streak Pill Row
              _buildStreakRow(context),
              const SizedBox(height: 20),

              // Current Progress Hero Card
              _buildContinueLevelCard(context),
              const SizedBox(height: 26),

              // Quick Play Modes
              const Text(
                'Quick Play Modes',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                  letterSpacing: -0.2,
                ),
              ),
              const SizedBox(height: 12),
              _buildQuickPlayGrid(context),
              const SizedBox(height: 26),

              // Training Snapshot
              const Text(
                'Training Snapshot',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                  letterSpacing: -0.2,
                ),
              ),
              const SizedBox(height: 12),
              _buildStatsSnapshot(context),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopHeader(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF5B6CFF), Color(0xFF06B6D4)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(10),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF06B6D4).withValues(alpha: 0.25),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: const Icon(
                Icons.grid_view_rounded,
                color: _bgDark,
                size: 20,
              ),
            ),
            const SizedBox(width: 11),
            const Text(
              'Schulte Focus',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: Colors.white,
                letterSpacing: -0.2,
              ),
            ),
          ],
        ),
        Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () => context.go(AppRoutes.profile),
            customBorder: const CircleBorder(),
            child: Ink(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: const Color(0xFF171F36),
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.09),
                  width: 1,
                ),
              ),
              child: const Icon(
                Icons.settings_outlined,
                color: Colors.white,
                size: 20,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildWelcomeHeader(BuildContext context) {
    return BlocBuilder<AuthBloc, AuthState>(
      builder: (context, authState) {
        String name = 'Trainer';
        if (authState.status == AuthStatus.authenticated &&
            authState.user != null) {
          final displayName = authState.user!.displayName;
          if (displayName.isNotEmpty) {
            name = displayName.split(' ').first;
          }
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Hello, $name 👋',
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w800,
                color: Colors.white,
                letterSpacing: -0.5,
                height: 1.15,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Expand your field of view and sharpen your mental agility.',
              style: TextStyle(
                fontSize: 13.5,
                color: _mutedSlate,
                height: 1.4,
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildStreakRow(BuildContext context) {
    return BlocBuilder<SettingsCubit, AppSettings>(
      builder: (context, settings) {
        final streak = settings.currentStreak;
        final streakLabel = '$streak day streak';
        final promptText = streak > 0
            ? 'Keep your daily focus alive!'
            : 'Play one game to start your streak';

        return Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
              decoration: BoxDecoration(
                color: const Color(0xFF281D12),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: const Color(0xFFF59E0B).withValues(alpha: 0.35),
                  width: 1,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('🔥', style: TextStyle(fontSize: 13)),
                  const SizedBox(width: 5),
                  Text(
                    streakLabel,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFFFBBF24),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                promptText,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  color: _mutedSlate,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildContinueLevelCard(BuildContext context) {
    return BlocBuilder<LevelBloc, LevelState>(
      builder: (context, levelState) {
        int currentLevelNum = 1;
        int targetSeconds = 18;
        int stars = 0;
        String modeLabel = GameMode.classic.displayName;
        int? bestTimeMs;

        if (levelState.status == LevelStatus.loaded &&
            levelState.levels.isNotEmpty) {
          currentLevelNum = levelState.highestUnlocked;
          final lvl = levelState.levels.firstWhere(
            (l) => l.levelNumber == currentLevelNum,
            orElse: () => levelState.levels.first,
          );
          targetSeconds = lvl.targetTimeSeconds;
          stars = lvl.stars;
          modeLabel = lvl.mode.displayName;
          bestTimeMs = lvl.bestTimeMs;
        }

        final bestStr = bestTimeMs != null
            ? ' • Best: ${(bestTimeMs / 1000.0).toStringAsFixed(1)}s'
            : '';

        return Container(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [
                Color(0xFF293572),
                Color(0xFF1A3A63),
                Color(0xFF0E4B63),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: const Color(0xFF38BDF8).withValues(alpha: 0.35),
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF0EA5E9).withValues(alpha: 0.16),
                blurRadius: 22,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'CURRENT PROGRESS',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF67E8F9),
                      letterSpacing: 1.2,
                    ),
                  ),
                  Row(
                    children: List.generate(3, (index) {
                      final earned = index < stars;
                      return Padding(
                        padding: const EdgeInsets.only(left: 3),
                        child: Icon(
                          earned
                              ? Icons.star_rounded
                              : Icons.star_outline_rounded,
                          color: earned
                              ? const Color(0xFFFBBF24)
                              : Colors.white.withValues(alpha: 0.45),
                          size: 18,
                        ),
                      );
                    }),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                'Level $currentLevelNum • $modeLabel',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(
                    Icons.timer_outlined,
                    size: 15,
                    color: Color(0xFF38BDF8),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Time limit: ${targetSeconds}s$bestStr',
                      style: TextStyle(
                        fontSize: 13.5,
                        color: Colors.white.withValues(alpha: 0.85),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  icon: const Icon(
                    Icons.play_arrow_rounded,
                    size: 22,
                    color: Color(0xFF0F172A),
                  ),
                  label: const Text(
                    'Continue Training',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: const Color(0xFF0F172A),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                  ),
                  onPressed: () {
                    if (levelState.status == LevelStatus.loaded &&
                        levelState.levels.isNotEmpty) {
                      final lvl = levelState.levels.firstWhere(
                        (l) => l.levelNumber == currentLevelNum,
                        orElse: () => levelState.levels.first,
                      );
                      context.push(
                        AppRoutes.game,
                        extra: lvl.toGameConfig(),
                      );
                    } else {
                      context.push(
                        AppRoutes.game,
                        extra: const GameConfig(
                          level: 1,
                          gridSize: 3,
                          targetTimeSeconds: 18,
                        ),
                      );
                    }
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildQuickPlayGrid(BuildContext context) {
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      childAspectRatio: 1.24,
      children: [
        _buildModeCard(
          context,
          title: 'Classic 123',
          subtitle: '5×5 number grid',
          icon: Icons.dialpad_rounded,
          accentColor: const Color(0xFF60A5FA),
          glowColor: const Color(0xFF1D4ED8),
          onTap: () {
            context.push(
              AppRoutes.game,
              extra: const GameConfig(
                level: 0,
                tableType: TableType.number,
                mode: GameMode.classic,
                gridSize: 5,
                targetTimeSeconds: 60,
              ),
            );
          },
        ),
        _buildModeCard(
          context,
          title: 'Rotating Circles',
          subtitle: 'Concentric 3-ring',
          icon: Icons.donut_large_rounded,
          accentColor: const Color(0xFF22D3EE),
          glowColor: const Color(0xFF0E7490),
          onTap: () {
            context.push(
              AppRoutes.game,
              extra: const GameConfig(
                level: 0,
                tableType: TableType.number,
                mode: GameMode.concentricCircle,
                totalCells: 18,
                ringCount: 3,
                ringCapacities: [4, 6, 8],
                targetTimeSeconds: 45,
                rotationSpeed: 0.42,
                alternateRingDirections: true,
              ),
            );
          },
        ),
        _buildModeCard(
          context,
          title: 'Moving Train',
          subtitle: '14-car loop sprint',
          icon: Icons.train_rounded,
          accentColor: const Color(0xFFFB923C),
          glowColor: const Color(0xFFC2410C),
          onTap: () {
            context.push(
              AppRoutes.game,
              extra: const GameConfig(
                level: 0,
                tableType: TableType.number,
                mode: GameMode.movingTrain,
                totalCells: 14,
                targetTimeSeconds: 38,
                motionSpeed: 72.0,
              ),
            );
          },
        ),
        _buildModeCard(
          context,
          title: 'Floating Digits',
          subtitle: '16 fixed-speed drift',
          icon: Icons.bubble_chart_rounded,
          accentColor: const Color(0xFFE879F9),
          glowColor: const Color(0xFF9333EA),
          onTap: () {
            context.push(
              AppRoutes.game,
              extra: const GameConfig(
                level: 0,
                tableType: TableType.number,
                mode: GameMode.floatingDigits,
                totalCells: 16,
                targetTimeSeconds: 45,
                motionSpeed: 75.0,
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildModeCard(
    BuildContext context, {
    required String title,
    required String subtitle,
    required IconData icon,
    required Color accentColor,
    required Color glowColor,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: RadialGradient(
              center: const Alignment(0.85, -0.85),
              radius: 1.35,
              colors: [
                glowColor.withValues(alpha: 0.28),
                _cardSurface,
              ],
            ),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.08),
              width: 1,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: accentColor.withValues(alpha: 0.14),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: accentColor, size: 19),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: _mutedSlate,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatsSnapshot(BuildContext context) {
    return BlocBuilder<ReportBloc, ReportState>(
      builder: (context, reportState) {
        int totalSessions = 0;
        String bestTimeStr = '--';

        if (reportState.status == ReportStatus.loaded) {
          totalSessions = reportState.metrics.totalSessions;
          final bestMs = reportState.metrics.bestTimeMs;
          if (bestMs > 0) {
            final secs = (bestMs / 1000).toStringAsFixed(1);
            bestTimeStr = '${secs}s';
          }
        }

        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
          decoration: BoxDecoration(
            color: _cardSurface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.08),
              width: 1,
            ),
          ),
          child: Row(
            children: [
              // Total Games
              Expanded(
                child: _buildSnapshotStat(
                  icon: Icons.sports_esports_rounded,
                  iconColor: const Color(0xFF818CF8),
                  iconBg: const Color(0xFF1E2646),
                  value: '$totalSessions',
                  label: 'Total Games',
                ),
              ),
              const SizedBox(width: 8),
              // Best Record
              Expanded(
                child: _buildSnapshotStat(
                  icon: Icons.bolt_rounded,
                  iconColor: const Color(0xFF22C55E),
                  iconBg: const Color(0xFF0F2E2A),
                  value: bestTimeStr,
                  label: 'Best Record',
                ),
              ),
              // View all >
              InkWell(
                onTap: () => context.go(AppRoutes.reports),
                borderRadius: BorderRadius.circular(10),
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'View all',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF38BDF8),
                        ),
                      ),
                      SizedBox(width: 2),
                      Icon(
                        Icons.chevron_right_rounded,
                        size: 16,
                        color: Color(0xFF38BDF8),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSnapshotStat({
    required IconData icon,
    required Color iconColor,
    required Color iconBg,
    required String value,
    required String label,
  }) {
    return Row(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: iconBg,
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: iconColor, size: 17),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11,
                  color: _mutedSlate,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
