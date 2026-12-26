import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/platform_adaptive.dart';

class PaoInfoButton extends StatelessWidget {
  final String label;

  const PaoInfoButton({
    super.key,
    this.label = 'What is PAO?',
  });

  static Future<void> showPaoInfoDialog(BuildContext context) async {
    final isApple = PlatformAdaptive.isIOS(context);
    const title = 'What is PAO?';
    const content =
        'PAO (Period After Opening) is how long a product stays usable after first opening, usually shown as an open-jar symbol like 6M (6 months) or 12M (12 months) on skincare and cosmetics.\n\nUnlike the EXP date, which applies before opening, the PAO deadline is calculated from the opened date plus the PAO duration.';

    await showAdaptiveDialog<void>(
      context: context,
      builder: (ctx) {
        if (isApple) {
          return CupertinoAlertDialog(
            title: const Text(title),
            content: const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text(content),
            ),
            actions: [
              CupertinoDialogAction(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('Got it'),
              ),
            ],
          );
        }
        return AlertDialog(
          title: const Text(title),
          content: const Text(content),
          actions: [
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Got it'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isApple = PlatformAdaptive.isIOS(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return InkWell(
      key: const Key('pao_info_button'),
      borderRadius: BorderRadius.circular(6),
      onTap: () => showPaoInfoDialog(context),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isApple ? CupertinoIcons.question_circle : Icons.help_outline,
              size: 15,
              color: isDark ? AppColors.lightBlue : AppColors.primaryBlue,
            ),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: isDark ? AppColors.lightBlue : AppColors.primaryBlue,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

