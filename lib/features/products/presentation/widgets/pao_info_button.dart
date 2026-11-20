import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/platform_adaptive.dart';

class PaoInfoButton extends StatelessWidget {
  final String label;

  const PaoInfoButton({
    super.key,
    this.label = 'Apa itu PAO?',
  });

  static Future<void> showPaoInfoDialog(BuildContext context) async {
    final isApple = PlatformAdaptive.isIOS(context);
    const title = 'Apa itu PAO?';
    const content =
        'PAO (Period After Opening) adalah masa ketahanan produk setelah kemasan pertama kali dibuka, biasanya ditandai simbol jar terbuka seperti 6M (6 bulan) atau 12M (12 bulan) pada skincare dan kosmetik.\n\nBerbeda dari tanggal EXP yang berlaku sebelum produk dibuka, batas akhir PAO dihitung dari tanggal produk mulai dibuka ditambah durasi PAO.';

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
                child: const Text('Mengerti'),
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
              child: const Text('Mengerti'),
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

