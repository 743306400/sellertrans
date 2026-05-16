import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../utils/colors.dart';
import 'history_controller.dart';

class HistoryPage extends StatelessWidget {
  const HistoryPage({super.key});

  static String _formatTime(String? isoString) {
    if (isoString == null) return '';
    try {
      final dt = DateTime.parse(isoString);
      final m = dt.month.toString().padLeft(2, '0');
      final d = dt.day.toString().padLeft(2, '0');
      final h = dt.hour.toString().padLeft(2, '0');
      final min = dt.minute.toString().padLeft(2, '0');
      return '$dt.year-$m-$d $h:$min';
    } catch (_) {
      return isoString;
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = Get.find<HistoryController>();

    return Scaffold(
      backgroundColor: AppColors.mainBgColor,
      appBar: AppBar(
        title: Text('history'.tr),
        backgroundColor: AppColors.white,
        foregroundColor: AppColors.color_333333,
        elevation: 0,
        actions: [
          TextButton(
            onPressed: c.clearHistory,
            child: Text('clear'.tr,
                style: const TextStyle(color: AppColors.mainColor)),
          ),
        ],
      ),
      body: Obx(() {
        if (c.items.isEmpty) {
          return Center(
            child: Text('no_match'.tr,
                style: const TextStyle(
                    fontSize: 14, color: AppColors.color_999999)),
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: c.items.length,
          itemBuilder: (context, index) {
            final item = c.items[index];
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: item.type == 'title_gen'
                              ? AppColors.mainColor.withAlpha(26)
                              : AppColors.color_EAEBEF,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          item.type == 'title_gen'
                              ? 'title_gen'.tr
                              : 'translate'.tr,
                          style: TextStyle(
                            fontSize: 11,
                            color: item.type == 'title_gen'
                                ? AppColors.mainColor
                                : AppColors.color_666666,
                          ),
                        ),
                      ),
                      const Spacer(),
                      Text(_formatTime(item.createdAt),
                          style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.color_C1C1C1)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(item.sourceText,
                      style: const TextStyle(
                          fontSize: 12, color: AppColors.color_999999),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 4),
                  Text(item.translatedText,
                      style: const TextStyle(
                          fontSize: 13, color: AppColors.color_333333,
                          height: 1.4),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerRight,
                    child: InkWell(
                      onTap: () {
                        Clipboard.setData(
                            ClipboardData(text: item.translatedText));
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('copied'.tr),
                            duration: const Duration(seconds: 1),
                            behavior: SnackBarBehavior.floating,
                            width: 120,
                          ),
                        );
                      },
                      child: Text('copy'.tr,
                          style: const TextStyle(
                              fontSize: 12, color: AppColors.mainColor)),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      }),
    );
  }
}
