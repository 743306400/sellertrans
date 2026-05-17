import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../routes/app_routes.dart';
import '../../utils/colors.dart';
import 'main_hidden_controller.dart';

class MainHiddenPage extends StatelessWidget {
  const MainHiddenPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = Get.find<MainHiddenController>();

    return Scaffold(
      backgroundColor: AppColors.mainBgColor,
      appBar: AppBar(
        title: Text('app_name'.tr),
        backgroundColor: AppColors.white,
        foregroundColor: AppColors.color_333333,
        elevation: 0,
      ),
      body: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            // 状态卡片
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                children: [
                  Text(
                    'select_text_to_translate'.tr,
                    style: const TextStyle(
                      fontSize: 13, color: AppColors.color_666666,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'feature_desc'.tr,
                    style: const TextStyle(
                      fontSize: 11, color: AppColors.color_999999,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Obx(() => Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        c.hasAccessibilityPermission.value ? Icons.check_circle : Icons.warning_amber,
                        size: 12,
                        color: c.hasAccessibilityPermission.value ? Colors.green : Colors.orange,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        c.hasAccessibilityPermission.value ? 'accessibility_granted'.tr : 'accessibility_needed'.tr,
                        style: TextStyle(fontSize: 11,
                          color: c.hasAccessibilityPermission.value ? Colors.green : Colors.orange),
                      ),
                      if (!c.hasAccessibilityPermission.value)
                        TextButton(
                          onPressed: c.requestPermission,
                          child: const Text('授权', style: TextStyle(fontSize: 11)),
                        ),
                    ],
                  )),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // 功能入口
            Expanded(
              child: Row(
                children: [
                  Expanded(child: _buildCard(
                    icon: Icons.auto_awesome, title: 'title_gen'.tr,
                    subtitle: 'title_gen_subtitle'.tr,
                    onTap: () => c.showFeature(AppRoutes.PAGE_TITLE_GEN),
                  )),
                  const SizedBox(width: 8),
                  Expanded(child: _buildCard(
                    icon: Icons.bookmark, title: 'term_manager'.tr,
                    subtitle: 'term_manager_subtitle'.tr,
                    onTap: () => c.showFeature(AppRoutes.PAGE_TERM_MANAGER),
                  )),
                  const SizedBox(width: 8),
                  Expanded(child: _buildCard(
                    icon: Icons.history, title: 'history'.tr,
                    subtitle: 'history_subtitle'.tr,
                    onTap: () => c.showFeature(AppRoutes.PAGE_HISTORY),
                  )),
                  const SizedBox(width: 8),
                  Expanded(child: _buildCard(
                    icon: Icons.settings, title: 'settings'.tr,
                    subtitle: 'settings_subtitle'.tr,
                    onTap: () => c.showFeature(AppRoutes.PAGE_SETTINGS),
                  )),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 28, color: AppColors.mainColor),
            const SizedBox(height: 8),
            Text(
              title,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.color_333333,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.color_999999,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
