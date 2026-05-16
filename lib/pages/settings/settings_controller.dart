import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:window_manager/window_manager.dart';

import '../../services/database_service.dart';
import '../../utils/constants.dart';

class SettingsController extends GetxController {
  final db = DatabaseService.to.db;

  var selectedProvider = ApiProviderType.deepseek.obs;
  var apiKeyController = TextEditingController();
  var apiUrlController = TextEditingController();
  var modelController = TextEditingController();

  var isAutoLaunch = false.obs;
  var isAlwaysOnTop = false.obs;
  var themeMode = 'light'.obs;
  var isTesting = false.obs;
  var testResult = Rxn<String>();

  @override
  void onInit() {
    _loadSettings();
    super.onInit();
  }

  Future<void> _loadSettings() async {
    final rows = await db.query('settings');
    final map = {for (final r in rows) r['key'] as String: r['value'] as String};

    final providerName = map['api_provider'] ?? 'deepseek';
    if (providerName == 'custom') {
      selectedProvider.value = ApiProviderType.custom;
      apiUrlController.text = map['api_url'] ?? '';
    } else {
      try {
        selectedProvider.value =
            ApiProviderType.values.firstWhere((e) => e.name == providerName);
      } catch (_) {
        selectedProvider.value = ApiProviderType.deepseek;
      }
    }

    apiKeyController.text = map['api_key'] ?? '';
    modelController.text =
        map['api_model'] ?? selectedProvider.value.defaultModel;
    isAutoLaunch.value = map['auto_launch'] == 'true';
    isAlwaysOnTop.value = map['always_on_top'] == 'true';
    themeMode.value = map['theme'] ?? 'light';
  }

  void onProviderChanged(ApiProviderType? type) {
    if (type == null) return;
    selectedProvider.value = type;
    if (type != ApiProviderType.custom) {
      apiUrlController.text = type.defaultUrl;
      modelController.text = type.defaultModel;
    }
  }

  Future<void> save() async {
    final values = {
      'api_provider': selectedProvider.value.name,
      'api_key': apiKeyController.text.trim(),
      'api_url': apiUrlController.text.trim(),
      'api_model': modelController.text.trim(),
      'auto_launch': isAutoLaunch.value.toString(),
      'always_on_top': isAlwaysOnTop.value.toString(),
      'theme': themeMode.value,
    };

    for (final entry in values.entries) {
      await db.rawInsert(
        'INSERT OR REPLACE INTO settings (key, value) VALUES (?, ?)',
        [entry.key, entry.value],
      );
    }
  }

  Future<void> setAlwaysOnTop(bool v) async {
    isAlwaysOnTop.value = v;
    await windowManager.setAlwaysOnTop(v);
  }

  Future<void> testConnection() async {
    isTesting.value = true;
    testResult.value = null;

    final url = selectedProvider.value == ApiProviderType.custom
        ? apiUrlController.text.trim()
        : selectedProvider.value.defaultUrl;
    final key = apiKeyController.text.trim();

    if (key.isEmpty) {
      testResult.value = 'error_invalid_key'.tr;
      isTesting.value = false;
      return;
    }

    try {
      final dio = Dio(BaseOptions(
        baseUrl: url,
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 10),
        headers: {
          'Authorization': 'Bearer $key',
          'Content-Type': 'application/json',
        },
      ));

      final response = await dio.post('', data: {
        'model': modelController.text.trim().isEmpty
            ? selectedProvider.value.defaultModel
            : modelController.text.trim(),
        'messages': [
          {'role': 'user', 'content': 'hi'},
        ],
        'max_tokens': 5,
      });

      if (response.statusCode == 200) {
        testResult.value = 'connection_ok'.tr;
      } else {
        testResult.value = 'error_api'.tr;
      }
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) {
        testResult.value = 'error_invalid_key'.tr;
      } else {
        testResult.value = 'error_network'.tr;
      }
    } catch (e) {
      testResult.value = 'error_api'.tr;
    } finally {
      isTesting.value = false;
    }
  }

  @override
  void onClose() {
    apiKeyController.dispose();
    apiUrlController.dispose();
    modelController.dispose();
    super.onClose();
  }
}
