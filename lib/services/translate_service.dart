import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:get/get.dart';

import '../model/history_entity.dart';
import '../model/translate_result_entity.dart';
import '../net/base_provider.dart';
import '../utils/config.dart';
import '../utils/constants.dart';
import 'database_service.dart';
import 'history_service.dart';
import 'term_engine.dart';

class TranslateService extends GetxService {
  static TranslateService get to => Get.find();

  late final BaseProvider _provider;
  String _currentModel = AppConfig.defaultModel;

  @override
  void onInit() {
    _provider = BaseProvider();
    super.onInit();
  }

  /// 根据用户设置更新 API 配置
  Future<void> refreshConfig() async {
    final db = DatabaseService.to.db;
    final rows = await db.query('settings',
        where: 'key IN (?, ?, ?, ?)',
        whereArgs: ['api_provider', 'api_key', 'api_url', 'api_model']);

    final map = {for (final r in rows) r['key'] as String: r['value'] as String};

    final providerType = map['api_provider'] ?? 'deepseek';
    var apiUrl = map['api_url'] ?? '';
    final apiKey = map['api_key'] ?? '';

    // 如果用户没有自定义 URL，使用预设的
    if (apiUrl.isEmpty) {
      try {
        final type = ApiProviderType.values.firstWhere((e) => e.name == providerType);
        apiUrl = type.defaultUrl;
      } catch (_) {
        apiUrl = 'https://api.deepseek.com/v1/chat/completions';
      }
    }

    // 使用用户配置的模型，否则用默认
    _currentModel = map['api_model'] ?? AppConfig.defaultModel;
    if (_currentModel.isEmpty) {
      _currentModel = AppConfig.defaultModel;
    }

    // 始终设置 baseUrl + apiKey，避免空 URL 导致 400
    _provider.updateConfig(baseUrl: apiUrl, apiKey: apiKey);
  }

  /// 检查 API Key 是否已配置
  Future<bool> hasApiKey() async {
    final db = DatabaseService.to.db;
    final rows = await db.query('settings',
        where: 'key = ?',
        whereArgs: ['api_key']);
    if (rows.isEmpty) return false;
    return (rows.first['value'] as String).isNotEmpty;
  }

  /// 翻译文本（中译英 or 英译中）
  Future<TranslateResult> translate({
    required String text,
    String fromLang = 'auto',
    String toLang = 'en',
  }) async {
    await refreshConfig();

    if (!await hasApiKey()) {
      throw Exception('error_no_api_key'.tr);
    }

    // 1. 术语预处理
    final preResult = TermEngine.to.preprocess(text);

    // 2. 构建 Prompt
    final systemPrompt = _buildTranslatePrompt(fromLang, toLang);
    final userMessage = preResult.text;

    // 3. 调用 API
    final response = await _callApi(systemPrompt, userMessage);

    // 4. 还原术语
    var translated = response is String ? response : '';
    if (preResult.matches.isNotEmpty) {
      translated = TermEngine.to.restore(translated, preResult.matches);
    }

    final result = TranslateResult(
      translatedText: translated.trim(),
      matchedTerms: preResult.matches.map((m) => m.term).toList(),
    );

    // 5. 保存历史
    await HistoryService.to.add(HistoryItem(
      sourceText: text,
      translatedText: result.translatedText,
      sourceLang: fromLang,
      targetLang: toLang,
      matchedTerms: jsonEncode(preResult.matches
          .map((m) => m.term.id)
          .where((id) => id != null)
          .toList()),
      type: 'translate',
    ));

    return result;
  }

  /// 检测语言（启发式：含中文字符→中文）
  String detectLanguage(String text) {
    final hasChinese = RegExp(r'[\u4e00-\u9fa5]').hasMatch(text);
    return hasChinese ? 'zh' : 'en';
  }

  Future<dynamic> _callApi(String systemPrompt, String userMessage) async {
    final body = {
      'model': _getModel(),
      'messages': [
        {'role': 'system', 'content': systemPrompt},
        {'role': 'user', 'content': userMessage},
      ],
      'temperature': 0.3,
      'max_tokens': 4096,
    };

    try {
      final response = await _provider.post('', body);
      final data = response.data;
      return data['choices'][0]['message']['content'] as String;
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) {
        throw Exception('error_invalid_key'.tr);
      }
      if (e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.receiveTimeout ||
          e.type == DioExceptionType.connectionError) {
        throw Exception('error_network'.tr);
      }
      throw Exception('error_api'.tr);
    }
  }

  String _buildTranslatePrompt(String fromLang, String toLang) {
    return '''
You are a professional e-commerce translator. Translate the following text exactly.

Rules:
1. Words wrapped in {term_X} are PRE-TRANSLATED terms. Keep them EXACTLY as is - do NOT modify or translate them.
2. Translate all other text naturally and professionally for e-commerce.
3. Return ONLY the translated text, no explanations.
4. Preserve the original punctuation style where appropriate.

Source language: $fromLang
Target language: $toLang
''';
  }

  String _getModel() {
    return _currentModel;
  }
}
