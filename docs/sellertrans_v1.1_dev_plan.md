# SellerTrans v1.1 开发方案（后端 + 管理后台）

> 版本：1.1 | 日期：2026-05-16 | 状态：待开发
> 技术栈：Flutter Desktop + Dart Shelf 后端 + 管理后台

---

## 一、v1.0 → v1.1 变更

| 维度 | v1.0 | v1.1 |
|------|------|------|
| API Key | 用户自己填 | **我们内置，用户无感** |
| 翻译 API 调用 | 桌面端直连 OpenAI | **桌面端 → 后端 → AI API** |
| 盈利方式 | 说不清楚 | **订阅制：Free / Pro $14.99 / Business $29.99** |
| 后台 | 无 | **激活码管理 + 用量统计 + 用户管理** |
| 设置页 | 有 API 配置页 | **砍掉，换激活码页** |

### 为什么改

v1.0 方案自相矛盾——收 $9.99/月但翻译费用户自己出，用户凭什么付费？

v1.1 修正：**打开即用，按月订阅。我们统一管理 API 调用，用户不需要懂技术。**

---

## 二、完整架构

```
┌─────────────────────────────────────────────────────┐
│                   Flutter Desktop                    │
│                                                     │
│  ┌─────────────┐  ┌──────────┐  ┌───────────────┐  │
│  │ text_select │  │ 术语引擎  │  │ 翻译历史/设置  │  │
│  │ (原生插件)   │  │ (本地)   │  │ (本地 SQLite) │  │
│  └──────┬──────┘  └────┬─────┘  └───────────────┘  │
│         │              │                             │
│  ┌──────┴──────────────┴──────────────────────────┐ │
│  │           BackendClient (dio)                   │ │
│  │  /api/v1/translate    /api/v1/title-gen        │ │
│  │  /api/v1/activate     /api/v1/usage            │ │
│  └──────────────────────┬─────────────────────────┘ │
└─────────────────────────┼───────────────────────────┘
                          │ HTTPS
┌─────────────────────────┼───────────────────────────┐
│              Dart Shelf 后端服务器                    │
│                                                     │
│  ┌──────────────────────┴─────────────────────────┐ │
│  │  API Layer (Shelf Router)                      │ │
│  │  POST /activate   POST /translate              │ │
│  │  POST /title-gen  GET  /usage                  │ │
│  └──────────────────────┬─────────────────────────┘ │
│                         │                            │
│  ┌──────────────────────┴─────────────────────────┐ │
│  │  Service Layer                                 │ │
│  │  AuthService     UsageService                  │ │
│  │  TranslateService  TitleGenService             │ │
│  │  ActivationService                             │ │
│  └──────────────────────┬─────────────────────────┘ │
│                         │                            │
│  ┌──────────────────────┴─────────────────────────┐ │
│  │  Data Layer (PostgreSQL or SQLite)             │ │
│  │  users  |  activations  |  usage_logs          │ │
│  └──────────────────────┬─────────────────────────┘ │
│                         │                            │
│  ┌──────────────────────┴─────────────────────────┐ │
│  │  外部 API                                      │ │
│  │  OpenAI / DeepSeek (Key 由后端统一管理)         │ │
│  └────────────────────────────────────────────────┘ │
└─────────────────────────────────────────────────────┘

┌─────────────────────────────────────────────────────┐
│              管理后台 (Flutter Web)                  │
│                                                     │
│  ┌───────────┐  ┌──────────┐  ┌────────────────┐  │
│  │ 仪表盘    │  │ 激活码   │  │ 用户/用量      │  │
│  │ 收入/DAU │  │ 生成/管理│  │ 列表/详情      │  │
│  └───────────┘  └──────────┘  └────────────────┘  │
└─────────────────────────────────────────────────────┘
```

### 技术选型

