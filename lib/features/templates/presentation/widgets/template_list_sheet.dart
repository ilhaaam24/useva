import 'dart:io';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/platform_adaptive.dart';
import '../../../categories/domain/entities/category.dart';
import '../../domain/entities/product_template.dart';
import '../bloc/template_list_cubit.dart';
import '../bloc/template_list_state.dart';

/// Shows the Template List bottom sheet and returns the selected [ProductTemplate],
/// or null if dismissed.
Future<ProductTemplate?> showTemplateListSheet({
  required BuildContext context,
}) {
  return showModalBottomSheet<ProductTemplate>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) {
      return BlocProvider(
        create: (_) => sl<TemplateListCubit>()..loadTemplates(),
        child: const TemplateListSheet(),
      );
    },
  );
}

class TemplateListSheet extends StatelessWidget {
  const TemplateListSheet({super.key});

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

    return Container(
      key: const Key('template_list_sheet'),
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.78,
      ),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCharcoal : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
        border: Border(
          top: BorderSide(color: borderColor, width: 1),
          left: BorderSide(color: borderColor, width: 1),
          right: BorderSide(color: borderColor, width: 1),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 10),
          Container(
            width: 36,
            height: 4,
            decoration: BoxDecoration(
              color: borderColor,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 12, 12),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Template Produk',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                          color: primaryText,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Pilih template untuk mengisi detail produk secara cepat.',
                        style: TextStyle(fontSize: 12, color: mutedText),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Tutup',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: Icon(
                    isApple ? CupertinoIcons.xmark : Icons.close,
                    size: 20,
                    color: mutedText,
                  ),
                ),
              ],
            ),
          ),
          Divider(height: 1, thickness: 1, color: borderColor),
          Flexible(
            child: BlocBuilder<TemplateListCubit, TemplateListState>(
              builder: (context, state) {
                if (state is TemplateListLoading) {
                  return const Padding(
                    padding: EdgeInsets.all(36),
                    child: Center(child: CircularProgressIndicator.adaptive()),
                  );
                }

                if (state is TemplateListError) {
                  return Padding(
                    padding: const EdgeInsets.all(24),
                    child: Center(
                      child: Text(
                        state.message,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
                  );
                }

                if (state is TemplateListLoaded) {
                  if (state.templates.isEmpty) {
                    return Padding(
                      key: const Key('template_list_empty'),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 28,
                        vertical: 40,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 56,
                            height: 56,
                            decoration: BoxDecoration(
                              color: subtleColor,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: borderColor, width: 1),
                            ),
                            child: Icon(
                              isApple
                                  ? CupertinoIcons.bookmark
                                  : Icons.bookmarks_outlined,
                              size: 28,
                              color: mutedText,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            'Belum Ada Template',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: primaryText,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Simpan produk yang sering Anda beli dari halaman Detail Produk agar mudah ditambahkan kembali.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13,
                              height: 1.4,
                              color: mutedText,
                            ),
                          ),
                        ],
                      ),
                    );
                  }

                  return ListView.separated(
                    shrinkWrap: true,
                    padding: const EdgeInsets.all(16),
                    itemCount: state.templates.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final template = state.templates[index];
                      final category = state.categoriesMap[template.categoryId];
                      return _buildTemplateCard(
                        context: context,
                        template: template,
                        category: category,
                        isApple: isApple,
                        isDark: isDark,
                        surfaceColor: surfaceColor,
                        subtleColor: subtleColor,
                        borderColor: borderColor,
                        primaryText: primaryText,
                        mutedText: mutedText,
                      );
                    },
                  );
                }

                return const SizedBox.shrink();
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTemplateCard({
    required BuildContext context,
    required ProductTemplate template,
    required Category? category,
    required bool isApple,
    required bool isDark,
    required Color surfaceColor,
    required Color subtleColor,
    required Color borderColor,
    required Color primaryText,
    required Color mutedText,
  }) {
    final hasImage =
        template.imagePath != null && template.imagePath!.isNotEmpty;

    return Material(
      color: surfaceColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: borderColor, width: 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: Key('template_item_${template.id}'),
        onTap: () => Navigator.of(context).pop(template),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: subtleColor,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: borderColor, width: 1),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(9),
                  child: hasImage
                      ? Image.file(
                          File(template.imagePath!),
                          width: 42,
                          height: 42,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => Icon(
                            isApple
                                ? CupertinoIcons.bookmark
                                : Icons.bookmark_border,
                            size: 20,
                            color: AppColors.primaryBlue,
                          ),
                        )
                      : Icon(
                          isApple
                              ? CupertinoIcons.bookmark
                              : Icons.bookmark_border,
                          size: 20,
                          color: AppColors.primaryBlue,
                        ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      template.name,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: primaryText,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (template.brand != null &&
                        template.brand!.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        template.brand!,
                        style: TextStyle(fontSize: 12, color: mutedText),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        if (category != null)
                          _buildMetaTag(
                            label: category.name,
                            subtleColor: subtleColor,
                            borderColor: borderColor,
                            textColor: mutedText,
                          ),
                        if (template.paoValue != null)
                          _buildMetaTag(
                            label:
                                'PAO ${template.paoValue}${template.paoUnit?.shortLabel ?? "M"}',
                            subtleColor: subtleColor,
                            borderColor: borderColor,
                            textColor: AppColors.skincareAndBeauty,
                          ),
                        if (template.storageLocation != null &&
                            template.storageLocation!.isNotEmpty)
                          _buildMetaTag(
                            label: template.storageLocation!,
                            subtleColor: subtleColor,
                            borderColor: borderColor,
                            textColor: mutedText,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                key: Key('delete_template_${template.id}'),
                tooltip: 'Hapus template',
                onPressed: () {
                  context.read<TemplateListCubit>().removeTemplate(template.id);
                },
                icon: Icon(
                  isApple ? CupertinoIcons.trash : Icons.delete_outline,
                  size: 18,
                  color: mutedText,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMetaTag({
    required String label,
    required Color subtleColor,
    required Color borderColor,
    required Color textColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: subtleColor,
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: borderColor, width: 1),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: textColor,
        ),
      ),
    );
  }
}

