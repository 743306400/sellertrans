import 'dart:async';

import 'package:flutter/services.dart';

/// 原生文字选中插件
///
/// macOS: AXUIElement API 获取选中文字
/// Windows: UI Automation API 获取选中文字
class TextSelection {
  static const MethodChannel _channel = MethodChannel('sellertrans/text_selection');

  /// 事件流: 每当检测到文字选中时推送选中的文本
  static const EventChannel _eventChannel =
      EventChannel('sellertrans/text_selection/events');

  /// 启动监听。返回事件流，每当选中文文字时触发。
  static Stream<String> startListening() {
    _channel.invokeMethod('startListening');
    return _eventChannel.receiveBroadcastStream().cast<String>();
  }

  /// 停止监听
  static Future<void> stopListening() async {
    await _channel.invokeMethod('stopListening');
  }

  /// 获取当前选中的文字（一次性调用）
  static Future<String?> getSelectedText() async {
    try {
      final text = await _channel.invokeMethod<String>('getSelectedText');
      return text;
    } catch (e) {
      return null;
    }
  }

  /// 检查辅助功能权限是否已授予 (macOS)
  static Future<bool> hasAccessibilityPermission() async {
    try {
      final result = await _channel.invokeMethod<bool>('hasAccessibilityPermission');
      return result ?? false;
    } catch (e) {
      return false;
    }
  }

  /// 请求辅助功能权限 (macOS)
  static Future<void> requestAccessibilityPermission() async {
    await _channel.invokeMethod('requestAccessibilityPermission');
  }

  /// 弹窗显示前调用：记录当前前台应用，以便后续归还焦点
  static void preparePopupShow() {
    _channel.invokeMethod('preparePopupShow');
  }
}
