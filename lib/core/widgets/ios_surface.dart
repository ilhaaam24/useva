import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

/// Shared iOS 27 inspired surface primitives: soft glass circular header actions,
/// inset-grouped card decorations, and pill-track segmented controls.
class IosSurface {
  const IosSurface._();

  static BoxDecoration cardDecoration(
    BuildContext context, {
    double radius = 22,
    Color? color,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return BoxDecoration(
      color: color ?? (isDark ? AppColors.surfaceDark : AppColors.surfaceLight),
      borderRadius: BorderRadius.circular(radius),
      boxShadow: isDark
          ? const []
          : [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.035),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
            ],
    );
  }

  static Widget sectionLabel(BuildContext context, String text) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.only(left: 6, bottom: 8),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.1,
          color: isDark ? AppColors.mutedTextDark : AppColors.mutedTextLight,
        ),
      ),
    );
  }
}

/// Circular iOS 27 style translucent-feel header action button.
class IosHeaderAction extends StatelessWidget {
  final IconData icon;
  final String? tooltip;
  final VoidCallback? onPressed;
  final Color? iconColor;
  final bool isProminent;

  const IosHeaderAction({
    super.key,
    required this.icon,
    this.tooltip,
    required this.onPressed,
    this.iconColor,
    this.isProminent = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isProminent
        ? (isDark ? AppColors.lightBlue : AppColors.primaryBlue)
        : (isDark ? AppColors.surfaceDark : AppColors.surfaceLight);
    final fgColor = isProminent
        ? Colors.white
        : (iconColor ?? (isDark ? AppColors.offWhite : AppColors.inkLight));

    final button = Material(
      color: bgColor,
      shape: const CircleBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onPressed,
        child: SizedBox(
          width: 36,
          height: 36,
          child: Icon(icon, size: 19, color: fgColor),
        ),
      ),
    );

    final wrapped = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Center(child: button),
    );

    if (tooltip != null) {
      return Tooltip(message: tooltip!, child: wrapped);
    }
    return wrapped;
  }
}

/// Colored squircle icon badge matching Apple iOS Settings / Reminders rows.
class IosIconBadge extends StatelessWidget {
  final IconData icon;
  final Color color;
  final double size;

  const IosIconBadge({
    super.key,
    required this.icon,
    required this.color,
    this.size = 30,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(size * 0.28),
      ),
      alignment: Alignment.center,
      child: Icon(icon, size: size * 0.56, color: Colors.white),
    );
  }
}
