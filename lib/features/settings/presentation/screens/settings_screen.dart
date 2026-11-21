import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/enums.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/platform_adaptive.dart';
import '../../domain/entities/app_settings.dart';
import '../../domain/services/backup_service.dart';
import '../bloc/settings_cubit.dart';
import '../bloc/settings_state.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _showExportDialog(
    BuildContext context,
    BackupExportResult result,
  ) async {
    await showDialog<void>(
      context: context,
      builder: (dialogCtx) {
        return AlertDialog(
          title: const Text('Cadangan Data (JSON)'),
          content: SizedBox(
            width: double.maxFinite,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (result.filePath != null) ...[
                  Text(
                    'Tersimpan di: ${result.filePath}',
                    style: const TextStyle(fontSize: 12),
                  ),
                  const SizedBox(height: 10),
                ],
                const Text(
                  'Salin teks JSON berikut untuk menyimpan cadangan di tempat aman:',
                  style: TextStyle(fontSize: 12.5),
                ),
                const SizedBox(height: 8),
                Container(
                  constraints: const BoxConstraints(maxHeight: 200),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Theme.of(dialogCtx).brightness == Brightness.dark
                        ? AppColors.subtleDark
                        : AppColors.subtleLight,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: Theme.of(dialogCtx).brightness == Brightness.dark
                          ? AppColors.borderDark
                          : AppColors.borderLight,
                    ),
                  ),
                  child: SingleChildScrollView(
                    child: SelectableText(
                      result.jsonContent,
                      key: const Key('export_json_preview'),
                      style: const TextStyle(
                        fontSize: 11,
                        fontFamily: 'monospace',
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogCtx).pop(),
              child: const Text('Tutup'),
            ),
            FilledButton.icon(
              key: const Key('copy_backup_json_button'),
              onPressed: () async {
                await Clipboard.setData(
                  ClipboardData(text: result.jsonContent),
                );
                if (dialogCtx.mounted) {
                  Navigator.of(dialogCtx).pop();
                }
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('JSON cadangan disalin ke clipboard.'),
                    ),
                  );
                }
              },
              icon: const Icon(Icons.copy_outlined, size: 16),
              label: const Text('Salin JSON'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _showImportDialog(BuildContext context) async {
    final cubit = context.read<SettingsCubit>();
    final rawJson = await showDialog<String>(
      context: context,
      builder: (_) => const _ImportBackupDialog(),
    );
    if (rawJson != null && rawJson.trim().isNotEmpty && context.mounted) {
      await cubit.importBackup(rawJson);
    }
  }

  Future<void> _pickPreferredTime(
    BuildContext context,
    AppSettings settings,
  ) async {
    final cubit = context.read<SettingsCubit>();
    final (hour, minute) = settings.parsedPreferredTime;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: hour, minute: minute),
      helpText: 'Pilih Waktu Pengingat',
      cancelText: 'Batal',
      confirmText: 'Simpan',
    );
    if (picked != null && context.mounted) {
      await cubit.updatePreferredTime(picked.hour, picked.minute);
    }
  }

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
                      Icon(
                        isApple
                            ? CupertinoIcons.exclamationmark_triangle
                            : Icons.error_outline,
                        size: 44,
                        color: Theme.of(context).colorScheme.error,
                      ),
                      const SizedBox(height: 12),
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
              final subControlsEnabled =
                  settings.notificationsEnabled && !state.isUpdating;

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

                  // Main Notification Settings Surface (Tasks 7.12, 14.1, 14.2)
                  Material(
                    color: surfaceColor,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(color: borderColor, width: 1),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      children: [
                        // Master Toggle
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

                        // Task 14.2: Per-type EXP Reminder Toggle
                        ListTile(
                          dense: true,
                          leading: Icon(
                            isApple
                                ? CupertinoIcons.calendar_badge_minus
                                : Icons.event_busy_outlined,
                            size: 20,
                            color: AppColors.primaryBlue,
                          ),
                          title: const Text('Pengingat Tanggal EXP'),
                          subtitle: Text(
                            'Batas kedaluwarsa kemasan produk',
                            style: TextStyle(fontSize: 11.5, color: mutedText),
                          ),
                          trailing: Switch.adaptive(
                            key: const Key('exp_reminders_switch'),
                            value: settings.expRemindersEnabled,
                            onChanged: subControlsEnabled
                                ? (val) => context
                                    .read<SettingsCubit>()
                                    .toggleExpReminders(val)
                                : null,
                          ),
                        ),
                        Divider(
                          height: 1,
                          thickness: 1,
                          indent: 56,
                          color: borderColor,
                        ),

                        // Task 14.2: Per-type PAO Reminder Toggle
                        ListTile(
                          dense: true,
                          leading: Icon(
                            isApple
                                ? CupertinoIcons.timer
                                : Icons.timelapse_outlined,
                            size: 20,
                            color: AppColors.skincareAndBeauty,
                          ),
                          title: const Text('Pengingat Batas PAO'),
                          subtitle: Text(
                            'Masa pakai setelah kemasan dibuka',
                            style: TextStyle(fontSize: 11.5, color: mutedText),
                          ),
                          trailing: Switch.adaptive(
                            key: const Key('pao_reminders_switch'),
                            value: settings.paoRemindersEnabled,
                            onChanged: subControlsEnabled
                                ? (val) => context
                                    .read<SettingsCubit>()
                                    .togglePaoReminders(val)
                                : null,
                          ),
                        ),
                        Divider(
                          height: 1,
                          thickness: 1,
                          indent: 56,
                          color: borderColor,
                        ),

                        // Task 14.1: Custom Reminder Offsets
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    isApple
                                        ? CupertinoIcons.calendar
                                        : Icons.event_repeat_outlined,
                                    size: 20,
                                    color: mutedText,
                                  ),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    child: Text(
                                      'Jadwal Pengingat',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w500,
                                        color: primaryText,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    offsetsLabel,
                                    key: const Key('reminder_offsets_summary'),
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                      color: primaryText,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Padding(
                                padding: const EdgeInsets.only(left: 36),
                                child: Wrap(
                                  spacing: 8,
                                  runSpacing: 6,
                                  children: AppSettings.availableOffsets
                                      .map((days) {
                                    final isSelected = settings.reminderOffsets
                                        .contains(days);
                                    return FilterChip(
                                      key: Key('offset_chip_$days'),
                                      label: Text('H-$days'),
                                      selected: isSelected,
                                      showCheckmark: false,
                                      backgroundColor: subtleColor,
                                      selectedColor: isDark
                                          ? AppColors.primaryBlue
                                          : AppColors.darkCharcoal,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(8),
                                        side: BorderSide(
                                          color: isSelected
                                              ? (isDark
                                                  ? AppColors.primaryBlue
                                                  : AppColors.darkCharcoal)
                                              : borderColor,
                                          width: 1,
                                        ),
                                      ),
                                      labelStyle: TextStyle(
                                        fontSize: 12,
                                        fontWeight: isSelected
                                            ? FontWeight.w600
                                            : FontWeight.w500,
                                        color: isSelected
                                            ? Colors.white
                                            : primaryText,
                                      ),
                                      onSelected: subControlsEnabled
                                          ? (_) {
                                              HapticFeedback.selectionClick();
                                              context
                                                  .read<SettingsCubit>()
                                                  .toggleReminderOffset(days);
                                            }
                                          : null,
                                    );
                                  }).toList(),
                                ),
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

                        // Task 14.1: Preferred Notification Time Picker
                        ListTile(
                          key: const Key('preferred_time_tile'),
                          dense: true,
                          enabled: subControlsEnabled,
                          leading: Icon(
                            isApple
                                ? CupertinoIcons.clock
                                : Icons.access_time_outlined,
                            size: 20,
                            color: mutedText,
                          ),
                          title: const Text('Waktu Pengingat'),
                          subtitle: Text(
                            'Ketuk untuk mengubah jam notifikasi',
                            style: TextStyle(fontSize: 11.5, color: mutedText),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                settings.preferredTime,
                                key: const Key('preferred_time_value'),
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: primaryText,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Icon(
                                isApple
                                    ? CupertinoIcons.chevron_right
                                    : Icons.chevron_right,
                                size: 16,
                                color: mutedText,
                              ),
                            ],
                          ),
                          onTap: subControlsEnabled
                              ? () => _pickPreferredTime(context, settings)
                              : null,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Theme Switcher (System / Light / Dark)
                  Text(
                    'Tampilan',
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
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Mode Tema',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: primaryText,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: AppThemeMode.values.map((mode) {
                              final isSelected = settings.themeMode == mode;
                              return Expanded(
                                child: Padding(
                                  padding: EdgeInsets.only(
                                    right: mode == AppThemeMode.dark ? 0 : 8,
                                  ),
                                  child: InkWell(
                                    key: Key('theme_mode_${mode.name}'),
                                    borderRadius: BorderRadius.circular(8),
                                    onTap: state.isUpdating
                                        ? null
                                        : () {
                                            HapticFeedback.selectionClick();
                                            context
                                                .read<SettingsCubit>()
                                                .updateThemeMode(mode);
                                          },
                                    child: AnimatedContainer(
                                      duration: const Duration(milliseconds: 180),
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 10,
                                      ),
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        color: isSelected
                                            ? (isDark
                                                ? AppColors.primaryBlue
                                                : AppColors.darkCharcoal)
                                            : subtleColor,
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(
                                          color: isSelected
                                              ? (isDark
                                                  ? AppColors.primaryBlue
                                                  : AppColors.darkCharcoal)
                                              : borderColor,
                                          width: 1,
                                        ),
                                      ),
                                      child: Text(
                                        mode.displayName,
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: isSelected
                                              ? FontWeight.w600
                                              : FontWeight.w500,
                                          color: isSelected
                                              ? Colors.white
                                              : primaryText,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Data & Custom Categories Management
                  Text(
                    'Data & Kategori',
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
                          key: const Key('manage_categories_tile'),
                          dense: true,
                          leading: Icon(
                            isApple
                                ? CupertinoIcons.tag
                                : Icons.category_outlined,
                            size: 20,
                            color: AppColors.primaryBlue,
                          ),
                          title: const Text('Kelola Kategori'),
                          subtitle: Text(
                            'Tambah, ubah, atau hapus kategori produk kustom',
                            style: TextStyle(fontSize: 11.5, color: mutedText),
                          ),
                          trailing: Icon(
                            isApple
                                ? CupertinoIcons.chevron_right
                                : Icons.chevron_right,
                            size: 18,
                            color: mutedText,
                          ),
                          onTap: () => context.push(AppRouter.manageCategories),
                        ),
                        Divider(
                          height: 1,
                          thickness: 1,
                          indent: 56,
                          color: borderColor,
                        ),
                        ListTile(
                          key: const Key('export_backup_button'),
                          dense: true,
                          leading: Icon(
                            isApple
                                ? CupertinoIcons.arrow_up_doc
                                : Icons.upload_file_outlined,
                            size: 20,
                            color: mutedText,
                          ),
                          title: const Text('Export Cadangan (JSON)'),
                          subtitle: Text(
                            'Simpan atau salin seluruh data produk secara lokal',
                            style: TextStyle(fontSize: 11.5, color: mutedText),
                          ),
                          trailing: Icon(
                            isApple
                                ? CupertinoIcons.chevron_right
                                : Icons.chevron_right,
                            size: 18,
                            color: mutedText,
                          ),
                          onTap: state.isUpdating
                              ? null
                              : () async {
                                  final result = await context
                                      .read<SettingsCubit>()
                                      .exportBackup();
                                  if (result != null && context.mounted) {
                                    await _showExportDialog(context, result);
                                  }
                                },
                        ),
                        Divider(
                          height: 1,
                          thickness: 1,
                          indent: 56,
                          color: borderColor,
                        ),
                        ListTile(
                          key: const Key('import_backup_button'),
                          dense: true,
                          leading: Icon(
                            isApple
                                ? CupertinoIcons.arrow_down_doc
                                : Icons.download_outlined,
                            size: 20,
                            color: mutedText,
                          ),
                          title: const Text('Import / Pulihkan Data (JSON)'),
                          subtitle: Text(
                            'Pulihkan data dari teks cadangan JSON Useva',
                            style: TextStyle(fontSize: 11.5, color: mutedText),
                          ),
                          trailing: Icon(
                            isApple
                                ? CupertinoIcons.chevron_right
                                : Icons.chevron_right,
                            size: 18,
                            color: mutedText,
                          ),
                          onTap: state.isUpdating
                              ? null
                              : () => _showImportDialog(context),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Task 14.3: About App & Version Info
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
                        Padding(
                          padding: const EdgeInsets.all(14),
                          child: Row(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: Image.asset(
                                  'assets/icons/useva_app_icon.png',
                                  width: 48,
                                  height: 48,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) => Container(
                                    width: 48,
                                    height: 48,
                                    decoration: BoxDecoration(
                                      color: subtleColor,
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: borderColor,
                                        width: 1,
                                      ),
                                    ),
                                    child: const Icon(
                                      Icons.inventory_2_outlined,
                                      color: AppColors.primaryBlue,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Useva',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                        color: primaryText,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Personal Product Lifecycle Manager (EXP & PAO)',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: mutedText,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        Divider(
                          height: 1,
                          thickness: 1,
                          color: borderColor,
                        ),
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
                            key: const Key('app_version_text'),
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

class _ImportBackupDialog extends StatefulWidget {
  const _ImportBackupDialog();

  @override
  State<_ImportBackupDialog> createState() => _ImportBackupDialogState();
}

class _ImportBackupDialogState extends State<_ImportBackupDialog> {
  final _controller = TextEditingController();
  String? _errorText;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _pasteFromClipboard() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (data?.text != null && mounted) {
      _controller.text = data!.text!;
      setState(() => _errorText = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Import Cadangan JSON'),
      content: SizedBox(
        width: double.maxFinite,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Tempel data JSON cadangan Useva di bawah ini. Data akan digabungkan dengan aman tanpa menghapus kategori bawaan.',
              style: TextStyle(fontSize: 12.5),
            ),
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton.icon(
                onPressed: _pasteFromClipboard,
                icon: const Icon(Icons.paste_outlined, size: 16),
                label: const Text('Tempel dari Clipboard'),
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              key: const Key('import_backup_input'),
              controller: _controller,
              maxLines: 6,
              decoration: InputDecoration(
                hintText: '{"app": "Useva", ...}',
                errorText: _errorText,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onChanged: (_) {
                if (_errorText != null) setState(() => _errorText = null);
              },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(null),
          child: const Text('Batal'),
        ),
        FilledButton(
          key: const Key('confirm_import_backup_button'),
          onPressed: () {
            final text = _controller.text.trim();
            if (text.isEmpty) {
              setState(() => _errorText = 'Tempel teks JSON terlebih dahulu');
              return;
            }
            Navigator.of(context).pop(text);
          },
          child: const Text('Pulihkan Data'),
        ),
      ],
    );
  }
}
