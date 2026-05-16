import 'dart:ui';

import 'package:get/get.dart';

import 'en_us.dart';
import 'zh_cn.dart';

class TranslationService extends Translations {
  static Locale? getLocale() {
    return Get.deviceLocale ?? const Locale('zh', 'CN');
  }

  @override
  Map<String, Map<String, String>> get keys => {
        'zh_CN': zhCN,
        'en_US': enUS,
      };

  void changeLocale({required Locale locale}) {
    Get.updateLocale(locale);
  }
}
