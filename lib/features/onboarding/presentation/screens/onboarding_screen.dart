import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/platform_adaptive.dart';
import '../../../settings/domain/repositories/settings_repository.dart';

class _OnboardingSlideData {
  final IconData materialIcon;
  final IconData cupertinoIcon;
  final Color accentColor;
  final String badge;
  final String title;
  final String description;

  const _OnboardingSlideData({
    required this.materialIcon,
    required this.cupertinoIcon,
    required this.accentColor,
    required this.badge,
    required this.title,
    required this.description,
  });
}

class OnboardingScreen extends StatefulWidget {
  final VoidCallback? onCompleted;

  const OnboardingScreen({super.key, this.onCompleted});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;
  bool _isSaving = false;

  static const List<_OnboardingSlideData> _slides = [
    _OnboardingSlideData(
      materialIcon: Icons.inventory_2_outlined,
      cupertinoIcon: CupertinoIcons.archivebox,
      accentColor: AppColors.primaryBlue,
      badge: '01 · USEVA',
      title: 'Ketahui Apa yang Anda Miliki',
      description:
          'Catat produk makanan, skincare, personal care, dan kebutuhan rumah tangga dalam hitungan detik. Seluruh data tersimpan privat secara lokal di perangkat Anda.',
    ),
    _OnboardingSlideData(
      materialIcon: Icons.timelapse_outlined,
      cupertinoIcon: CupertinoIcons.timer,
      accentColor: AppColors.skincareAndBeauty,
      badge: '02 · EXP & PAO',
      title: 'Pantau EXP dan PAO Tanpa Tertukar',
      description:
          'Tanggal kedaluwarsa kemasan (EXP) dan masa pakai setelah dibuka (PAO seperti 6M atau 12M) dipantau terpisah dengan perhitungan kalender yang akurat.',
    ),
    _OnboardingSlideData(
      materialIcon: Icons.notifications_active_outlined,
      cupertinoIcon: CupertinoIcons.bell,
      accentColor: AppColors.safe,
      badge: '03 · USE FIRST',
      title: 'Dashboard Prioritas & Pengingat Tepat Waktu',
      description:
          'Lihat produk yang perlu diperhatikan lebih dahulu di dashboard pintar dan dapatkan pengingat lokal sebelum batas EXP atau PAO berakhir.',
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _completeOnboarding() async {
    if (_isSaving) return;
    setState(() => _isSaving = true);

    try {
      if (sl.isRegistered<SettingsRepository>()) {
        final repo = sl<SettingsRepository>();
        final current = await repo.getSettings();
        await repo.saveSettings(current.copyWith(hasSeenOnboarding: true));
      }
    } catch (_) {}

    if (!mounted) return;
    if (widget.onCompleted != null) {
      widget.onCompleted!();
    } else {
      context.go(AppRouter.home);
    }
  }

  void _nextPage() {
    if (_currentPage < _slides.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    } else {
      _completeOnboarding();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isApple = PlatformAdaptive.isIOS(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surfaceColor =
        isDark ? AppColors.surfaceDark : AppColors.surfaceLight;
    final subtleColor = isDark ? AppColors.subtleDark : AppColors.subtleLight;
    final borderColor = isDark ? AppColors.borderDark : AppColors.borderLight;
    final primaryText = isDark ? AppColors.offWhite : AppColors.darkCharcoal;
    final mutedText =
        isDark ? AppColors.mutedTextDark : AppColors.mutedTextLight;

    final isLastPage = _currentPage == _slides.length - 1;

    return Scaffold(
      key: const Key('onboarding_screen'),
      backgroundColor: isDark ? AppColors.darkCharcoal : Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            // Top Bar with Skip
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Useva',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: primaryText,
                    ),
                  ),
                  if (!isLastPage)
                    TextButton(
                      key: const Key('onboarding_skip_button'),
                      onPressed: _isSaving ? null : _completeOnboarding,
                      child: Text(
                        'Lewati',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: mutedText,
                        ),
                      ),
                    )
                  else
                    const SizedBox(height: 48),
                ],
              ),
            ),

            // Slides
            Expanded(
              child: PageView.builder(
                key: const Key('onboarding_page_view'),
                controller: _pageController,
                itemCount: _slides.length,
                onPageChanged: (index) {
                  setState(() => _currentPage = index);
                },
                itemBuilder: (context, index) {
                  final slide = _slides[index];
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 28),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 112,
                          height: 112,
                          decoration: BoxDecoration(
                            color: subtleColor,
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(color: borderColor, width: 1),
                          ),
                          child: Icon(
                            isApple ? slide.cupertinoIcon : slide.materialIcon,
                            size: 52,
                            color: slide.accentColor,
                          ),
                        ),
                        const SizedBox(height: 28),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: subtleColor,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: borderColor, width: 1),
                          ),
                          child: Text(
                            slide.badge,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.6,
                              color: slide.accentColor,
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          slide.title,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            height: 1.25,
                            color: primaryText,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          slide.description,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 15,
                            height: 1.5,
                            color: mutedText,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),

            // Bottom Indicator & CTA
            Container(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
              decoration: BoxDecoration(
                color: surfaceColor,
                border: Border(
                  top: BorderSide(color: borderColor, width: 1),
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(_slides.length, (index) {
                      final isActive = index == _currentPage;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        width: isActive ? 24 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: isActive
                              ? AppColors.primaryBlue
                              : borderColor,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: FilledButton(
                      key: const Key('onboarding_primary_button'),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primaryBlue,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      onPressed: _isSaving ? null : _nextPage,
                      child: Text(
                        isLastPage ? 'Mulai Gunakan Useva' : 'Lanjut',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