| 层级 | 技术 | 选型理由 |
|------|------|---------|
| **桌面端** | Flutter 3.29+ / GetX | 不变 |
| **后端框架** | Dart Shelf | 与桌面端同语言，代码可复用（model/service） |
| **后端数据库** | PostgreSQL (生产) / SQLite (开发) | 按阶段切换 |
| **部署** | Docker + VPS (Hetzner $5/月) | 低成本起步 |
| **管理后台** | Flutter Web (同代码库) | 复用组件、模型、国际化 |
| **支付** | LemonSqueezy | 激活码自动发放，无需对接支付接口 |

---

## 三、盈利模型

### 定价

| 层级 | 价格 | 翻译 | 标题生成 | 术语库 |
|------|------|------|---------|--------|
| Free | 免费 | 50 次/月 | 2 次/月 | 50 条内置 |
| Pro | **$14.99/月** | 500 次/月 | 50 次/月 | 200 条内置 + 自定义 |
| Business | **$29.99/月** | 无限 | 无限 | 全部 + 团队共享 |

### 成本核算（每 Pro 用户）

```
翻译 API:  15 次/天 × 30 天 × 200 tokens × $0.00015 = $1.35
标题生成:  1.5 次/天 × 30 天 × 2000 tokens × $0.00015 = $1.35
服务器:    $5/月 ÷ 50 用户                              = $0.10
─────────────────────────────────────────────────────────
合计成本   ≈ $2.80/月

Pro 毛利:  $14.99 - $2.80 = $12.19/月 (81% 毛利率)
```

### 为什么选激活码而不是在线支付

- 不需要对接 Stripe/PayPal（审批、合规、手续费）
- 用 LemonSqueezy 卖激活码，用户拿到码填进 App 即可
- 省掉支付前端开发（2-3 人日）
- 退款/纠纷由 LemonSqueezy 处理

---

## 四、后端数据模型

### users

```sql
CREATE TABLE users (
    id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    device_id       TEXT NOT NULL UNIQUE,    -- 设备唯一标识
    activation_code TEXT UNIQUE,             -- 激活码
    plan            TEXT NOT NULL DEFAULT 'free',  -- free | pro | business
    activated_at    TIMESTAMP,
    expires_at      TIMESTAMP,              -- 订阅到期时间
    created_at      TIMESTAMP NOT NULL DEFAULT now(),
    updated_at      TIMESTAMP NOT NULL DEFAULT now()
);
CREATE INDEX idx_users_device ON users(device_id);
CREATE INDEX idx_users_activation ON users(activation_code);
```

### activation_codes

```sql
CREATE TABLE activation_codes (
    id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    code            TEXT NOT NULL UNIQUE,    -- ST-XXXX-XXXX-XXXX
    plan            TEXT NOT NULL,           -- pro | business
    duration_days   INTEGER NOT NULL,       -- 30 | 90 | 365
    status          TEXT NOT NULL DEFAULT 'unused',  -- unused | used | revoked
    used_by         UUID REFERENCES users(id),
    batch_id        TEXT,                   -- 批量生成批次号
    created_at      TIMESTAMP NOT NULL DEFAULT now(),
    used_at         TIMESTAMP
);
CREATE INDEX idx_codes_status ON activation_codes(status);
CREATE INDEX idx_codes_batch ON activation_codes(batch_id);
```

### usage_logs

```sql
CREATE TABLE usage_logs (
    id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id     UUID NOT NULL REFERENCES users(id),
    type        TEXT NOT NULL,              -- translate | title_gen
    tokens_in   INTEGER NOT NULL DEFAULT 0,
    tokens_out  INTEGER NOT NULL DEFAULT 0,
    created_at  TIMESTAMP NOT NULL DEFAULT now()
);
CREATE INDEX idx_usage_user ON usage_logs(user_id, created_at);
```

### 月用量统计视图

```sql
CREATE VIEW monthly_usage AS
SELECT
    user_id,
    type,
    DATE_TRUNC('month', created_at) AS month,
    COUNT(*) AS count,
    SUM(tokens_in) AS total_tokens_in,
    SUM(tokens_out) AS total_tokens_out
FROM usage_logs
GROUP BY user_id, type, DATE_TRUNC('month', created_at);
```

