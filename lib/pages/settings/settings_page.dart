import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../utils/colors.dart';
import '../../utils/constants.dart';
import 'settings_controller.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = Get.find<SettingsController>();

    return Scaffold(
      backgroundColor: AppColors.mainBgColor,
      appBar: AppBar(
        title: Text('settings'.tr),
        backgroundColor: AppColors.white,
        foregroundColor: AppColors.color_333333,
        elevation: 0,
        actions: [
          TextButton(
            onPressed: () async {
              await c.save();
              Get.back();
            },
            child: Text(
              'save'.tr,
              style: TextStyle(color: AppColors.mainColor),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildApiSection(c),
            const SizedBox(height: 24),
            _buildPreferencesSection(c),
            const SizedBox(height: 24),
            _buildAboutSection(),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.bold,
          color: AppColors.color_333333,
        ),
      ),
    );
  }

  Widget _buildApiSection(SettingsController c) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionTitle('api_settings'.tr),
          const SizedBox(height: 12),

          // 提供商
          Text('provider'.tr,
              style: const TextStyle(fontSize: 14, color: AppColors.color_666666)),
          const SizedBox(height: 8),
          Obx(() => DropdownButtonFormField<ApiProviderType>(
                value: c.selectedProvider.value,
                decoration: InputDecoration(
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8)),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                ),
                items: ApiProviderType.values.map((type) {
                  return DropdownMenuItem(value: type, child: Text(type.label));
                }).toList(),
                onChanged: c.onProviderChanged,
              )),
          const SizedBox(height: 16),

          // API Key
          Text('api_key'.tr,
              style: const TextStyle(fontSize: 14, color: AppColors.color_666666)),
          const SizedBox(height: 8),
          TextField(
            controller: c.apiKeyController,
            obscureText: true,
            decoration: InputDecoration(
              hintText: 'sk-...',
              border:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            ),
          ),
          const SizedBox(height: 16),

          // 自定义 URL
          Obx(() {
            if (c.selectedProvider.value != ApiProviderType.custom) {
              return const SizedBox.shrink();
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('api_url'.tr,
                    style: const TextStyle(
                        fontSize: 14, color: AppColors.color_666666)),
                const SizedBox(height: 8),
                TextField(
                  controller: c.apiUrlController,
                  decoration: InputDecoration(
                    hintText: 'https://...',
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8)),
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                  ),
                ),
                const SizedBox(height: 16),
              ],
            );
          }),

          // 模型
          Text('model'.tr,
              style: const TextStyle(fontSize: 14, color: AppColors.color_666666)),
          const SizedBox(height: 8),
          TextField(
            controller: c.modelController,
            decoration: InputDecoration(
              hintText: 'gpt-4o-mini',
              border:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            ),
          ),
          const SizedBox(height: 16),

          // 测试连接
          Row(
            children: [
              Obx(() => ElevatedButton(
                    onPressed: c.isTesting.value ? null : c.testConnection,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.mainColor,
                      foregroundColor: AppColors.white,
                    ),
                    child: Text(c.isTesting.value
                        ? 'testing'.tr
                        : 'test_connection'.tr),
                  )),
              const SizedBox(width: 12),
              Obx(() {
                if (c.testResult.value == null) {
                  return const SizedBox.shrink();
                }
                final isOk = c.testResult.value == 'connection_ok'.tr;
                return Text(
                  c.testResult.value ?? '',
                  style: TextStyle(
                    color: isOk ? Colors.green : Colors.red,
                    fontSize: 14,
                  ),
                );
              }),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPreferencesSection(SettingsController c) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionTitle('preferences'.tr),
          Obx(() => SwitchListTile(
                title: Text('auto_launch'.tr,
                    style: const TextStyle(fontSize: 14, color: AppColors.color_333333)),
                value: c.isAutoLaunch.value,
                onChanged: (v) => c.isAutoLaunch.value = v,
                activeColor: AppColors.mainColor,
                contentPadding: EdgeInsets.zero,
              )),
          Obx(() => SwitchListTile(
                title: Text('always_on_top'.tr,
                    style: const TextStyle(fontSize: 14, color: AppColors.color_333333)),
                value: c.isAlwaysOnTop.value,
                onChanged: (v) => c.setAlwaysOnTop(v),
                activeColor: AppColors.mainColor,
                contentPadding: EdgeInsets.zero,
              )),
          Obx(() {
            return ListTile(
              title: Text('theme'.tr,
                  style: const TextStyle(fontSize: 14, color: AppColors.color_333333)),
              trailing: SegmentedButton<String>(
                segments: [
                  ButtonSegment(value: 'light', label: Text('theme_light'.tr)),
                  ButtonSegment(value: 'dark', label: Text('theme_dark'.tr)),
                ],
                selected: {c.themeMode.value},
                onSelectionChanged: (v) => c.themeMode.value = v.first,
              ),
              contentPadding: EdgeInsets.zero,
            );
          }),
        ],
      ),
    );
  }

  Widget _buildAboutSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionTitle('about'.tr),
          ListTile(
            title: Text('version'.tr,
                style: const TextStyle(fontSize: 14, color: AppColors.color_666666)),
            trailing: const Text('v1.0.0',
                style: TextStyle(fontSize: 14, color: AppColors.color_999999)),
            contentPadding: EdgeInsets.zero,
          ),
        ],
      ),
    );
  }
}
