import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../utils/colors.dart';
import 'popup_controller.dart';

class PopupPage extends StatelessWidget {
  const PopupPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = Get.find<PopupController>();

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): () => Get.back(),
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: GestureDetector(
            onTap: () {}, // 阻止穿透
            child: Container(
              margin: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withAlpha(51),
                    blurRadius: 16,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildTitleBar(c),
                  _buildContent(c),
                  _buildActions(c, context),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTitleBar(PopupController c) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: const BoxDecoration(
        color: AppColors.mainColor,
        borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
      ),
      child: Row(
        children: [
          const Icon(Icons.translate, size: 14, color: AppColors.white),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              'app_name'.tr,
              style: const TextStyle(
                color: AppColors.white,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(4),
              onTap: () => Get.back(),
              child: const Padding(
                padding: EdgeInsets.all(2),
                child: Icon(Icons.close, size: 16, color: AppColors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent(PopupController c) {
    return Obx(() {
      if (c.isLoading.value) {
        return Padding(
          padding: const EdgeInsets.all(24),
          child: const Center(
            child: Column(
              children: [
                SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                SizedBox(height: 8),
                Text('Translating...',
                    style:
                        TextStyle(fontSize: 13, color: AppColors.color_999999)),
              ],
            ),
          ),
        );
      }

      if (c.errorMessage.value != null) {
        return Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            c.errorMessage.value!,
            style:
                const TextStyle(fontSize: 13, color: AppColors.mainColor),
            textAlign: TextAlign.center,
          ),
        );
      }

      return Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 原文
            Text(
              c.sourceText.value,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.color_999999,
                height: 1.4,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const Divider(height: 16),
            // 译文
            Text(
              c.translatedText.value,
              style: const TextStyle(
                fontSize: 14,
                color: AppColors.color_333333,
                height: 1.5,
              ),
            ),
            // 术语匹配
            if (c.matchedTerms.isNotEmpty) ...[
              const SizedBox(height: 12),
              const Divider(height: 1),
              const SizedBox(height: 8),
              Text(
                'matched_terms'.tr.replaceAll('@count', '${c.matchedTerms.length}'),
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.mainColor,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 4),
              Wrap(
                spacing: 6,
                runSpacing: 2,
                children: c.matchedTerms.map((m) {
                  return Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.color_EAEBEF,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      '${m.term.sourceText} → ${m.term.targetText}',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.color_666666,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ],
        ),
      );
    });
  }

  Widget _buildActions(PopupController c, BuildContext context) {
    return Obx(() {
      if (c.isLoading.value || c.errorMessage.value != null) {
        return const SizedBox.shrink();
      }

      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: const BoxDecoration(
          border: Border(
            top: BorderSide(color: AppColors.color_EAEBEF),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            _buildActionButton(Icons.copy, 'copy'.tr, () {
              c.copyResult();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('copied'.tr),
                  duration: const Duration(seconds: 1),
                  behavior: SnackBarBehavior.floating,
                  width: 120,
                ),
              );
            }),
            const SizedBox(width: 8),
            _buildActionButton(
                Icons.refresh, 'retranslate'.tr, c.retranslate),
            const SizedBox(width: 8),
            _buildActionButton(
                Icons.auto_awesome, 'generate_title'.tr, c.toTitleGen),
          ],
        ),
      );
    });
  }

  Widget _buildActionButton(IconData icon, String label, VoidCallback onTap) {
    return InkWell(
      borderRadius: BorderRadius.circular(6),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: AppColors.color_666666),
            const SizedBox(width: 4),
            Text(
              label,
              style: const TextStyle(fontSize: 12, color: AppColors.color_666666),
            ),
          ],
        ),
      ),
    );
  }
}
