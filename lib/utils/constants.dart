/// 翻译语种
enum LangType {
  zh, // 中文
  en, // 英文
}

/// 目标平台
enum PlatformType {
  amazon('Amazon', 200, 'guaranteed, #1, best in the world'),
  shopee('Shopee', 120, '联系方式, external links'),
  lazada('Lazada', 120, 'pricing manipulation'),
  temu('Temu', 100, 'misleading claims'),
  tiktok('TikTok Shop', 60, 'restricted terms'),
  general('通用', 200, '');

  final String label;
  final int maxTitleChars;
  final String forbiddenWords;
  const PlatformType(this.label, this.maxTitleChars, this.forbiddenWords);
}

/// 目标市场
enum MarketType {
  us('美国', 'en-US'),
  uk('英国', 'en-GB'),
  eu('欧洲', 'en-EU'),
  sea('东南亚', 'en-SEA'),
  jp('日本', 'ja-JP');

  final String label;
  final String locale;
  const MarketType(this.label, this.locale);
}

/// 标题风格
enum TitleStyle {
  formal('正式'),
  casual('活泼'),
  promo('促销');

  final String label;
  const TitleStyle(this.label);
}

/// 术语分类
enum TermCategory {
  logistics('物流'),
  marketing('营销'),
  afterSales('售后'),
  description('商品描述'),
  customerService('客服通用'),
  platformRules('平台规则'),
  payment('支付');

  final String label;
  const TermCategory(this.label);
}

/// 翻译类型
enum TranslateType {
  translate('翻译'),
  titleGen('标题生成');

  final String label;
  const TranslateType(this.label);
}

/// API 提供商
enum ApiProviderType {
  openai('OpenAI', 'https://api.openai.com/v1/chat/completions', 'gpt-4o-mini'),
  deepseek('DeepSeek', 'https://api.deepseek.com/v1/chat/completions', 'deepseek-chat'),
  zhipu('智谱', 'https://open.bigmodel.cn/api/paas/v4/chat/completions', 'glm-4-flash'),
  custom('自定义', '', '');

  final String label;
  final String defaultUrl;
  final String defaultModel;
  const ApiProviderType(this.label, this.defaultUrl, this.defaultModel);
}
