import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/router/app_router.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_event.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../../../reports/presentation/bloc/report_bloc.dart';
import '../../../reports/presentation/bloc/report_state.dart';
import '../../domain/entities/app_settings.dart';
import '../bloc/settings_cubit.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  static const Color _bgDark = Color(0xFF0B1020);
  static const Color _cardSurface = Color(0xFF141B30);
  static const Color _mutedSlate = Color(0xFF94A3B8);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgDark,
      body: SafeArea(
        bottom: false,
        child: BlocBuilder<SettingsCubit, AppSettings>(
          builder: (context, settings) {
            return ListView(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 110),
              children: [
                // Page Title
                const Text(
                  'Profile & Settings',
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 18),

                // Hero User Profile + Live Stats Card
                _buildUserProfileCard(context, settings),
                const SizedBox(height: 24),

                // Gameplay Preferences
                const Text(
                  'Gameplay Preferences',
                  style: TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    letterSpacing: -0.2,
                  ),
                ),
                const SizedBox(height: 12),
                _buildPreferencesCard(context, settings),
                const SizedBox(height: 24),

                // About & Legal
                const Text(
                  'About & Legal',
                  style: TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    letterSpacing: -0.2,
                  ),
                ),
                const SizedBox(height: 12),
                _buildAboutCard(context),
                const SizedBox(height: 20),

                // Log Out Button
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: OutlinedButton.icon(
                    icon: const Icon(
                      Icons.logout_rounded,
                      color: Colors.white,
                      size: 19,
                    ),
                    label: const Text(
                      'Log Out',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      backgroundColor: const Color(0xFF0E1426),
                      side: BorderSide(
                        color: Colors.white.withValues(alpha: 0.14),
                        width: 1.2,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    onPressed: () => _confirmSignOut(context),
                  ),
                ),
                const SizedBox(height: 22),

                // Danger Zone
                const Center(
                  child: Text(
                    'DANGER ZONE',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF64748B),
                      letterSpacing: 1.4,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Center(
                  child: TextButton.icon(
                    icon: const Icon(
                      Icons.delete_outline_rounded,
                      color: Color(0xFFF87171),
                      size: 18,
                    ),
                    label: const Text(
                      'Delete Account',
                      style: TextStyle(
                        color: Color(0xFFF87171),
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    onPressed: () => _confirmDeleteAccount(context),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildUserProfileCard(BuildContext context, AppSettings settings) {
    return BlocBuilder<AuthBloc, AuthState>(
      builder: (context, authState) {
        String displayName = 'Focus Master';
        String email = 'user@schultefocus.app';
        String? photoUrl;

        if (authState.status == AuthStatus.authenticated &&
            authState.user != null) {
          displayName = authState.user!.displayName;
          email = authState.user!.email;
          photoUrl = authState.user!.photoUrl;
        }

        final initial =
            displayName.isNotEmpty ? displayName[0].toUpperCase() : 'U';

        return BlocBuilder<ReportBloc, ReportState>(
          builder: (context, reportState) {
            int totalGames = 0;
            String bestRecord = '--';

            if (reportState.status == ReportStatus.loaded) {
              totalGames = reportState.metrics.totalSessions;
              final bestMs = reportState.metrics.bestTimeMs;
              if (bestMs > 0) {
                bestRecord = '${(bestMs / 1000.0).toStringAsFixed(1)}s';
              }
            }

            return Container(
              padding: const EdgeInsets.all(18),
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
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: const Color(0xFF38BDF8).withValues(alpha: 0.30),
                  width: 1.2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF0EA5E9).withValues(alpha: 0.14),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      // Profile Avatar (Google photoUrl with gradient-initial fallback)
                      _buildProfileAvatar(
                        photoUrl: photoUrl,
                        initial: initial,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              displayName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              email,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12.5,
                                color: Colors.white.withValues(alpha: 0.72),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      // Edit Pill Button
                      Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: () => _showEditProfileInfo(context, displayName, email),
                          borderRadius: BorderRadius.circular(18),
                          child: Ink(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.24),
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.14),
                                width: 1,
                              ),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.edit_rounded,
                                  size: 13,
                                  color: Colors.white,
                                ),
                                SizedBox(width: 5),
                                Text(
                                  'Edit',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  // 3-Column Inline Stats
                  Row(
                    children: [
                      Expanded(
                        child: _buildHeroStat(
                          value: '$totalGames',
                          label: 'Total Games',
                          valueColor: Colors.white,
                        ),
                      ),
                      Expanded(
                        child: _buildHeroStat(
                          value: bestRecord,
                          label: 'Best Record',
                          valueColor: const Color(0xFF22C55E),
                        ),
                      ),
                      Expanded(
                        child: _buildHeroStat(
                          value: '${settings.currentStreak}',
                          label: 'Day Streak',
                          valueColor: const Color(0xFFFBBF24),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildProfileAvatar({
    required String? photoUrl,
    required String initial,
  }) {
    final fallback = Center(
      child: Text(
        initial,
        style: const TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w800,
          color: _bgDark,
        ),
      ),
    );

    final hasPhoto = photoUrl != null && photoUrl.trim().isNotEmpty;

    return Container(
      width: 52,
      height: 52,
      padding: const EdgeInsets.all(2),
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: [Color(0xFF6366F1), Color(0xFF22D3EE)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: hasPhoto
          ? ClipOval(
              child: Image.network(
                photoUrl,
                width: 48,
                height: 48,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => fallback,
                loadingBuilder: (context, child, loadingProgress) {
                  if (loadingProgress == null) return child;
                  return fallback;
                },
              ),
            )
          : fallback,
    );
  }

  Widget _buildHeroStat({
    required String value,
    required String label,
    required Color valueColor,
  }) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: valueColor,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: Colors.white.withValues(alpha: 0.65),
          ),
        ),
      ],
    );
  }

  Widget _buildPreferencesCard(BuildContext context, AppSettings settings) {
    return Container(
      decoration: BoxDecoration(
        color: _cardSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.08),
          width: 1,
        ),
      ),
      child: Column(
        children: [
          _buildPreferenceRow(
            icon: Icons.volume_up_rounded,
            iconColor: const Color(0xFF60A5FA),
            iconBg: const Color(0xFF1B274C),
            title: 'Sound Effects',
            subtitle: 'Tap chimes and timer cues',
            value: settings.soundEnabled,
            onChanged: (val) => context.read<SettingsCubit>().toggleSound(val),
          ),
          _buildRowDivider(),
          _buildPreferenceRow(
            icon: Icons.vibration_rounded,
            iconColor: const Color(0xFF22D3EE),
            iconBg: const Color(0xFF102D3A),
            title: 'Haptic Feedback',
            subtitle: 'Subtle pulse on cell tap',
            value: settings.hapticsEnabled,
            onChanged: (val) => context.read<SettingsCubit>().toggleHaptics(val),
          ),
          _buildRowDivider(),
          _buildPreferenceRow(
            icon: Icons.palette_rounded,
            iconColor: const Color(0xFFFB923C),
            iconBg: const Color(0xFF2D2118),
            title: 'Color Cells',
            subtitle: 'Softly tinted grid numbers',
            value: settings.colorCells,
            onChanged: (val) =>
                context.read<SettingsCubit>().toggleColorCells(val),
          ),
          _buildRowDivider(),
          _buildPreferenceRow(
            icon: Icons.visibility_rounded,
            iconColor: const Color(0xFFE879F9),
            iconBg: const Color(0xFF2B1836),
            title: 'Colorblind Palette',
            subtitle: 'High-contrast accessible hues',
            showColorDots: true,
            value: settings.colorblindPalette,
            onChanged: (val) =>
                context.read<SettingsCubit>().toggleColorblind(val),
          ),
        ],
      ),
    );
  }

  Widget _buildPreferenceRow({
    required IconData icon,
    required Color iconColor,
    required Color iconBg,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
    bool showColorDots = false,
  }) {
    return InkWell(
      onTap: () => onChanged(!value),
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: iconBg,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: iconColor, size: 19),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      if (showColorDots) ...[
                        const SizedBox(width: 7),
                        _colorDot(const Color(0xFF3B82F6)),
                        const SizedBox(width: 3),
                        _colorDot(const Color(0xFFA855F7)),
                        const SizedBox(width: 3),
                        _colorDot(const Color(0xFF06B6D4)),
                        const SizedBox(width: 3),
                        _colorDot(const Color(0xFFF97316)),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: _mutedSlate,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            _GradientSwitch(value: value, onChanged: onChanged),
          ],
        ),
      ),
    );
  }

  Widget _colorDot(Color color) {
    return Container(
      width: 7,
      height: 7,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
      ),
    );
  }

  Widget _buildAboutCard(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: _cardSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.08),
          width: 1,
        ),
      ),
      child: Column(
        children: [
          InkWell(
            onTap: () => context.push(AppRoutes.privacyPolicy),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              child: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.06),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.verified_user_outlined,
                      color: _mutedSlate,
                      size: 17,
                    ),
                  ),
                  const SizedBox(width: 13),
                  const Expanded(
                    child: Text(
                      'Privacy Policy',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: _mutedSlate,
                    size: 20,
                  ),
                ],
              ),
            ),
          ),
          _buildRowDivider(),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.06),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.info_outline_rounded,
                    color: _mutedSlate,
                    size: 17,
                  ),
                ),
                const SizedBox(width: 13),
                const Expanded(
                  child: Text(
                    'App Version',
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ),
                const Text(
                  AppConstants.appVersion,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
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

  Widget _buildRowDivider() {
    return Divider(
      height: 1,
      indent: 65,
      endIndent: 14,
      color: Colors.white.withValues(alpha: 0.06),
    );
  }

  void _showEditProfileInfo(
    BuildContext context,
    String displayName,
    String email,
  ) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _cardSurface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Account Profile'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Name: $displayName',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            Text(
              'Email: $email',
              style: const TextStyle(color: _mutedSlate, fontSize: 13.5),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _confirmSignOut(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Log Out'),
        content:
            const Text('Are you sure you want to log out of Schulte Focus?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.orangeAccent),
            onPressed: () {
              Navigator.of(ctx).pop();
              context.read<AuthBloc>().add(AuthLogOutRequested());
              context.go(AppRoutes.login);
            },
            child: const Text('Log Out'),
          ),
        ],
      ),
    );
  }

  void _confirmDeleteAccount(BuildContext context) {
    final passwordController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Colors.redAccent),
            SizedBox(width: 8),
            Text('Delete Account'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'This will permanently delete your account, authentication credentials, levels progress, and all session analytics from our servers.\n\nThis action cannot be undone.',
              style: TextStyle(height: 1.4),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: passwordController,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Password (if signed up with email)',
                hintText: 'Enter current password',
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () {
              final password = passwordController.text.trim();
              Navigator.of(ctx).pop();
              context.read<AuthBloc>().add(
                    AuthDeleteAccountRequested(
                      password: password.isNotEmpty ? password : null,
                    ),
                  );
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Account and data deleted successfully.'),
                ),
              );
              context.go(AppRoutes.login);
            },
            child: const Text('Permanently Delete'),
          ),
        ],
      ),
    );
  }
}

class _GradientSwitch extends StatelessWidget {
  final bool value;
  final ValueChanged<bool> onChanged;

  const _GradientSwitch({
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => onChanged(!value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        width: 48,
        height: 26,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: value
              ? const LinearGradient(
                  colors: [Color(0xFF6366F1), Color(0xFF22D3EE)],
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                )
              : null,
          color: value ? null : const Color(0xFF232B42),
        ),
        child: AnimatedAlign(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          alignment: value ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            width: 20,
            height: 20,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: value ? Colors.white : const Color(0xFF94A3B8),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.25),
                  blurRadius: 4,
                  offset: const Offset(0, 1),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