---

## 五、后端 API 设计

### 桌面端 ↔ 后端

```
POST /api/v1/device/register
  body: { device_id }
  response: { user_id, plan, expires_at }
  说明: 首次启动自动注册，返回当前计划

POST /api/v1/device/activate
  body: { device_id, activation_code }
  response: { plan, expires_at }
  说明: 用户输入激活码升级

GET /api/v1/usage
  header: Authorization: Bearer {device_token}
  response: { translate: {used, limit}, title_gen: {used, limit} }
  说明: 查询当月用量

POST /api/v1/translate
  header: Authorization: Bearer {device_token}
  body: { text, source_lang, target_lang }
  response: { translated_text }
  说明: 翻译请求（后端检查用量 → 调用 AI → 记录 → 返回）

POST /api/v1/title-gen
  header: Authorization: Bearer {device_token}
  body: { description, platform, market, style }
  response: { plan_a, plan_b, plan_c, bullet_points }
  说明: 标题生成（同上流程）

GET /api/v1/terms/latest
  header: Authorization: Bearer {device_token}
  response: { version, terms: [...] }
  说明: 拉取最新内置术语（热更新，不需要发版）
```

### 管理后台 ↔ 后端

```
GET  /admin/api/dashboard
  说明: 总览数据（用户数、收入、用量）

GET  /admin/api/users?page=&search=
  说明: 用户列表 + 搜索

POST /admin/api/codes/generate
  body: { plan, count, duration_days }
  response: { batch_id, codes: [...] }
  说明: 批量生成激活码

GET  /admin/api/codes?status=&batch_id=
  说明: 激活码列表

DELETE /admin/api/codes/{id}
  说明: 撤销激活码

GET  /admin/api/usage/summary?days=30
  说明: 近N天用量图表数据
```

---

## 六、桌面端变更

### 砍掉的页面

- ~~SettingsPage 中的 API Key 配置区~~ — 整个砍掉

### 新增/变更的页面

**激活码页面**（替代 API Key 配置）：

```
┌─────────────────────────────┐
│  🔑 账户                     │
│                             │
│  当前计划: Free             │
│  ─────────────────────────  │
│  翻译:  12 / 50 次 (本月)   │
│  标题:   1 /  2 次 (本月)   │
│  ─────────────────────────  │
│                             │
│  激活码:                    │
│  ┌─────────────────────────┐│
│  │ [XXXX-XXXX-XXXX-XXXX]   ││
│  └─────────────────────────┘│
│  [激活]                      │
│                             │
│  ─── 升级计划 ────────────  │
│  ○ Free    免费             │
│  ● Pro     $14.99/月  [购买]│
│  ○ Business $29.99/月 [购买]│
└─────────────────────────────┘
```

### 服务层变更

```dart
// v1.1: TranslateService 不直连 AI，走后端
class TranslateService extends GetxService {
  var backendClient = BackendClient();  // 新增：后端 HTTP 客户端
  var termEngine = TermEngine();
  var historyService = Get.find<HistoryService>();

  Future<TranslateResult?> translate(String text) async {
    try {
      // 1. 术语预处理（本地）
      final termResult = await termEngine.preProcess(text);

      // 2. 调用后端翻译（后端检查用量 + 调 AI）
      //    不再是直连 OpenAI/DeepSeek
      final rawTranslation = await backendClient.translate(
        text: termResult.processedText,
        sourceLang: 'zh',
        targetLang: 'en',
      );

      if (rawTranslation == null) return null;

      // 3. 术语还原（本地）
      final finalTranslation = termEngine.postProcess(
        rawTranslation,
        termResult.placeholderMap,
      );

      // 4. 保存历史（本地 SQLite）
      await historyService.save(HistoryItem(
        sourceText: text,
        translatedText: finalTranslation,
        matchedTerms: termResult.matchedTerms.map((e) => e.id!).toList(),
        type: 'translate',
      ));

      return TranslateResult(
        translatedText: finalTranslation,
        matchedTerms: termResult.matchedTerms,
      );
    } catch (e) {
      LogManager.error('翻译失败', e);
      return null;
    }
  }
}
```

