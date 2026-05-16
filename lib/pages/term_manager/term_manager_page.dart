import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../model/term_entity.dart';
import '../../utils/colors.dart';
import 'term_manager_controller.dart';

class TermManagerPage extends StatelessWidget {
  const TermManagerPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = Get.find<TermManagerController>();

    return Scaffold(
      backgroundColor: AppColors.mainBgColor,
      appBar: AppBar(
        title: Text('term_manager'.tr),
        backgroundColor: AppColors.white,
        foregroundColor: AppColors.color_333333,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: c.startAdd,
            tooltip: 'add_term'.tr,
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              onChanged: c.onSearch,
              decoration: InputDecoration(
                hintText: 'search_terms'.tr,
                prefixIcon:
                    const Icon(Icons.search, size: 20, color: AppColors.color_999999),
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                filled: true,
                fillColor: AppColors.white,
              ),
            ),
          ),
          Expanded(
            child: Obx(() => ListView(
                  children: [
                    _buildSection(
                      'builtin_terms'.tr,
                      '${c.filteredBuiltinTerms.length}',
                      c.filteredBuiltinTerms,
                      c,
                      isBuiltin: true,
                    ),
                    _buildSection(
                      'my_terms'.tr,
                      '${c.filteredUserTerms.length}',
                      c.filteredUserTerms,
                      c,
                      isBuiltin: false,
                    ),
                  ],
                )),
          ),
        ],
      ),
    );
  }

  Widget _buildSection(String title, String count, List<Term> terms,
      TermManagerController c,
      {required bool isBuiltin}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Text('$title ($count)',
              style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.color_333333)),
        ),
        if (terms.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text('no_match'.tr,
                style: const TextStyle(
                    fontSize: 13, color: AppColors.color_999999)),
          )
        else
          ...terms.take(50).map((term) => Container(
                margin:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${term.sourceText} → ${term.targetText}',
                            style: const TextStyle(
                                fontSize: 14, color: AppColors.color_333333),
                          ),
                          if (term.category != null && term.category!.isNotEmpty)
                            Text(term.category!,
                                style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.color_999999)),
                        ],
                      ),
                    ),
                    if (!isBuiltin) ...[
                      IconButton(
                        icon: Icon(
                          term.isEnabled
                              ? Icons.toggle_on
                              : Icons.toggle_off,
                          color: term.isEnabled
                              ? AppColors.mainColor
                              : AppColors.color_C1C1C1,
                          size: 24,
                        ),
                        onPressed: () => c.toggleTerm(term),
                      ),
                      IconButton(
                        icon: const Icon(Icons.edit,
                            size: 18, color: AppColors.color_666666),
                        onPressed: () => c.startEdit(term),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete,
                            size: 18, color: AppColors.mainColor),
                        onPressed: () => c.deleteTerm(term),
                      ),
                    ],
                  ],
                ),
              )),
        const SizedBox(height: 12),
      ],
    );
  }
}
