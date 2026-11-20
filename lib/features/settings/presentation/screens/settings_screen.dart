import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/platform_adaptive.dart';
import '../bloc/settings_cubit.dart';
import '../bloc/settings_state.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isApple = PlatformAdaptive.isIOS(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final borderColor = isDark ? AppColors.borderDark : AppColors.borderLight;
    final surfaceColor =
        isDark ? AppColors.surfaceDark : AppColors.surfaceLight;
    final subtleColor = isDark ? AppColors.subtleDark : AppColors.subtleLight;
    final primaryText = isDark ? AppColors.offWhite : AppColors.darkCharcoal;
    final mutedText =
        isDark ? AppColors.mutedTextDark : AppColors.mutedTextLight;

    return BlocProvider(
      create: (_) => sl<SettingsCubit>()..loadSettings(),
      child: Scaffold(
        appBar: AppBar(
          centerTitle: isApple,
          title: const Text('Settings'),
        ),
        body: BlocConsumer<SettingsCubit, SettingsState>(
          listener: (context, state) {
            if (state is SettingsLoaded && state.feedbackMessage != null) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(state.feedbackMessage!),
                  backgroundColor: state.permissionDenied
                      ? (isDark
                          ? const Color(0xFF991B1B)
                          : const Color(0xFFB91C1C))
                      : (isDark
                          ? AppColors.surfaceDark
                          : AppColors.darkCharcoal),
                ),
              );
            }
          },
          builder: (context, state) {
            if (state is SettingsLoading) {
              return const Center(
                child: CircularProgressIndicator.adaptive(),
              );
            }

            if (state is SettingsError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(state.message, textAlign: TextAlign.center),
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: () =>
                            context.read<SettingsCubit>().loadSettings(),
                        child: const Text('Muat Ulang'),
                      ),
                    ],
                  ),
                ),
              );
            }

            if (state is SettingsLoaded) {
              final settings = state.settings;
              final offsetsLabel = settings.reminderOffsets
                  .map((d) => 'H-$d')
                  .join(', ');

              return ListView(
                padding: EdgeInsets.fromLTRB(
                  16,
                  12,
                  16,
                  isApple ? 96 : 88,
                ),
                children: [
                  Text(
                    'Notifikasi & Pengingat',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: mutedText,
                      letterSpacing: 0.3,
                    ),
                  ),
                  const SizedBox(height: 8),

                  // Permission Denied Callout (Task 7.9)
                  if (state.permissionDenied) ...[
                    Container(
                      key: const Key('permission_denied_banner'),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: isDark
                            ? const Color(0xFF2D1A1E)
                            : const Color(0xFFFEF2F2),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isDark
                              ? const Color(0xFF991B1B)
                              : const Color(0xFFFCA5A5),
                          width: 1,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                isApple
                                    ? CupertinoIcons.bell_slash
                                    : Icons.notifications_off_outlined,
                                size: 20,
                                color: AppColors.expired,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Izin Notifikasi Tidak Aktif',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: isDark
                                        ? const Color(0xFFFCA5A5)
                                        : const Color(0xFFB91C1C),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Reminder tidak dapat aktif tanpa izin notifikasi. Aktifkan izin notifikasi pada pengaturan perangkat Anda, lalu coba kembali.',
                            style: TextStyle(
                              fontSize: 12,
                              color: primaryText,
                            ),
                          ),
                          const SizedBox(height: 10),
                          OutlinedButton(
                            key: const Key('retry_permission_button'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: isDark
                                  ? const Color(0xFFFCA5A5)
                                  : const Color(0xFFB91C1C),
                              side: BorderSide(
                                color: isDark
                                    ? const Color(0xFF991B1B)
                                    : const Color(0xFFFCA5A5),
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            onPressed: state.isUpdating
                                ? null
                                : () => context
                                    .read<SettingsCubit>()
                                    .toggleNotifications(true),
                            child: const Text('Coba Minta Izin Lagi'),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],

                  // Main Notification Settings Surface (Task 7.12)
                  Material(
                    color: surfaceColor,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(color: borderColor, width: 1),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: subtleColor,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: borderColor,
                                    width: 1,
                                  ),
                                ),
                                child: Icon(
                                  isApple
                                      ? CupertinoIcons.bell
                                      : Icons.notifications_outlined,
                                  size: 20,
                                  color: AppColors.primaryBlue,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Aktifkan Pengingat Lokal',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        color: primaryText,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Terima notifikasi sebelum tanggal EXP dan PAO berakhir.',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: mutedText,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Switch.adaptive(
                                key: const Key('notifications_toggle_switch'),
                                value: settings.notificationsEnabled,
                                onChanged: state.isUpdating
                                    ? null
                                    : (val) => context
                                        .read<SettingsCubit>()
                                        .toggleNotifications(val),
                              ),
                            ],
                          ),
                        ),
                        Divider(
                          height: 1,
                          thickness: 1,
                          indent: 56,
                          color: borderColor,
                        ),
                        ListTile(
                          dense: true,
                          leading: Icon(
                            isApple
                                ? CupertinoIcons.calendar
                                : Icons.event_repeat_outlined,
                            size: 20,
                            color: mutedText,
                          ),
                          title: const Text('Jadwal Pengingat Default'),
                          trailing: Text(
                            offsetsLabel,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: primaryText,
                            ),
                          ),
                        ),
                        Divider(
                          height: 1,
                          thickness: 1,
                          indent: 56,
                          color: borderColor,
                        ),
                        ListTile(
                          dense: true,
                          leading: Icon(
                            isApple
                                ? CupertinoIcons.clock
                                : Icons.access_time_outlined,
                            size: 20,
                            color: mutedText,
                          ),
                          title: const Text('Waktu Pengingat'),
                          trailing: Text(
                            settings.preferredTime,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: primaryText,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  Text(
                    'Tentang Useva',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: mutedText,
                      letterSpacing: 0.3,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Material(
                    color: surfaceColor,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(color: borderColor, width: 1),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      children: [
                        ListTile(
                          dense: true,
                          leading: Icon(
                            isApple
                                ? CupertinoIcons.lock_shield
                                : Icons.shield_outlined,
                            size: 20,
                            color: mutedText,
                          ),
                          title: const Text('Penyimpanan Local-First'),
                          subtitle: Text(
                            'Seluruh data produk dan jadwal pengingat tersimpan aman di perangkat Anda.',
                            style: TextStyle(fontSize: 12, color: mutedText),
                          ),
                        ),
                        Divider(
                          height: 1,
                          thickness: 1,
                          indent: 56,
                          color: borderColor,
                        ),
                        ListTile(
                          dense: true,
                          leading: Icon(
                            isApple
                                ? CupertinoIcons.book
                                : Icons.menu_book_outlined,
                            size: 20,
                            color: mutedText,
                          ),
                          title: const Text('Lihat Panduan Awal'),
                          trailing: Icon(
                            isApple
                                ? CupertinoIcons.chevron_right
                                : Icons.chevron_right,
                            size: 18,
                            color: mutedText,
                          ),
                          onTap: () => context.push(AppRouter.onboarding),
                        ),
                        Divider(
                          height: 1,
                          thickness: 1,
                          indent: 56,
                          color: borderColor,
                        ),
                        ListTile(
                          dense: true,
                          leading: Icon(
                            isApple
                                ? CupertinoIcons.info_circle
                                : Icons.info_outline,
                            size: 20,
                            color: mutedText,
                          ),
                          title: const Text('Versi Aplikasi'),
                          trailing: Text(
                            '1.0.0',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: primaryText,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            }

            return const SizedBox.shrink();
          },
        ),
      ),
    );
  }
}