---

## 七、管理后台页面

### 1. 仪表盘

```
┌─────────────────────────────────────────────┐
│  📊 SellerTrans 管理后台                     │
│                                             │
│  ┌─────────┐ ┌─────────┐ ┌──────────┐     │
│  │ 总用户   │ │ 付费用户 │ │ 月收入    │     │
│  │  1,234  │ │   89    │ │ $1,334   │     │
│  └─────────┘ └─────────┘ └──────────┘     │
│  ┌─────────┐ ┌─────────┐ ┌──────────┐     │
│  │ 本月翻译 │ │ 本月标题 │ │ API 成本 │     │
│  │ 28,000  │ │  1,200  │ │  $89.50  │     │
│  └─────────┘ └─────────┘ └──────────┘     │
│                                             │
│  ─── 用量趋势 (近 30 天) ─────────────────  │
│  [折线图：翻译次数 / 标题生成次数]          │
│                                             │
│  ─── 最近激活 ────────────────────────────  │
│  2026-05-16 14:32  Pro      ST-xxxx-xxxx   │
│  2026-05-16 12:15  Business ST-xxxx-xxxx   │
│  2026-05-16 09:01  Pro      ST-xxxx-xxxx   │
└─────────────────────────────────────────────┘
```

### 2. 激活码管理

```
┌─────────────────────────────────────────────┐
│  🎫 激活码管理                [批量生成]    │
│                                             │
│  筛选: [全部 ▼] 批次: [2026-05 ▼]         │
│                                             │
│  批次         计划       数量  已用  状态   │
│  2026-05-16   Pro        100    3   活跃   │
│  2026-05-15   Business    50    0   活跃   │
│  2026-05-10   Pro         50   50   已用完 │
│                                             │
│  [点击批次查看明细 + 导出 CSV]              │
│                                             │
│  ─── 批量生成 ────────────────────────────  │
│  计划: [Pro ▼]   数量: [100]              │
│  时长: [30 天 ▼]                          │
│  [生成]                                     │
└─────────────────────────────────────────────┘
```

### 3. 用户列表

```
┌─────────────────────────────────────────────┐
│  👥 用户管理          🔍 [搜索设备ID...]    │
│                                             │
│  设备ID        计划      用量(翻译/标题)    到期    激活时间 |
│  device_abc123  Pro      156/500  12/50   06-15   05-16    │
│  device_def456  Free      23/50   0/2      -      -        │
│  device_ghi789  Business 890/∞   45/∞    07-01   06-01    │
│                                             │
│  [点击用户查看详情: 激活历史 + 用量曲线]     │
└─────────────────────────────────────────────┘
```

---

## 八、开发阶段（全部）

### 桌面端（不变，19 人日）

v1.1 桌面端改动很小：砍掉设置页 API 配置区，新增激活码页面。其余不变。

### 后端（新增，7 人日）

| 日 | 任务 | 产出 |
|----|------|------|
| 1 | Dart Shelf 项目搭建 + PostgreSQL 建表 + Docker 配置 | 后端框架可用 |
| 2 | 设备注册 / 激活码验证 / 用量检查 API | 核心认证就绪 |
| 3 | 翻译代理 API（检查用量 → 调 AI → 记录 → 返回） | 代理翻译可用 |
| 4 | 标题生成代理 API + 内置术语热更新 API | 代理生成可用 |
| 5 | 管理后台 API（仪表盘 + 用户列表 + 激活码生成） | 管理 API 可用 |
| 6 | 部署到 VPS + SSL + 域名 + 监控 | 后端上线 |
| 7 | 桌面端 BackendClient 联调 + 端到端测试 | 全链路跑通 |

### 管理后台（新增，4 人日）

