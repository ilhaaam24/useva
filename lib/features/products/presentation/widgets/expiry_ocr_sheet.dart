import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/services/image_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/platform_adaptive.dart';
import '../../../../core/widgets/ios_surface.dart';
import '../../domain/services/expiry_date_parser.dart';
import '../../domain/services/expiry_ocr_service.dart';

/// Opens a bottom sheet that lets the user capture or pick a photo of an expiry
/// date label, runs on-device OCR, and returns the chosen [DateTime].
Future<DateTime?> showExpiryOcrSheet({
  required BuildContext context,
  ImageService? imageService,
  ExpiryOcrService? ocrService,
}) {
  return showModalBottomSheet<DateTime>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _ExpiryOcrSheetContent(
      imageService: imageService ?? sl<ImageService>(),
      ocrService: ocrService ??
          (sl.isRegistered<ExpiryOcrService>()
              ? sl<ExpiryOcrService>()
              : const MlKitExpiryOcrService()),
    ),
  );
}

class _ExpiryOcrSheetContent extends StatefulWidget {
  final ImageService imageService;
  final ExpiryOcrService ocrService;

  const _ExpiryOcrSheetContent({
    required this.imageService,
    required this.ocrService,
  });

  @override
  State<_ExpiryOcrSheetContent> createState() => _ExpiryOcrSheetContentState();
}

class _ExpiryOcrSheetContentState extends State<_ExpiryOcrSheetContent> {
  final _dateFormatter = DateFormat('dd MMMM yyyy');

  bool _isScanning = false;
  bool _hasScanned = false;
  List<ParsedExpiryCandidate> _candidates = const [];
  String? _errorMessage;

  Future<void> _scanFromSource(ImageSource source) async {
    setState(() {
      _isScanning = true;
      _errorMessage = null;
    });

    try {
      final picked = await widget.imageService.pickImage(source);
      if (picked == null) {
        if (mounted) {
          setState(() => _isScanning = false);
        }
        return;
      }

      final result = await widget.ocrService.scanImageFile(picked.path);
      if (!mounted) return;

      setState(() {
        _isScanning = false;
        _hasScanned = true;
        _candidates = result.candidates;
        if (result.candidates.isEmpty) {
          _errorMessage =
              'Could not read the expiry date clearly. Try a closer photo in bright lighting.';
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isScanning = false;
        _hasScanned = true;
        _errorMessage = 'Failed to read image: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isApple = PlatformAdaptive.isIOS(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final sheetBg = isDark ? AppColors.surfaceDark : AppColors.offWhite;
    final cardColor = isDark ? AppColors.subtleDark : AppColors.surfaceLight;
    final borderColor = isDark ? AppColors.borderDark : AppColors.borderLight;
    final primaryText = isDark ? AppColors.offWhite : AppColors.inkLight;
    final mutedText =
        isDark ? AppColors.mutedTextDark : AppColors.mutedTextLight;

    return Container(
      key: const Key('expiry_ocr_sheet'),
      decoration: BoxDecoration(
        color: sheetBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
      ),
      padding: EdgeInsets.fromLTRB(
        20,
        12,
        20,
        MediaQuery.of(context).padding.bottom + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: borderColor,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Scan EXP Date',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.3,
                    color: primaryText,
                  ),
                ),
              ),
              IosHeaderAction(
                tooltip: 'Close',
                icon: isApple ? CupertinoIcons.xmark : Icons.close,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Take a photo of the EXP or Best Before date on the packaging to auto-fill.',
            style: TextStyle(fontSize: 13, color: mutedText, height: 1.4),
          ),
          const SizedBox(height: 16),

          if (_isScanning) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 28),
              decoration: BoxDecoration(
                color: cardColor,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                children: [
                  const CircularProgressIndicator.adaptive(),
                  const SizedBox(height: 12),
                  Text(
                    'Reading date from packaging...',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: primaryText,
                    ),
                  ),
                ],
              ),
            ),
          ] else ...[
            if (_candidates.isNotEmpty) ...[
              IosSurface.sectionLabel(context, 'Detected Dates'),
              ...List.generate(_candidates.length, (index) {
                final item = _candidates[index];
                final isBest = index == 0;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Material(
                    color: cardColor,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      key: Key('ocr_candidate_$index'),
                      onTap: () => Navigator.of(context).pop(item.date),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        child: Row(
                          children: [
                            IosIconBadge(
                              icon: isApple
                                  ? CupertinoIcons.calendar_badge_minus
                                  : Icons.event_available_rounded,
                              color: isBest
                                  ? AppColors.primaryBlue
                                  : AppColors.mutedTextLight,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _dateFormatter.format(item.date),
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                      color: primaryText,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Detected: ${item.rawMatch}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: mutedText,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (isBest)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.primaryBlue.withValues(
                                    alpha: 0.12,
                                  ),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  'Recommended',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: isDark
                                        ? AppColors.lightBlue
                                        : AppColors.primaryBlue,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }),
              const SizedBox(height: 10),
            ],

            if (_errorMessage != null) ...[
              Container(
                key: const Key('ocr_error_banner'),
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF2D1619)
                      : const Color(0xFFFFF1F2),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Text(
                  _errorMessage!,
                  style: TextStyle(
                    fontSize: 13,
                    color: isDark ? const Color(0xFFFF6961) : AppColors.expired,
                  ),
                ),
              ),
              const SizedBox(height: 14),
            ],

            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    key: const Key('ocr_camera_button'),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primaryBlue,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: const StadiumBorder(),
                    ),
                    onPressed: () => _scanFromSource(ImageSource.camera),
                    icon: Icon(
                      isApple ? CupertinoIcons.camera : Icons.camera_alt_outlined,
                      size: 18,
                    ),
                    label: Text(
                      _hasScanned ? 'Retake Photo' : 'Open Camera',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.tonalIcon(
                    key: const Key('ocr_gallery_button'),
                    style: FilledButton.styleFrom(
                      backgroundColor: cardColor,
                      foregroundColor: primaryText,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: const StadiumBorder(),
                    ),
                    onPressed: () => _scanFromSource(ImageSource.gallery),
                    icon: Icon(
                      isApple ? CupertinoIcons.photo : Icons.photo_library_outlined,
                      size: 18,
                    ),
                    label: const Text(
                      'From Gallery',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
