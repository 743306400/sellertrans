import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../utils/colors.dart';
import '../../utils/constants.dart';
import 'title_gen_controller.dart';

class TitleGenPage extends StatelessWidget {
  const TitleGenPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = Get.find<TitleGenController>();

    return Scaffold(
      backgroundColor: AppColors.mainBgColor,
      appBar: AppBar(
        title: Text('title_gen'.tr),
        backgroundColor: AppColors.white,
        foregroundColor: AppColors.color_333333,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildInputSection(c),
            const SizedBox(height: 16),
            _buildOptionsSection(c),
            const SizedBox(height: 16),
            _buildGenerateButton(c),
            const SizedBox(height: 16),
            _buildResults(c),
          ],
        ),
      ),
    );
  }

  Widget _buildInputSection(TitleGenController c) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('商品描述',
              style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.color_333333)),
          const SizedBox(height: 8),
          TextField(
            controller: c.descriptionController,
            maxLines: 5,
            decoration: InputDecoration(
              hintText: 'please_input_text'.tr,
              border:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
              contentPadding: const EdgeInsets.all(12),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOptionsSection(TitleGenController c) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('目标平台',
              style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.color_333333)),
          const SizedBox(height: 8),
          Obx(() => SegmentedButton<PlatformType>(
                segments: PlatformType.values
                    .map((p) => ButtonSegment(
                          value: p,
                          label: Text(p.label, style: const TextStyle(fontSize: 12)),
                        ))
                    .toList(),
                selected: {c.selectedPlatform.value},
                onSelectionChanged: (v) =>
                    c.selectedPlatform.value = v.first,
              )),
          const SizedBox(height: 16),
          const Text('目标市场',
              style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.color_333333)),
          const SizedBox(height: 8),
          Obx(() => DropdownButtonFormField<MarketType>(
                value: c.selectedMarket.value,
                decoration: InputDecoration(
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8)),
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                ),
                items: MarketType.values.map((m) {
                  return DropdownMenuItem(value: m, child: Text(m.label));
                }).toList(),
                onChanged: (v) {
                  if (v != null) c.selectedMarket.value = v;
                },
              )),
          const SizedBox(height: 16),
          const Text('风格偏好',
              style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.color_333333)),
          const SizedBox(height: 8),
          Obx(() => SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: '正式', label: Text('正式')),
                  ButtonSegment(value: '活泼', label: Text('活泼')),
                  ButtonSegment(value: '促销', label: Text('促销')),
                ],
                selected: {c.selectedStyle.value},
                onSelectionChanged: (v) =>
                    c.selectedStyle.value = v.first,
              )),
        ],
      ),
    );
  }

  Widget _buildGenerateButton(TitleGenController c) {
    return Obx(() => ElevatedButton.icon(
          onPressed: c.isGenerating.value ? null : c.generate,
          icon: c.isGenerating.value
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: AppColors.white),
                )
              : const Icon(Icons.auto_awesome),
          label: Text(
              c.isGenerating.value ? 'generating_title'.tr : 'generate_title'.tr),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.mainColor,
            foregroundColor: AppColors.white,
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8)),
          ),
        ));
  }

  Widget _buildResults(TitleGenController c) {
    return Obx(() {
      if (c.errorMessage.value != null) {
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            c.errorMessage.value!,
            style: const TextStyle(color: AppColors.mainColor),
          ),
        );
      }

      if (c.result.value == null) {
        return const SizedBox.shrink();
      }

      final r = c.result.value!;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildTitleCard('plan_a'.tr, r.planA),
          const SizedBox(height: 12),
          _buildTitleCard('plan_b'.tr, r.planB),
          const SizedBox(height: 12),
          _buildTitleCard('plan_c'.tr, r.planC),
          const SizedBox(height: 12),
          _buildBulletPointsCard(r.bulletPoints),
        ],
      );
    });
  }

  Widget _buildTitleCard(String label, String text) {
    if (text.isEmpty) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(label,
                  style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.mainColor)),
              const Spacer(),
              InkWell(
                  onTap: () => Clipboard.setData(ClipboardData(text: text)),
                  child: const Icon(Icons.copy, size: 16, color: AppColors.color_999999)),
            ],
          ),
          const SizedBox(height: 8),
          Text(text,
              style: const TextStyle(
                  fontSize: 14, color: AppColors.color_333333, height: 1.5)),
        ],
      ),
    );
  }

  Widget _buildBulletPointsCard(List<String> points) {
    if (points.isEmpty) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('bullet_points'.tr,
              style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.mainColor)),
          const SizedBox(height: 8),
          ...points.map((p) => Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(p,
                    style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.color_333333,
                        height: 1.5)),
              )),
        ],
      ),
    );
  }
}
