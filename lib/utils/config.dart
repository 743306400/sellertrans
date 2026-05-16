class AppConfig {
  static const String appName = 'SellerTrans';
  static const String appVersion = '1.0.0';

  // 翻译 API 默认配置
  static const String defaultApiProvider = 'openai';
  static const String defaultApiUrl = 'https://api.openai.com/v1/chat/completions';
  static const String defaultModel = 'gpt-4o-mini';

  // Pro 功能限制
  static const int freeTranslateLimit = 100;       // 免费用户每月翻译次数
  static const int freeTitleGenLimit = 2;           // 免费用户每月生成标题次数
  static const int historyMaxCount = 50;            // 历史记录上限

  // 浮窗配置
  static const int popupAutoCloseSeconds = 5;      // 浮窗自动关闭时间
  static const int debounceMilliseconds = 300;     // 选中后等待时间
  static const int deduplicateSeconds = 2;         // 去重时间窗口
  static const int minSelectionLength = 3;          // 最小选中字数

  // 标题生成配置
  static const int titleGenTimeoutSeconds = 15;    // 标题生成超时
  static const int translateTimeoutSeconds = 5;    // 翻译超时
}
