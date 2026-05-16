import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:get/get.dart';

import '../log/log_manager.dart';
import '../model/history_entity.dart';
import '../net/base_provider.dart';
import '../utils/config.dart';
import '../utils/constants.dart';
import 'database_service.dart';
import 'history_service.dart';
import 'term_engine.dart';

class TitleGenResult {
  final String planA;
  final String planB;
  final String planC;
  final List<String> bulletPoints;

  TitleGenResult({
    required this.planA,
    required this.planB,
    required this.planC,
    required this.bulletPoints,
  });
}

class TitleGenService extends GetxService {
  static TitleGenService get to => Get.find();

  late final BaseProvider _provider;
  String _currentModel = AppConfig.defaultModel;

  @override
  void onInit() {
    _provider = BaseProvider();
    super.onInit();
  }

  Future<void> refreshConfig() async {
    final db = DatabaseService.to.db;
    final rows = await db.query('settings',
        where: 'key IN (?, ?, ?, ?)',
        whereArgs: ['api_provider', 'api_key', 'api_url', 'api_model']);

    final map = {for (final r in rows) r['key'] as String: r['value'] as String};

    final providerName = map['api_provider'] ?? 'deepseek';
    var apiUrl = map['api_url'] ?? '';
    final apiKey = map['api_key'] ?? '';

    if (apiUrl.isEmpty) {
      try {
        final type = ApiProviderType.values.firstWhere((e) => e.name == providerName);
        apiUrl = type.defaultUrl;
      } catch (_) {
        apiUrl = 'https://api.deepseek.com/v1/chat/completions';
      }
    }

    _currentModel = map['api_model'] ?? AppConfig.defaultModel;
    if (_currentModel.isEmpty) {
      _currentModel = AppConfig.defaultModel;
    }

    _provider.updateConfig(baseUrl: apiUrl, apiKey: apiKey);
  }

  Future<TitleGenResult> generate({
    required String description,
    required PlatformType platform,
    required MarketType market,
    required String style,
  }) async {
    await refreshConfig();

    // 1. 术语预处理
    final preResult = TermEngine.to.preprocess(description);

    // 2. 构建 Prompt
    final systemPrompt = _buildSystemPrompt(platform, market, style);
    final userMessage = preResult.text;

    // 3. 调用 API
    final response = await _callApi(systemPrompt, userMessage);

    // 4. 术语还原
    var rawOutput = response is String ? response : '';
    if (preResult.matches.isNotEmpty) {
      rawOutput = TermEngine.to.restore(rawOutput, preResult.matches);
    }

    // 5. 解析输出
    final result = _parseOutput(rawOutput, platform);

    // 6. 保存历史
    await HistoryService.to.add(HistoryItem(
      sourceText: description,
      translatedText: result.planA,
      sourceLang: 'zh',
      targetLang: market.locale,
      matchedTerms: jsonEncode(preResult.matches
          .map((m) => m.term.id)
          .where((id) => id != null)
          .toList()),
      type: 'title_gen',
    ));

    return result;
  }

  String _buildSystemPrompt(
      PlatformType platform, MarketType market, String style) {
    final maxChars = platform.maxTitleChars;
    final forbiddenWords = platform.forbiddenWords;
    final styleGuide = {
      '正式': 'professional and formal',
      '活泼': 'lively and engaging',
      '促销': 'promotional and urgent',
    };

    return '''
You are a professional e-commerce title generator specialized in ${platform.label} listings.

TASK: Generate 3 optimized product titles and 5 bullet points from the Chinese product description.

PLATFORM RULES:
- Maximum title length: $maxChars characters (strict limit)
- Target market: ${market.label}
- Forbidden words: $forbiddenWords
- Style: ${styleGuide[style] ?? 'professional and natural'}

OUTPUT FORMAT (return ONLY this JSON, no other text):
{
  "plan_a": "Plan A: Platform-optimized format title",
  "plan_b": "Plan B: Search keyword optimized title",
  "plan_c": "Plan C: Emotion/conversion driven title",
  "bullet_points": [
    "✅ Bullet point 1",
    "✅ Bullet point 2",
    "✅ Bullet point 3",
    "✅ Bullet point 4",
    "✅ Bullet point 5"
  ]
}

IMPORTANT:
1. Words wrapped in {term_X} are PRE-TRANSLATED. Keep them EXACTLY as is.
2. All titles must stay within the character limit.
3. Do NOT use forbidden words.
4. Return valid JSON only, no explanations.
''';
  }

  Future<dynamic> _callApi(String systemPrompt, String userMessage) async {
    final body = {
      'model': _getModel(),
      'messages': [
        {'role': 'system', 'content': systemPrompt},
        {'role': 'user', 'content': userMessage},
      ],
      'temperature': 0.7,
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

  TitleGenResult _parseOutput(String raw, PlatformType platform) {
    try {
      // 尝试从 AI 响应中提取 JSON
      final jsonStart = raw.indexOf('{');
      final jsonEnd = raw.lastIndexOf('}');
      if (jsonStart != -1 && jsonEnd != -1) {
        final jsonStr = raw.substring(jsonStart, jsonEnd + 1);
        final parsed = jsonDecode(jsonStr) as Map<String, dynamic>;

        return TitleGenResult(
          planA: _truncate(parsed['plan_a'] as String? ?? '', platform.maxTitleChars),
          planB: _truncate(parsed['plan_b'] as String? ?? '', platform.maxTitleChars),
          planC: _truncate(parsed['plan_c'] as String? ?? '', platform.maxTitleChars),
          bulletPoints: (parsed['bullet_points'] as List?)
                  ?.map((e) => e.toString())
                  .toList() ??
              [],
        );
      }
    } catch (e) {
      LogManager.error('Failed to parse title gen output', e);
    }

    // 解析失败时返回原始输出
    return TitleGenResult(
      planA: raw,
      planB: '',
      planC: '',
      bulletPoints: [],
    );
  }

  String _truncate(String text, int limit) {
    if (text.length <= limit) return text;
    return text.substring(0, limit - 3) + '...';
  }

  String _getModel() {
    return _currentModel;
  }
}
