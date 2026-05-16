import 'package:get/get.dart';

import '../log/log_manager.dart';

/// 触发决策结果
enum TriggerDecision {
  /// 允许触发翻译
  allow,
  /// 太短，跳过
  tooShort,
  /// 用户在复制
  userCopying,
  /// 重复选中
  duplicate,
  /// 延时未到
  pending,
}

class AntiFalseTrigger extends GetxService {
  static AntiFalseTrigger get to => Get.find();

  /// 最近一次成功翻译的文本+时间戳，用于去重
  String? _lastText;
  DateTime? _lastTime;

  /// 选中开始的计时器（150ms 等待期）
  DateTime? _selectionStartTime;

  /// 复制快捷键是否在等待期内被按下
  bool _copyDetected = false;

  // ── 配置 ──

  static const int minCharCount = 3;
  static const int waitMs1 = 150; // 第一阶段等待
  static const int waitMs2 = 150; // 第二阶段等待
  static const int dedupWindowMs = 2000;
  static const int maxTextLength = 5000;

  // ── 公开 API ──

  /// 收到选中事件时调用。返回是否应该触发翻译。
  TriggerDecision onSelection(String text) {
    // 1. 截断过长的文本
    final t = text.length > maxTextLength ? text.substring(0, maxTextLength) : text;

    // 2. 长度检查: < 3 字符不触发
    if (t.trim().length < minCharCount) {
      LogManager.debug('AntiFalseTrigger: too short (${t.trim().length} chars)');
      return TriggerDecision.tooShort;
    }

    // 3. 去重: 2秒内相同文本不重复触发
    if (_lastText == t && _lastTime != null) {
      final elapsed = DateTime.now().difference(_lastTime!);
      if (elapsed.inMilliseconds < dedupWindowMs) {
        LogManager.debug('AntiFalseTrigger: duplicate within ${elapsed.inMilliseconds}ms');
        return TriggerDecision.duplicate;
      }
    }

    // 4. 复制检测: 如果短时间内置了等待期标志,后续由 checkFinalDecision 处理
    //    这里先记录选中开始时间
    _selectionStartTime = DateTime.now();
    _copyDetected = false;

    return TriggerDecision.allow;
  }

  /// 当检测到用户按了复制快捷键时调用
  void onCopyPressed() {
    if (_selectionStartTime != null) {
      final elapsed = DateTime.now().difference(_selectionStartTime!);
      if (elapsed.inMilliseconds < waitMs1) {
        _copyDetected = true;
        LogManager.debug('AntiFalseTrigger: copy detected within wait window');
      }
    }
  }

  /// 在 waitMs1 之后调用，检查是否可以最终触发
  TriggerDecision checkFinal() {
    if (_copyDetected) {
      _copyDetected = false;
      return TriggerDecision.userCopying;
    }
    return TriggerDecision.allow;
  }

  /// 标记一次成功翻译（用于去重）
  void markTranslated(String text) {
    _lastText = text;
    _lastTime = DateTime.now();
    _selectionStartTime = null;
    _copyDetected = false;
  }

  /// 重置状态（取消选中）
  void reset() {
    _selectionStartTime = null;
    _copyDetected = false;
  }

  /// 检查是否是可编辑的输入区域（由原生插件侧判断并回调）
  /// 这里提供一个静态判断方法，供调用方标记
  static bool isEditableContext(bool isFromInputField) {
    return isFromInputField;
  }
}