| 日 | 任务 | 产出 |
|----|------|------|
| 1 | Flutter Web 项目搭建 + 仪表盘页面 | 仪表盘可看 |
| 2 | 激活码管理页面（生成、列表、撤销） | 激活码管理可用 |
| 3 | 用户管理页面（列表、搜索、详情） + 用量图表 | 用户管理可用 |
| 4 | 登录鉴权 + 部署到服务器 | 管理后台上线 |

### 总工时

| 模块 | 人日 |
|------|------|
| 桌面端（v1.0 内容 + v1.1 调整） | 19 |
| 后端 | 7 |
| 管理后台 | 4 |
| 联调 + 部署 | 1 |
| **合计** | **31 人日** |

1 人全职：**约 6 周**。如果桌面端和后台并行开发（2 人）：**约 4 周**。

---

## 九、部署方案（最低成本起步）

```
VPS:  Hetzner CX22  ($4.5/月, 2 vCPU, 4GB RAM)
      或 阿里云轻量  ($5/月, 2 vCPU, 2GB RAM)

部署:
  Docker Compose:
    - sellertrans-api     (Dart Shelf, port 8080)
    - sellertrans-admin   (Flutter Web nginx, port 8081)
    - postgres            (port 5432)
    - caddy               (自动 SSL 反向代理)

域名:
  api.sellertrans.com     → 后端 API
  admin.sellertrans.com   → 管理后台
  sellertrans.com         → 官网 Landing Page

月成本: $5 (VPS) + $2 (域名摊销) = $7/月
```

---

## 十、激活码发放流程

```
用户访问 sellertrans.com
  → 看到定价页
  → 点击"购买 Pro"
  → 跳转 LemonSqueezy 支付
  → 支付成功 → LemonSqueezy webhook 通知后端
  → 后端自动生成激活码 → 邮件发送给用户
  → 用户在桌面端输入激活码
  → 桌面端 POST /api/v1/device/activate
  → 后端验证 → 激活成功 → 即时生效
```

或手动模式（v1.1 先用这个，省掉 webhook 开发）：

```
用户在管理后台手动生成一批激活码
  → 导出 CSV
  → 在 LemonSqueezy 配置为数字商品
  → 用户购买后 LemonSqueezy 自动发放激活码到邮箱
  → 用户在桌面端输入激活码
```

---

## 十一、测试计划（新增后端测试项）

| 场景 | 预期 |
|------|------|
| 首次启动 → 自动注册 | 返回 free 计划 |
| 输入无效激活码 | 提示"激活码无效" |
| 输入已使用激活码 | 提示"已被使用" |
| 输入 Pro 激活码 | 即时升级，用量限制变化 |
| Free 用户翻译 51 次 | 第 51 次提示"本月次数已用完" |
| Pro 用户翻译 501 次 | 第 501 次提示"已达上限" |
| Pro 到期 | 自动降为 Free，保留自定义术语 |
| 后端挂了 | 桌面端提示"服务暂不可用"，不崩溃 |
| 并发 100 用户同时翻译 | 响应时间 < 3s |

---

## 十二、决策记录

| 日期 | 决策 | 原因 |
|------|------|------|
| 2026-05-16 | v1.1 砍掉用户自配 API Key | v1.0 方案自相矛盾，用户凭什么为"自己付翻译费"的工具付费 |
| 2026-05-16 | 翻译全部走后端代理 | 统一管理 API Key、控制用量、实现盈利 |
| 2026-05-16 | 定价 Free / $14.99 / $29.99 | Pro 毛利 81%，覆盖成本有充足空间 |
| 2026-05-16 | 后端用 Dart Shelf | 与桌面端同语言，未来可共享 model/base_provider |
| 2026-05-16 | 管理后台用 Flutter Web | 复用组件/model/国际化，学习成本为 0 |
| 2026-05-16 | 激活码替代在线支付 | LemonSqueezy 处理支付和发放，省 3 人日 |
| 2026-05-16 | VPS 部署，Hetzner $5/月 | 起步成本极低，用户量大了再升级 |
| 2026-05-16 | 总工时 31 人日，1 人 6 周 | 后端 + 后台新增 11 人日 |
