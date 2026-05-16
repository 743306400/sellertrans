import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../model/term_entity.dart';
import '../../services/term_engine.dart';

class TermManagerController extends GetxController {
  final engine = TermEngine.to;

  var searchController = TextEditingController();
  var searchKeyword = ''.obs;
  var editingTerm = Rxn<Term>();
  var addSourceController = TextEditingController();
  var addTargetController = TextEditingController();
  var addCategoryController = TextEditingController();

  List<Term> get builtinTerms =>
      engine.allTerms.where((t) => t.source == 'builtin').toList();

  /// 搜索后的术语列表
  List<Term> get filteredBuiltinTerms {
    final all = builtinTerms;
    if (searchKeyword.value.isEmpty) return all;
    final kw = searchKeyword.value.toLowerCase();
    return all.where((t) =>
        t.sourceText.toLowerCase().contains(kw) ||
        t.targetText.toLowerCase().contains(kw)).toList();
  }

  List<Term> get filteredUserTerms {
    final all = engine.userTerms;
    if (searchKeyword.value.isEmpty) return all;
    final kw = searchKeyword.value.toLowerCase();
    return all.where((t) =>
        t.sourceText.toLowerCase().contains(kw) ||
        t.targetText.toLowerCase().contains(kw)).toList();
  }

  void onSearch(String value) {
    searchKeyword.value = value;
  }

  // ── CRUD ──

  void startAdd() {
    addSourceController.clear();
    addTargetController.clear();
    addCategoryController.clear();
    editingTerm.value = null;
    _showTermDialog(isEdit: false);
  }

  void startEdit(Term term) {
    addSourceController.text = term.sourceText;
    addTargetController.text = term.targetText;
    addCategoryController.text = term.category ?? '';
    editingTerm.value = term;
    _showTermDialog(isEdit: true);
  }

  void _showTermDialog({required bool isEdit}) {
    Get.dialog(AlertDialog(
      title: Text(isEdit ? 'edit_term'.tr : 'add_term'.tr),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: addSourceController,
            decoration: InputDecoration(
              labelText: 'source_text'.tr,
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: addTargetController,
            decoration: InputDecoration(
              labelText: 'target_text'.tr,
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: addCategoryController,
            decoration: InputDecoration(
              labelText: 'category'.tr,
              border: const OutlineInputBorder(),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Get.back(),
          child: Text('cancel'.tr),
        ),
        TextButton(
          onPressed: () => _saveTerm(isEdit),
          child: Text('save'.tr),
        ),
      ],
    ));
  }

  Future<void> _saveTerm(bool isEdit) async {
    final source = addSourceController.text.trim();
    final target = addTargetController.text.trim();
    if (source.isEmpty || target.isEmpty) return;

    if (isEdit && editingTerm.value != null) {
      final term = editingTerm.value!;
      term.sourceText = source;
      term.targetText = target;
      term.category = addCategoryController.text.trim();
      await engine.updateTerm(term);
    } else {
      final term = Term(
        sourceText: source,
        targetText: target,
        category: addCategoryController.text.trim(),
      );
      await engine.addTerm(term);
    }
    Get.back();
  }

  Future<void> deleteTerm(Term term) async {
    if (term.id != null) {
      await engine.deleteTerm(term.id!);
    }
  }

  Future<void> toggleTerm(Term term) async {
    term.isEnabled = !term.isEnabled;
    await engine.updateTerm(term);
  }
}
