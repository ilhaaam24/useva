import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

class PlatformAdaptive {
  static bool isIOS(BuildContext context) {
    final platform = Theme.of(context).platform;
    return platform == TargetPlatform.iOS || platform == TargetPlatform.macOS;
  }

  /// Menampilkan DatePicker yang adaptif:
  /// Di iOS menggunakan CupertinoDatePicker di bottom sheet, di Android menggunakan showDatePicker Material.
  static Future<DateTime?> pickDate({
    required BuildContext context,
    required DateTime initialDate,
    DateTime? firstDate,
    DateTime? lastDate,
  }) async {
    final isApple = isIOS(context);
    final minDate = firstDate ?? DateTime(2000);
    final maxDate = lastDate ?? DateTime(2100);

    if (isApple) {
      DateTime selected = initialDate;
      final result = await showCupertinoModalPopup<DateTime>(
        context: context,
        builder: (popupContext) {
          return Container(
            height: 280,
            padding: const EdgeInsets.only(top: 6),
            color: CupertinoColors.systemBackground.resolveFrom(popupContext),
            child: SafeArea(
              top: false,
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      CupertinoButton(
                        child: const Text('Cancel'),
                        onPressed: () => Navigator.of(popupContext).pop(null),
                      ),
                      CupertinoButton(
                        child: const Text(
                          'Select',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        onPressed: () =>
                            Navigator.of(popupContext).pop(selected),
                      ),
                    ],
                  ),
                  Expanded(
                    child: CupertinoDatePicker(
                      mode: CupertinoDatePickerMode.date,
                      initialDateTime: initialDate,
                      minimumDate: minDate,
                      maximumDate: maxDate,
                      onDateTimeChanged: (newDate) {
                        selected = newDate;
                      },
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );
      return result;
    } else {
      return showDatePicker(
        context: context,
        initialDate: initialDate,
        firstDate: minDate,
        lastDate: maxDate,
      );
    }
  }

  /// Menampilkan dialog konfirmasi adaptif
  static Future<bool> showConfirmationDialog({
    required BuildContext context,
    required String title,
    required String content,
    String confirmLabel = 'Yes',
    String cancelLabel = 'Cancel',
    bool isDestructive = false,
  }) async {
    final isApple = isIOS(context);
    final result = await showAdaptiveDialog<bool>(
      context: context,
      builder: (ctx) {
        if (isApple) {
          return CupertinoAlertDialog(
            title: Text(title),
            content: Text(content),
            actions: [
              CupertinoDialogAction(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: Text(cancelLabel),
              ),
              CupertinoDialogAction(
                isDestructiveAction: isDestructive,
                onPressed: () => Navigator.of(ctx).pop(true),
                child: Text(confirmLabel),
              ),
            ],
          );
        } else {
          return AlertDialog(
            title: Text(title),
            content: Text(content),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: Text(cancelLabel),
              ),
              FilledButton(
                style: isDestructive
                    ? FilledButton.styleFrom(
                        backgroundColor: Theme.of(ctx).colorScheme.error,
                      )
                    : null,
                onPressed: () => Navigator.of(ctx).pop(true),
                child: Text(confirmLabel),
              ),
            ],
          );
        }
      },
    );
    return result ?? false;
  }
}
