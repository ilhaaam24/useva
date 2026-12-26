import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/constants/enums.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/platform_adaptive.dart';
import '../../../../core/widgets/ios_surface.dart';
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
          title: const Text('Data Backup (JSON)'),
          content: SizedBox(
            width: double.maxFinite,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (result.filePath != null) ...[
                  Text(
                    'Saved to: ${result.filePath}',
                    style: const TextStyle(fontSize: 12),
                  ),
                  const SizedBox(height: 10),
                ],
                const Text(
                  'Copy the JSON text below to store your backup safely:',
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
              child: const Text('Close'),
            ),
            OutlinedButton.icon(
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
                      content: Text('Backup JSON copied to clipboard.'),
                    ),
                  );
                }
              },
              icon: const Icon(Icons.copy_outlined, size: 16),
              label: const Text('Copy JSON'),
            ),
            FilledButton.icon(
              key: const Key('share_backup_file_button'),
              onPressed: () async {
                if (dialogCtx.mounted) {
                  Navigator.of(dialogCtx).pop();
                }
                try {
                  if (result.filePath != null &&
                      await File(result.filePath!).exists()) {
                    await SharePlus.instance.share(
                      ShareParams(
                        files: [XFile(result.filePath!)],
                        subject: 'Useva Data Backup (JSON)',
                      ),
                    );
                  } else {
                    await SharePlus.instance.share(
                      ShareParams(
                        text: result.jsonContent,
                        subject: 'Useva Data Backup (JSON)',
                      ),
                    );
                  }
                } catch (_) {
                  await Clipboard.setData(
                    ClipboardData(text: result.jsonContent),
                  );
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Backup JSON copied to clipboard.'),
                      ),
                    );
                  }
                }
              },
              icon: const Icon(Icons.share_outlined, size: 16),
              label: const Text('Share File'),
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
      helpText: 'Select Reminder Time',
      cancelText: 'Cancel',
      confirmText: 'Save',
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
    final subtleColor = isDark ? AppColors.subtleDark : AppColors.subtleLight;
    final primaryText = isDark ? AppColors.offWhite : AppColors.inkLight;
    final mutedText =
        isDark ? AppColors.mutedTextDark : AppColors.mutedTextLight;

    return BlocProvider(
      create: (_) => sl<SettingsCubit>()..loadSettings(),
      child: Scaffold(
        appBar: AppBar(
          centerTitle: false,
          title: const Text(
            'Settings',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.5,
            ),
          ),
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
                        child: const Text('Reload'),
                      ),
                    ],
                  ),
                ),
              );
            }

            if (state is SettingsLoaded) {
              final settings = state.settings;
              final offsetsLabel = settings.reminderOffsets
                  .map((d) => 'D-$d')
                  .join(', ');
              final subControlsEnabled =
                  settings.notificationsEnabled && !state.isUpdating;

              return ListView(
                padding: EdgeInsets.fromLTRB(
                  16,
                  8,
                  16,
                  isApple ? 104 : 88,
                ),
                children: [
                  IosSurface.sectionLabel(context, 'Notifications & Reminders'),

                  // Permission Denied Callout (Task 7.9)
                  if (state.permissionDenied) ...[
                    Container(
                      key: const Key('permission_denied_banner'),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: isDark
                            ? const Color(0xFF2D1619)
                            : const Color(0xFFFFF1F2),
                        borderRadius: BorderRadius.circular(20),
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
                                  'Notification Permission Disabled',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: isDark
                                        ? const Color(0xFFFF6961)
                                        : AppColors.expired,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Reminders require notification permission. Enable notifications in your device settings, then try again.',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: primaryText,
                            ),
                          ),
                          const SizedBox(height: 12),
                          OutlinedButton(
                            key: const Key('retry_permission_button'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: isDark
                                  ? const Color(0xFFFF6961)
                                  : AppColors.expired,
                              side: BorderSide(
                                color: AppColors.expired.withValues(alpha: 0.4),
                              ),
                              shape: const StadiumBorder(),
                            ),
                            onPressed: state.isUpdating
                                ? null
                                : () => context
                                    .read<SettingsCubit>()
                                    .toggleNotifications(true),
                            child: const Text('Request Permission Again'),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],

                  // Main Notification Settings Surface (Tasks 7.12, 14.1, 14.2)
                  Container(
                    decoration: IosSurface.cardDecoration(context, radius: 20),
                    clipBehavior: Clip.antiAlias,
                    child: Material(
                      color: Colors.transparent,
                      child: Column(
                        children: [
                          // Master Toggle
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 10,
                            ),
                            child: Row(
                              children: [
                                SizedBox(
                                  width: 24,
                                  child: Icon(
                                    isApple
                                        ? CupertinoIcons.bell
                                        : Icons.notifications_outlined,
                                    size: 20,
                                    color: isDark
                                        ? AppColors.lightBlue
                                        : AppColors.primaryBlue,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    'Enable Local Reminders',
                                    style: TextStyle(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w600,
                                      color: primaryText,
                                    ),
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
                            height: 0.5,
                            thickness: 0.5,
                            indent: 52,
                            color: borderColor,
                          ),

                          // Task 14.2: Per-type EXP Reminder Toggle
                          ListTile(
                            dense: true,
                            minLeadingWidth: 24,
                            horizontalTitleGap: 12,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 2,
                            ),
                            leading: SizedBox(
                              width: 24,
                              child: Icon(
                                isApple
                                    ? CupertinoIcons.calendar_badge_minus
                                    : Icons.event_busy_outlined,
                                size: 20,
                                color: mutedText,
                              ),
                            ),
                            title: Text(
                              'EXP Date Reminders',
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w500,
                                color: primaryText,
                              ),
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
                            height: 0.5,
                            thickness: 0.5,
                            indent: 52,
                            color: borderColor,
                          ),

                          // Task 14.2: Per-type PAO Reminder Toggle
                          ListTile(
                            dense: true,
                            minLeadingWidth: 24,
                            horizontalTitleGap: 12,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 2,
                            ),
                            leading: SizedBox(
                              width: 24,
                              child: Icon(
                                isApple
                                    ? CupertinoIcons.timer
                                    : Icons.timelapse_outlined,
                                size: 20,
                                color: mutedText,
                              ),
                            ),
                            title: Text(
                              'PAO Limit Reminders',
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w500,
                                color: primaryText,
                              ),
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
                            height: 0.5,
                            thickness: 0.5,
                            indent: 52,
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
                                    SizedBox(
                                      width: 24,
                                      child: Icon(
                                        isApple
                                            ? CupertinoIcons.calendar
                                            : Icons.event_repeat_outlined,
                                        size: 20,
                                        color: mutedText,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        'Reminder Schedule',
                                        style: TextStyle(
                                          fontSize: 14.5,
                                          fontWeight: FontWeight.w500,
                                          color: primaryText,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      offsetsLabel,
                                      key: const Key(
                                        'reminder_offsets_summary',
                                      ),
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                        color: mutedText,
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
                                      final isSelected = settings
                                          .reminderOffsets
                                          .contains(days);
                                      return FilterChip(
                                        key: Key('offset_chip_$days'),
                                        label: Text('D-$days'),
                                        selected: isSelected,
                                        showCheckmark: false,
                                        backgroundColor: subtleColor,
                                        selectedColor: isDark
                                            ? AppColors.lightBlue
                                            : AppColors.primaryBlue,
                                        side: BorderSide.none,
                                        shape: const StadiumBorder(),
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
                            height: 0.5,
                            thickness: 0.5,
                            indent: 52,
                            color: borderColor,
                          ),

                          // Task 14.1: Preferred Notification Time Picker
                          ListTile(
                            key: const Key('preferred_time_tile'),
                            dense: true,
                            minLeadingWidth: 24,
                            horizontalTitleGap: 12,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 2,
                            ),
                            enabled: subControlsEnabled,
                            leading: SizedBox(
                              width: 24,
                              child: Icon(
                                isApple
                                    ? CupertinoIcons.clock
                                    : Icons.access_time_outlined,
                                size: 20,
                                color: mutedText,
                              ),
                            ),
                            title: Text(
                              'Reminder Time',
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w500,
                                color: primaryText,
                              ),
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: subtleColor,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    settings.preferredTime,
                                    key: const Key('preferred_time_value'),
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: primaryText,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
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
                          Divider(
                            height: 0.5,
                            thickness: 0.5,
                            indent: 52,
                            color: borderColor,
                          ),

                          // Instant Test Notification
                          ListTile(
                            key: const Key('test_notification_tile'),
                            dense: true,
                            minLeadingWidth: 24,
                            horizontalTitleGap: 12,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 2,
                            ),
                            enabled: !state.isUpdating,
                            leading: SizedBox(
                              width: 24,
                              child: Icon(
                                isApple
                                    ? CupertinoIcons.paperplane
                                    : Icons.notifications_active_outlined,
                                size: 20,
                                color: isDark
                                    ? AppColors.lightBlue
                                    : AppColors.primaryBlue,
                              ),
                            ),
                            title: Text(
                              'Send Test Notification',
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w500,
                                color: primaryText,
                              ),
                            ),
                            trailing: Icon(
                              isApple
                                  ? CupertinoIcons.chevron_right
                                  : Icons.chevron_right,
                              size: 16,
                              color: mutedText,
                            ),
                            onTap: state.isUpdating
                                ? null
                                : () {
                                    HapticFeedback.selectionClick();
                                    context
                                        .read<SettingsCubit>()
                                        .sendTestNotification();
                                  },
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 18),

                  // Theme Switcher (System / Light / Dark) — iOS Pill Segmented Control
                  IosSurface.sectionLabel(context, 'Appearance'),
                  Container(
                    decoration: IosSurface.cardDecoration(context, radius: 20),
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            SizedBox(
                              width: 24,
                              child: Icon(
                                isApple
                                    ? CupertinoIcons.paintbrush
                                    : Icons.palette_outlined,
                                size: 20,
                                color: mutedText,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Text(
                              'Theme Mode',
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w600,
                                color: primaryText,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: isDark
                                ? AppColors.subtleDark
                                : const Color(0xFFE5E5EA),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Row(
                            children: AppThemeMode.values.map((mode) {
                              final isSelected = settings.themeMode == mode;
                              return Expanded(
                                child: GestureDetector(
                                  key: Key('theme_mode_${mode.name}'),
                                  behavior: HitTestBehavior.opaque,
                                  onTap: state.isUpdating
                                      ? null
                                      : () {
                                          HapticFeedback.selectionClick();
                                          context
                                              .read<SettingsCubit>()
                                              .updateThemeMode(mode);
                                        },
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 200),
                                    curve: Curves.easeOutCubic,
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 8,
                                    ),
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: isSelected
                                          ? (isDark
                                              ? const Color(0xFF3A3A3C)
                                              : AppColors.surfaceLight)
                                          : Colors.transparent,
                                      borderRadius: BorderRadius.circular(999),
                                      boxShadow: isSelected && !isDark
                                          ? [
                                              BoxShadow(
                                                color: Colors.black.withValues(
                                                  alpha: 0.08,
                                                ),
                                                blurRadius: 8,
                                                offset: const Offset(0, 2),
                                              ),
                                            ]
                                          : const [],
                                    ),
                                    child: Text(
                                      mode.displayName,
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: isSelected
                                            ? FontWeight.w700
                                            : FontWeight.w500,
                                        color: isSelected
                                            ? primaryText
                                            : mutedText,
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 18),

                  // Data & Custom Categories Management
                  IosSurface.sectionLabel(context, 'Data & Categories'),
                  Container(
                    decoration: IosSurface.cardDecoration(context, radius: 20),
                    clipBehavior: Clip.antiAlias,
                    child: Material(
                      color: Colors.transparent,
                      child: Column(
                        children: [
                          ListTile(
                            key: const Key('manage_categories_tile'),
                            dense: true,
                            minLeadingWidth: 24,
                            horizontalTitleGap: 12,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 2,
                            ),
                            leading: SizedBox(
                              width: 24,
                              child: Icon(
                                isApple
                                    ? CupertinoIcons.tag
                                    : Icons.category_outlined,
                                size: 20,
                                color: mutedText,
                              ),
                            ),
                            title: Text(
                              'Manage Categories',
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w500,
                                color: primaryText,
                              ),
                            ),
                            trailing: Icon(
                              isApple
                                  ? CupertinoIcons.chevron_right
                                  : Icons.chevron_right,
                              size: 16,
                              color: mutedText,
                            ),
                            onTap: () =>
                                context.push(AppRouter.manageCategories),
                          ),
                          Divider(
                            height: 0.5,
                            thickness: 0.5,
                            indent: 52,
                            color: borderColor,
                          ),
                          ListTile(
                            key: const Key('export_backup_button'),
                            dense: true,
                            minLeadingWidth: 24,
                            horizontalTitleGap: 12,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 2,
                            ),
                            leading: SizedBox(
                              width: 24,
                              child: Icon(
                                isApple
                                    ? CupertinoIcons.arrow_up_doc
                                    : Icons.upload_file_outlined,
                                size: 20,
                                color: isDark
                                    ? AppColors.lightBlue
                                    : AppColors.primaryBlue,
                              ),
                            ),
                            title: Text(
                              'Export Backup (JSON)',
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w500,
                                color: primaryText,
                              ),
                            ),
                            trailing: Icon(
                              isApple
                                  ? CupertinoIcons.chevron_right
                                  : Icons.chevron_right,
                              size: 16,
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
                            height: 0.5,
                            thickness: 0.5,
                            indent: 52,
                            color: borderColor,
                          ),
                          ListTile(
                            key: const Key('import_backup_button'),
                            dense: true,
                            minLeadingWidth: 24,
                            horizontalTitleGap: 12,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 2,
                            ),
                            leading: SizedBox(
                              width: 24,
                              child: Icon(
                                isApple
                                    ? CupertinoIcons.arrow_down_doc
                                    : Icons.download_outlined,
                                size: 20,
                                color: mutedText,
                              ),
                            ),
                            title: Text(
                              'Import / Restore Data (JSON)',
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w500,
                                color: primaryText,
                              ),
                            ),
                            trailing: Icon(
                              isApple
                                  ? CupertinoIcons.chevron_right
                                  : Icons.chevron_right,
                              size: 16,
                              color: mutedText,
                            ),
                            onTap: state.isUpdating
                                ? null
                                : () => _showImportDialog(context),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 18),

                  // Task 14.3: About App & Version Info
                  IosSurface.sectionLabel(context, 'About Useva'),
                  Container(
                    decoration: IosSurface.cardDecoration(context, radius: 20),
                    clipBehavior: Clip.antiAlias,
                    child: Material(
                      color: Colors.transparent,
                      child: Column(
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                            child: Row(
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: Image.asset(
                                    'assets/icons/useva_app_icon.png',
                                    width: 32,
                                    height: 32,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, _, _) => Container(
                                      width: 32,
                                      height: 32,
                                      decoration: BoxDecoration(
                                        color: subtleColor,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: const Icon(
                                        Icons.inventory_2_outlined,
                                        size: 18,
                                        color: AppColors.primaryBlue,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    'Useva',
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                      letterSpacing: -0.2,
                                      color: primaryText,
                                    ),
                                  ),
                                ),
                                Text(
                                  '1.0.0',
                                  key: const Key('app_version_text'),
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w600,
                                    color: mutedText,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Divider(
                            height: 0.5,
                            thickness: 0.5,
                            indent: 52,
                            color: borderColor,
                          ),
                          ListTile(
                            dense: true,
                            minLeadingWidth: 24,
                            horizontalTitleGap: 12,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 2,
                            ),
                            leading: SizedBox(
                              width: 24,
                              child: Icon(
                                isApple
                                    ? CupertinoIcons.lock_shield
                                    : Icons.shield_outlined,
                                size: 20,
                                color: mutedText,
                              ),
                            ),
                            title: Text(
                              'Local-First Storage',
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w500,
                                color: primaryText,
                              ),
                            ),
                          ),
                          Divider(
                            height: 0.5,
                            thickness: 0.5,
                            indent: 52,
                            color: borderColor,
                          ),
                          ListTile(
                            dense: true,
                            minLeadingWidth: 24,
                            horizontalTitleGap: 12,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 2,
                            ),
                            leading: SizedBox(
                              width: 24,
                              child: Icon(
                                isApple
                                    ? CupertinoIcons.book
                                    : Icons.menu_book_outlined,
                                size: 20,
                                color: mutedText,
                              ),
                            ),
                            title: Text(
                              'View Getting Started Guide',
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w500,
                                color: primaryText,
                              ),
                            ),
                            trailing: Icon(
                              isApple
                                  ? CupertinoIcons.chevron_right
                                  : Icons.chevron_right,
                              size: 16,
                              color: mutedText,
                            ),
                            onTap: () => context.push(AppRouter.onboarding),
                          ),
                        ],
                      ),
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

  Future<void> _pickJsonFile() async {
    try {
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['json'],
      );
      if (files.isEmpty) return;

      final picked = files.first;
      if (picked.path == null || picked.path!.isEmpty) return;
      final content = await File(picked.path!).readAsString();

      if (content.trim().isNotEmpty && mounted) {
        _controller.text = content;
        setState(() => _errorText = null);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _errorText = 'Failed to read JSON file: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Import JSON Backup'),
      content: SizedBox(
        width: double.maxFinite,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Select a Useva .json backup file or paste the JSON text below. Data is merged safely without removing default categories.',
              style: TextStyle(fontSize: 12.5),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.tonalIcon(
                  key: const Key('pick_backup_file_button'),
                  onPressed: _pickJsonFile,
                  icon: const Icon(Icons.folder_open_outlined, size: 16),
                  label: const Text('Choose .json File'),
                ),
                OutlinedButton.icon(
                  onPressed: _pasteFromClipboard,
                  icon: const Icon(Icons.paste_outlined, size: 16),
                  label: const Text('Paste Clipboard'),
                ),
              ],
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
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const Key('confirm_import_backup_button'),
          onPressed: () {
            final text = _controller.text.trim();
            if (text.isEmpty) {
              setState(() => _errorText = 'Please paste JSON text first');
              return;
            }
            Navigator.of(context).pop(text);
          },
          child: const Text('Restore Data'),
        ),
      ],
    );
  }
}
