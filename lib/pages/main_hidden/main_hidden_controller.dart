import 'dart:async';
import 'dart:ui' as ui;

import 'package:get/get.dart';
import 'package:system_tray/system_tray.dart';
import 'package:text_selection/text_selection.dart';
import 'package:window_manager/window_manager.dart';

import '../../main_service.dart';
import '../../routes/app_routes.dart';
import '../../services/anti_false_trigger.dart';
import '../../utils/config.dart';

class MainHiddenController extends GetxController {
  var mainService = Get.find<MainService>();
  final SystemTray _systemTray = SystemTray();
  Timer? _debounceTimer;
  StreamSubscription<String>? _selectionSub;

  var hasAccessibilityPermission = false.obs;

  @override
  void onInit() {
    _initSystemTray();
    _checkAndStart();
    super.onInit();
  }

  Future<void> _checkAndStart() async {
    hasAccessibilityPermission.value = await TextSelection.hasAccessibilityPermission();
    if (!hasAccessibilityPermission.value) {
      await TextSelection.requestAccessibilityPermission();
    }
    _startSelectionListener();
  }

  Future<void> requestPermission() async {
    await TextSelection.requestAccessibilityPermission();
    // 权限状态在下次检查时更新
    await Future.delayed(const Duration(seconds: 1));
    hasAccessibilityPermission.value = await TextSelection.hasAccessibilityPermission();
    if (hasAccessibilityPermission.value) {
      _startSelectionListener();
    }
  }

  // ── 系统托盘 ──

  Future<void> _initSystemTray() async {
    await _systemTray.initSystemTray(
      title: AppConfig.appName,
      iconPath: '',
    );

    final menu = Menu();
    await menu.buildFrom([
      MenuItemLabel(label: 'translate'.tr, onClicked: (menuItem) {
        _showWindow('/popup');
      }),
      MenuItemLabel(label: 'settings'.tr, onClicked: (menuItem) {
        _showWindow(AppRoutes.PAGE_SETTINGS);
      }),
      MenuItemLabel(label: 'term_manager'.tr, onClicked: (menuItem) {
        _showWindow(AppRoutes.PAGE_TERM_MANAGER);
      }),
      MenuItemLabel(label: 'history'.tr, onClicked: (menuItem) {
        _showWindow(AppRoutes.PAGE_HISTORY);
      }),
      MenuSeparator(),
      MenuItemLabel(label: 'exit'.tr, onClicked: (menuItem) {
        _systemTray.destroy();
        windowManager.destroy();
      }),
    ]);

    await _systemTray.setContextMenu(menu);
  }

  // ── 窗口控制 ──

  Future<void> showFeature(String route) async {
    await _showWindow(route, size: const ui.Size(580, 700));
  }

  Future<void> _showWindow(String route, {ui.Size? size}) async {
    final targetSize = size ?? (route == '/popup'
        ? const ui.Size(380, 320)
        : const ui.Size(580, 700));
    await windowManager.setSize(targetSize);
    await windowManager.setTitle(AppConfig.appName);
    await windowManager.center();
    await windowManager.show();
    Get.toNamed(route);
  }

  // ── 选中文字监听 ──

  void _startSelectionListener() {
    try {
      print('[MainHidden] Starting text selection listener...');
      _selectionSub = TextSelection.startListening().listen(
        _onTextSelected,
        onError: (e) {
          print('[MainHidden] Selection listener error: $e');
        },
      );
      print('[MainHidden] Text selection listener started');
    } catch (e) {
      print('[MainHidden] Failed to start selection listener: $e');
    }
  }

  void _onTextSelected(String text) {
    print('[MainHidden] Text selected: "${text.substring(0, text.length > 50 ? 50 : text.length)}..." (${text.length} chars)');
    final decision = AntiFalseTrigger.to.onSelection(text);
    print('[MainHidden] Decision: $decision');

    if (decision == TriggerDecision.tooShort ||
        decision == TriggerDecision.duplicate ||
        decision == TriggerDecision.userCopying) {
      return;
    }

    // allow 或 pending 都进入 debounce 等待
    _debounceTimer?.cancel();
    _debounceTimer = Timer(
      const Duration(milliseconds: AntiFalseTrigger.waitMs1 + AntiFalseTrigger.waitMs2),
      () {
        final finalDecision = AntiFalseTrigger.to.checkFinal();
        if (finalDecision == TriggerDecision.allow) {
          _triggerPopup(text);
        }
      },
    );
  }

  void _triggerPopup(String text) {
    AntiFalseTrigger.to.markTranslated(text);
    _showPopupWindow(text);
  }

  Future<void> _showPopupWindow(String text) async {
    await windowManager.setSize(const ui.Size(380, 320));
    await windowManager.setTitle(AppConfig.appName);
    await windowManager.center();
    await windowManager.show();

    if (Get.currentRoute == AppRoutes.PAGE_POPUP) {
      Get.back();
    }
    Get.toNamed(AppRoutes.PAGE_POPUP, arguments: {'text': text});
  }

  // ── 清理 ──

  @override
  void onClose() {
    _debounceTimer?.cancel();
    _selectionSub?.cancel();
    _systemTray.destroy();
    super.onClose();
  }
}
