import 'dart:async';

import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../model/term_entity.dart';
import '../../routes/app_routes.dart';
import '../../services/translate_service.dart';
import '../../utils/config.dart';

class PopupController extends GetxController {
  var sourceText = ''.obs;
  var translatedText = ''.obs;
  var matchedTerms = RxList<TermMatch>([]);
  var isLoading = true.obs;
  var errorMessage = Rxn<String>();
  Timer? _autoCloseTimer;

  @override
  void onInit() {
    _initFromArgs();
    super.onInit();
  }

  void _initFromArgs() {
    final args = Get.arguments;
    if (args is Map<String, dynamic>) {
      sourceText.value = args['text'] as String? ?? '';
    }
    if (sourceText.value.isNotEmpty) {
      _translate();
    }
  }

  Future<void> _translate() async {
    isLoading.value = true;
    errorMessage.value = null;

    try {
      final svc = TranslateService.to;
      final fromLang = svc.detectLanguage(sourceText.value);
      final toLang = fromLang == 'zh' ? 'en' : 'zh';
      final result = await svc.translate(
        text: sourceText.value,
        fromLang: fromLang,
        toLang: toLang,
      );
      translatedText.value = result.translatedText;
      matchedTerms.assignAll(result.matchedTerms.map((t) => TermMatch(
            term: t,
            placeholder: '',
          )));
      _resetAutoClose();
    } catch (e) {
      errorMessage.value = e.toString();
    } finally {
      isLoading.value = false;
    }
  }

  void setText(String text) {
    sourceText.value = text;
    _translate();
  }

  Future<void> retranslate() async {
    await _translate();
  }

  void toTitleGen() {
    Get.toNamed(AppRoutes.PAGE_TITLE_GEN,
        arguments: {'sourceText': sourceText.value});
  }

  Future<void> copyResult() async {
    await Clipboard.setData(ClipboardData(text: translatedText.value));
    _resetAutoClose();
  }

  void _resetAutoClose() {
    _autoCloseTimer?.cancel();
    _autoCloseTimer = Timer(
      Duration(seconds: AppConfig.popupAutoCloseSeconds),
      _closePopup,
    );
  }

  void _closePopup() {
    // 通过 window_manager 关闭子窗口
    Get.back();
  }

  @override
  void onClose() {
    _autoCloseTimer?.cancel();
    super.onClose();
  }
}

class TermMatch {
  final Term term;
  final String placeholder;

  TermMatch({required this.term, this.placeholder = ''});
}
