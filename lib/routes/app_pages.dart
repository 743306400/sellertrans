import 'package:get/get.dart';

import '../pages/main_hidden/main_hidden_binding.dart';
import '../pages/main_hidden/main_hidden_page.dart';
import '../pages/popup/popup_binding.dart';
import '../pages/popup/popup_page.dart';
import '../pages/settings/settings_binding.dart';
import '../pages/settings/settings_page.dart';
import '../pages/history/history_binding.dart';
import '../pages/history/history_page.dart';
import '../pages/term_manager/term_manager_binding.dart';
import '../pages/term_manager/term_manager_page.dart';
import '../pages/title_gen/title_gen_binding.dart';
import '../pages/title_gen/title_gen_page.dart';
import 'app_routes.dart';

class AppPages {
  static final routes = [
    GetPage(
      name: AppRoutes.PAGE_MAIN,
      page: () => const MainHiddenPage(),
      binding: MainHiddenBinding(),
    ),
    GetPage(
      name: AppRoutes.PAGE_POPUP,
      page: () => const PopupPage(),
      binding: PopupBinding(),
    ),
    GetPage(
      name: AppRoutes.PAGE_SETTINGS,
      page: () => const SettingsPage(),
      binding: SettingsBinding(),
    ),
    GetPage(
      name: AppRoutes.PAGE_TITLE_GEN,
      page: () => const TitleGenPage(),
      binding: TitleGenBinding(),
    ),
    GetPage(
      name: AppRoutes.PAGE_TERM_MANAGER,
      page: () => const TermManagerPage(),
      binding: TermManagerBinding(),
    ),
    GetPage(
      name: AppRoutes.PAGE_HISTORY,
      page: () => const HistoryPage(),
      binding: HistoryBinding(),
    ),
  ];
}
