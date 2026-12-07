import 'dart:math';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../game/domain/entities/game_config.dart';
import '../../../game/domain/entities/game_session.dart';
import '../bloc/report_bloc.dart';
import '../bloc/report_event.dart';
import '../bloc/report_state.dart';

class ReportsPage extends StatefulWidget {
  const ReportsPage({super.key});

  @override
  State<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends State<ReportsPage> {
  static const Color _bgDark = Color(0xFF0B1020);
  static const Color _cardSurface = Color(0xFF141B30);
  static const Color _mutedSlate = Color(0xFF94A3B8);

  @override
  void initState() {
    super.initState();
    final uid = context.read<AuthBloc>().state.user?.uid ?? '';
    context.read<ReportBloc>().add(LoadReportEvent(uid));
  }

  String _formatMs(int ms) {
    if (ms <= 0) return '0.0s';
    final totalSeconds = ms / 1000.0;
    if (totalSeconds < 60) {
      return '${totalSeconds.toStringAsFixed(1)}s';
    }
    final mins = ms ~/ 60000;
    final secs = (ms % 60000) ~/ 1000;
    return '${mins}m ${secs}s';
  }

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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgDark,
      body: SafeArea(
        bottom: false,
        child: BlocBuilder<ReportBloc, ReportState>(
          builder: (context, state) {
            if (state.status == ReportStatus.loading &&
                state.allSessions.isEmpty) {
              return const Center(
                child: CircularProgressIndicator(color: Color(0xFF22D3EE)),
              );
            }

            final m = state.metrics;

            return RefreshIndicator(
              color: const Color(0xFF22D3EE),
              backgroundColor: _cardSurface,
              onRefresh: () async {
                final uid = context.read<AuthBloc>().state.user?.uid ?? '';
                context.read<ReportBloc>().add(LoadReportEvent(uid));
              },
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(18, 14, 18, 110),
                children: [
                  // Top Header + Circular Sync Button
                  _buildHeader(context),
                  const SizedBox(height: 18),

                  // Hero Reaction Speed Card
                  _buildReactionHeroCard(m.averageReactionTimeMs),
                  const SizedBox(height: 14),

                  // 2x2 Radial-Glow KPI Grid
                  Row(
                    children: [
                      Expanded(
                        child: _MetricCard(
                          title: 'Best Time',
                          value: _formatMs(m.bestTimeMs),
                          icon: Icons.bolt_rounded,
                          accent: const Color(0xFF22C55E),
                          glow: const Color(0xFF15803D),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _MetricCard(
                          title: 'Avg Time',
                          value: _formatMs(m.averageTimeMs.round()),
                          icon: Icons.timer_rounded,
                          accent: const Color(0xFF22D3EE),
                          glow: const Color(0xFF0E7490),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _MetricCard(
                          title: 'Total Games',
                          value: m.totalSessions.toString(),
                          icon: Icons.sports_esports_rounded,
                          accent: const Color(0xFF818CF8),
                          glow: const Color(0xFF4338CA),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _MetricCard(
                          title: 'Play Time',
                          value: _formatMs(m.totalPlayTimeMs),
                          icon: Icons.schedule_rounded,
                          accent: const Color(0xFFFBBF24),
                          glow: const Color(0xFFB45309),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 26),

                  // Daily Play Time Bar Chart Header + 7D / 30D Pill Toggle
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Time Spent Per Day',
                        style: TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                          letterSpacing: -0.2,
                        ),
                      ),
                      _buildCompactPillToggle<int>(
                        options: const [(7, '7D'), (30, '30D')],
                        selected: state.daysRange,
                        onSelected: (days) => context
                            .read<ReportBloc>()
                            .add(DaysFilterChangedEvent(days)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _buildDailyBarChart(state),
                  const SizedBox(height: 26),

                  // Completion Time Progress Header + 123 / ABC Pill Toggle
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Expanded(
                        child: Text(
                          'Completion Progress',
                          style: TextStyle(
                            fontSize: 16.5,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                            letterSpacing: -0.2,
                          ),
                        ),
                      ),
                      _buildCompactPillToggle<TableType>(
                        options: const [
                          (TableType.number, '123'),
                          (TableType.letter, 'ABC'),
                        ],
                        selected: state.selectedChartTableType,
                        onSelected: (type) => context
                            .read<ReportBloc>()
                            .add(ChartTableTypeFilterChangedEvent(type)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Mode Filter Pills
                  SizedBox(
                    height: 36,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: GameMode.values.map((mode) {
                        final isSelected = state.selectedChartMode == mode;
                        final accent = _modeAccent(mode);
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: GestureDetector(
                            onTap: () => context
                                .read<ReportBloc>()
                                .add(ChartModeFilterChangedEvent(mode)),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? accent.withValues(alpha: 0.16)
                                    : _cardSurface,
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
                                    _modeIcon(mode),
                                    size: 13,
                                    color: isSelected ? accent : _mutedSlate,
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    mode.shortLabel,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: isSelected
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                      color: isSelected
                                          ? Colors.white
                                          : _mutedSlate,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _buildProgressLineChart(state),
                  const SizedBox(height: 26),

                  // Recent Sessions
                  const Text(
                    'Recent Sessions',
                    style: TextStyle(
                      fontSize: 16.5,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                      letterSpacing: -0.2,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (m.recentSessions.isEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        vertical: 28,
                        horizontal: 16,
                      ),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: _cardSurface,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.08),
                          width: 1,
                        ),
                      ),
                      child: const Text(
                        'No games played yet. Play a session to see stats!',
                        style: TextStyle(color: _mutedSlate, fontSize: 13),
                      ),
                    )
                  else
                    ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: min(m.recentSessions.length, 10),
                      separatorBuilder: (_, __) => const SizedBox(height: 9),
                      itemBuilder: (context, index) {
                        final session = m.recentSessions[index];
                        return _SessionListItem(
                          session: session,
                          accent: _modeAccent(session.mode),
                          icon: _modeIcon(session.mode),
                        );
                      },
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Performance',
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w800,
                color: Colors.white,
                letterSpacing: -0.5,
              ),
            ),
            SizedBox(height: 2),
            Text(
              'Track focus speed & visual agility',
              style: TextStyle(
                fontSize: 12.5,
                color: _mutedSlate,
              ),
            ),
          ],
        ),
        Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () {
              final uid = context.read<AuthBloc>().state.user?.uid ?? '';
              context.read<ReportBloc>().add(SyncPendingSessionsEvent(uid));
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Syncing sessions with Cloud Firestore...'),
                  duration: Duration(seconds: 2),
                ),
              );
            },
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
                Icons.sync_rounded,
                color: Colors.white,
                size: 20,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildReactionHeroCard(double averageReactionTimeMs) {
    final reactionStr =
        '${(averageReactionTimeMs / 1000).toStringAsFixed(2)}s';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF26306B),
            Color(0xFF18345B),
            Color(0xFF0E485E),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: const Color(0xFF38BDF8).withValues(alpha: 0.32),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0EA5E9).withValues(alpha: 0.14),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF6366F1), Color(0xFF22D3EE)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.touch_app_rounded,
              color: _bgDark,
              size: 24,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'AVG REACTION SPEED',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF67E8F9),
                    letterSpacing: 1.1,
                  ),
                ),
                const SizedBox(height: 3),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      reactionStr,
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'per tap',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: Colors.white.withValues(alpha: 0.72),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCompactPillToggle<T>({
    required List<(T, String)> options,
    required T selected,
    required ValueChanged<T> onSelected,
  }) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: _cardSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.08),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: options.map((opt) {
          final isSelected = opt.$1 == selected;
          return GestureDetector(
            onTap: () => onSelected(opt.$1),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(11),
                gradient: isSelected
                    ? const LinearGradient(
                        colors: [Color(0xFF6366F1), Color(0xFF22D3EE)],
                      )
                    : null,
              ),
              child: Text(
                opt.$2,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: isSelected ? _bgDark : _mutedSlate,
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildDailyBarChart(ReportState state) {
    final days = state.daysRange;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final List<BarChartGroupData> barGroups = [];
    double maxY = 1.0;

    for (int i = days - 1; i >= 0; i--) {
      final date = today.subtract(Duration(days: i));
      final ms = state.metrics.dailyPlayTimeMs[date] ?? 0;
      final minutes = ms / 60000.0;
      if (minutes > maxY) maxY = minutes;

      barGroups.add(
        BarChartGroupData(
          x: days - 1 - i,
          barRods: [
            BarChartRodData(
              toY: minutes,
              gradient: const LinearGradient(
                colors: [Color(0xFF6366F1), Color(0xFF22D3EE)],
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
              ),
              width: days == 7 ? 16 : 6,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(6)),
            ),
          ],
        ),
      );
    }

    return Container(
      height: 195,
      padding: const EdgeInsets.fromLTRB(14, 18, 14, 12),
      decoration: BoxDecoration(
        color: _cardSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.08),
          width: 1,
        ),
      ),
      child: BarChart(
        BarChartData(
          alignment: BarChartAlignment.spaceAround,
          maxY: maxY * 1.25,
          barTouchData: BarTouchData(
            touchTooltipData: BarTouchTooltipData(
              getTooltipColor: (_) => const Color(0xFF1E293B),
              getTooltipItem: (group, groupIndex, rod, rodIndex) {
                return BarTooltipItem(
                  '${rod.toY.toStringAsFixed(1)} min',
                  const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                );
              },
            ),
          ),
          titlesData: const FlTitlesData(
            leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
            topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
            bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          ),
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            getDrawingHorizontalLine: (_) => FlLine(
              color: Colors.white.withValues(alpha: 0.05),
              strokeWidth: 1,
            ),
          ),
          borderData: FlBorderData(show: false),
          barGroups: barGroups,
        ),
      ),
    );
  }

  Widget _buildProgressLineChart(ReportState state) {
    final filtered = state.filteredProgressSessions;
    final accent = _modeAccent(state.selectedChartMode);

    if (filtered.isEmpty) {
      return Container(
        height: 195,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: _cardSurface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.08),
            width: 1,
          ),
        ),
        child: const Text(
          'No sessions found for this mode & type.',
          style: TextStyle(color: _mutedSlate, fontSize: 13),
        ),
      );
    }

    final chronological = List<GameSession>.from(filtered)
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));

    final spots = <FlSpot>[];
    for (int i = 0; i < chronological.length; i++) {
      final seconds = chronological[i].completionTimeMs / 1000.0;
      spots.add(FlSpot(i.toDouble(), seconds));
    }

    return Container(
      height: 195,
      padding: const EdgeInsets.fromLTRB(14, 18, 14, 12),
      decoration: BoxDecoration(
        color: _cardSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.08),
          width: 1,
        ),
      ),
      child: LineChart(
        LineChartData(
          lineTouchData: LineTouchData(
            touchTooltipData: LineTouchTooltipData(
              getTooltipColor: (_) => const Color(0xFF1E293B),
              getTooltipItems: (touchedSpots) {
                return touchedSpots.map((spot) {
                  return LineTooltipItem(
                    '${spot.y.toStringAsFixed(1)}s',
                    const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  );
                }).toList();
              },
            ),
          ),
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            getDrawingHorizontalLine: (_) => FlLine(
              color: Colors.white.withValues(alpha: 0.06),
              strokeWidth: 1,
            ),
          ),
          titlesData: const FlTitlesData(
            leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
            topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
            bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          ),
          borderData: FlBorderData(show: false),
          lineBarsData: [
            LineChartBarData(
              spots: spots,
              isCurved: true,
              color: accent,
              barWidth: 3,
              isStrokeCapRound: true,
              dotData: FlDotData(
                show: true,
                getDotPainter: (_, __, ___, ____) => FlDotCirclePainter(
                  radius: 3.5,
                  color: Colors.white,
                  strokeWidth: 2,
                  strokeColor: accent,
                ),
              ),
              belowBarData: BarAreaData(
                show: true,
                gradient: LinearGradient(
                  colors: [
                    accent.withValues(alpha: 0.28),
                    accent.withValues(alpha: 0.0),
                  ],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color accent;
  final Color glow;

  const _MetricCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.accent,
    required this.glow,
  });

  static const Color _cardSurface = Color(0xFF141B30);
  static const Color _mutedSlate = Color(0xFF94A3B8);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: RadialGradient(
          center: const Alignment(0.85, -0.85),
          radius: 1.4,
          colors: [
            glow.withValues(alpha: 0.25),
            _cardSurface,
          ],
        ),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.08),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.14),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: accent, size: 19),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: _mutedSlate,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SessionListItem extends StatelessWidget {
  final GameSession session;
  final Color accent;
  final IconData icon;

  const _SessionListItem({
    required this.session,
    required this.accent,
    required this.icon,
  });

  static const Color _cardSurface = Color(0xFF141B30);
  static const Color _mutedSlate = Color(0xFF94A3B8);

  @override
  Widget build(BuildContext context) {
    final dateFormatted = DateFormat('MMM d, h:mm a').format(session.createdAt);
    final seconds = (session.completionTimeMs / 1000.0).toStringAsFixed(1);
    final typeTag = session.tableType == TableType.number ? '123' : 'ABC';
    final levelPrefix =
        session.level > 0 ? 'Lvl ${session.level}' : 'Quick Play';
    final modeLabel = session.mode == GameMode.classic
        ? '${session.gridSize}×${session.gridSize} Grid ($typeTag)'
        : '${session.mode.shortLabel} • ${session.totalCells} ($typeTag)';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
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
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.14),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: accent, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$levelPrefix • $modeLabel',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13.5,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  dateFormatted,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _mutedSlate,
                    fontSize: 11.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${seconds}s',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                  color: accent,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${session.errors} err',
                style: TextStyle(
                  color: session.errors > 0
                      ? const Color(0xFFF87171)
                      : _mutedSlate,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
