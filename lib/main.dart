import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:window_manager/window_manager.dart';

import 'lang/translation_service.dart';
import 'main_service.dart';
import 'routes/app_pages.dart';
import 'routes/app_routes.dart';
import 'services/anti_false_trigger.dart';
import 'services/database_service.dart';
import 'services/history_service.dart';
import 'services/term_engine.dart';
import 'services/title_gen_service.dart';
import 'services/translate_service.dart';
import 'utils/colors.dart';
import 'utils/config.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (Platform.isMacOS || Platform.isWindows) {
    await windowManager.ensureInitialized();

    // 调试：先不隐藏窗口，确认 app 能正常启动
    await windowManager.setSize(const Size(400, 600));
    await windowManager.setTitle(AppConfig.appName);
    await windowManager.show();
  }

  await initServices();

  // 应用窗口置顶设置
  _applyAlwaysOnTop();

  runApp(
    ScreenUtilInit(
      designSize: const Size(1280, 800),
      minTextAdapt: true,
      builder: (context, child) {
        return GetMaterialApp(
          title: AppConfig.appName,
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            colorScheme: ColorScheme.fromSeed(seedColor: AppColors.mainColor),
          ),
          translations: TranslationService(),
          locale: TranslationService.getLocale(),
          fallbackLocale: const Locale('zh', 'CN'),
          initialRoute: AppRoutes.PAGE_MAIN,
          getPages: AppPages.routes,
        );
      },
    ),
  );
}

Future<void> initServices() async {
  await Get.putAsync(() async => MainService());

  // DatabaseService 需要显式 await init() 完成，因为 onInit 不 await 异步操作
  final dbService = DatabaseService();
  await dbService.init();
  Get.put(dbService);

  final hasBuiltin = await dbService.hasBuiltinTerms();
  if (!hasBuiltin) {
    final jsonStr =
        await rootBundle.loadString('assets/data/builtin_terms.json');
    final terms =
        (jsonDecode(jsonStr) as List).cast<Map<String, dynamic>>();
    await dbService.importBuiltinTerms(terms);
  }

  await Get.putAsync(() async => TermEngine());
  await Get.putAsync(() async => HistoryService());
  await Get.putAsync(() async => TranslateService());
  await Get.putAsync(() async => TitleGenService());
  await Get.putAsync(() async => AntiFalseTrigger());
}

Future<void> _applyAlwaysOnTop() async {
  try {
    final db = DatabaseService.to.db;
    final rows = await db.query('settings',
        where: 'key = ?',
        whereArgs: ['always_on_top']);
    if (rows.isNotEmpty && rows.first['value'] == 'true') {
      await windowManager.setAlwaysOnTop(true);
    }
  } catch (_) {}
}
