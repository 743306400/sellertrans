# SellerTrans — 跨境电商翻译工具

> Flutter Desktop + GetX | macOS + Windows

---

## 一、项目概述

**产品**: SellerTrans — 跨境电商卖家的选中即翻工具
**技术栈**: Flutter 3.29+ / GetX / sqflite / dio / desktop_multi_window
**平台**: macOS 14+ / Windows 10+
**开发方案**: docs/sellertrans_v1.0_dev_plan.md

### 核心功能
1. **选中即翻**: 系统级文字选中 → AI 翻译 → 浮窗展示
2. **术语引擎**: 内置 200 条电商术语 + 用户自定义
3. **标题生成**: 中文描述 → 3 个优化标题 + 5 Bullet Points
4. **翻译历史**: 最近 50 条记录

---

## 二、编码规范（继承全局 + 本项目特有）

### 全局规范
- 遵循 `/Users/mac/.claude/CLAUDE.md` 中的全部规则
- Andrej Karpathy 原则: 先思考 → 简洁优先 → 精准修改 → 目标驱动
- 命名: 文件全小写下划线 / 类大驼峰 / 变量小驼峰 / 私有 `_` 前缀
- 导入顺序: dart核心 → Flutter → 第三方 → 项目内部 → 相对路径
- 空安全: `?.` / `??` 兜底
- Timer 必须在 onClose 中 cancel

### GetX 架构强制
```
每个页面三件套:
  {name}_binding.dart  →  Bindings + Get.lazyPut
  {name}_controller.dart → GetxController + 业务逻辑
  {name}_page.dart     →  StatelessWidget + UI
```
- 响应式变量: `var x = true.obs`, 列表: `RxList<T>([])`
- 控制器取用: `var c = Get.find<XxxController>()`
- 国际化: `'文本'.tr`

### 本项目特有的数据结构
```
术语匹配优先级: 用户术语(完全) > 用户术语(子串) > 内置术语(完全) > 内置术语(子串)
占位符格式: {term_0}, {term_1} ...
隔离模式: 用户添/改 "包邮→Free Shipping" 会覆盖内置
```

---

## 三、项目目录结构

```
lib/
├── main.dart                           # 入口 → 初始化 → 隐藏主窗口 → 启动监听
├── main_service.dart                   # GetxService, 全局状态
├── lang/
│   ├── zh_cn.dart                      # 中文翻译
│   ├── en_us.dart                      # 英文翻译
│   └── translation_service.dart        # 语言切换服务
├── routes/
│   ├── app_routes.dart                 # 路由常量 PAGE_MAIN, PAGE_SETTINGS ...
│   └── app_pages.dart                  # GetPage 注册
├── model/
│   ├── term_entity.dart                # 术语实体
│   ├── history_entity.dart             # 翻译历史实体
│   └── translate_result_entity.dart    # 翻译结果实体
├── net/
│   ├── base_provider.dart             # 统一 HTTP 处理 (dio + unifyProcess)
│   └── api.dart                       # API 路径常量
├── pages/
│   ├── main_hidden/                    # 隐藏主窗口 (启动后隐藏，仅托盘)
│   │   ├── main_hidden_binding.dart
│   │   ├── main_hidden_controller.dart # 启动 selection 监听
│   │   └── main_hidden_page.dart
│   ├── popup/                          # 翻译浮窗 (独立窗口, 无边框, 置顶)
│   │   ├── popup_binding.dart
│   │   ├── popup_controller.dart
│   │   └── popup_page.dart
│   ├── settings/                       # 设置 (API Key / 偏好)
│   │   ├── settings_binding.dart
│   │   ├── settings_controller.dart
│   │   └── settings_page.dart
│   ├── term_manager/                   # 术语管理
│   │   ├── term_manager_binding.dart
│   │   ├── term_manager_controller.dart
│   │   └── term_manager_page.dart
│   ├── title_gen/                      # 标题生成
│   │   ├── title_gen_binding.dart
│   │   ├── title_gen_controller.dart
│   │   └── title_gen_page.dart
│   └── history/                        # 翻译历史
│       ├── history_binding.dart
│       ├── history_controller.dart
│       └── history_page.dart
├── services/
│   ├── translate_service.dart          # 翻译主流程 (预处理 → API → 还原)
│   ├── term_engine.dart                # 术语匹配引擎
│   ├── title_gen_service.dart          # 标题生成
│   ├── history_service.dart            # 历史记录管理
│   ├── selection_service.dart          # EventChannel 封装 (原生文字选中)
│   └── anti_false_trigger.dart         # 防误触规则引擎
├── utils/
│   ├── colors.dart                     # AppColors
│   ├── config.dart                     # AppConfig
│   └── constants.dart                  # 术语分类、平台枚举等常量
└── log/
    └── log_manager.dart                # 日志系统 (Logger)

plugins/
└── text_selection/                     # 原生文字选中插件
    ├── pubspec.yaml
    ├── lib/text_selection.dart         # Dart 接口 (EventChannel)
    ├── macos/Classes/TextSelectionPlugin.swift  # AXUIElement API + Cmd+C fallback
    └── windows/text_selection_plugin.cpp        # UI Automation API

assets/
├── images/                             # 图标、托盘图标
└── data/
    └── builtin_terms.json              # 内置 200 条术语
```

---

## 四、开发状态

### 当前阶段: 第一周 Day 1 — 项目初始化
- [x] flutter create (macOS + Windows)
- [x] pubspec.yaml 基础依赖配置
- [ ] 安装依赖 (`flutter pub get`)
- [ ] 创建目录结构
- [ ] 配置 macOS Accessibility 权限 (Info.plist)
- [ ] 搭建 main.dart 入口框架
- [ ] 搭建路由框架 (app_routes.dart + app_pages.dart)
- [ ] 搭建 main_hidden 主窗口 (启动即隐藏)
- [ ] 搭建 system_tray 托盘

### 下一任务
按 `docs/sellertrans_v1.0_dev_plan.md` 第九章"开发阶段"依次推进:
- 第 1 周: 基础框架 + 原生插件
- 第 2 周: 翻译引擎 + 浮窗
- 第 3 周: 用户功能 + 标题生成
- 第 4 周: Windows 适配 + 打包

---

## 五、实施规则

1. **每完成一个模块，先跑通再提交**: flutter run → 验证 → 提交
2. **原生代码更改后必须重新编译**: flutter clean && flutter run
3. **多窗口调试**: 注意每个窗口是独立 Flutter 引擎，GetX 不跨窗口共享
4. **macOS 权限**: 文字选中监听需要 Accessibility 权限，Info.plist 必须声明
5. **不要过度抽象**: 单次使用的 service 方法写在 controller 里就行
6. **匹配现有风格**: 所有新文件遵循 GetX 三件套模板

---

## 六、决策记录

| 日期 | 决策 | 原因 |
|------|------|------|
| 2026-05-16 | 技术栈选 Flutter Desktop + GetX | 用户熟悉，核心难题 (原生选中监听) 与 Electron 工作量相同 |
| 2026-05-16 | 文字选中做成独立 Plugin | 便于复用和测试，与 UI 层解耦 |
| 2026-05-16 | 多窗口用 desktop_multi_window | 每个窗口独立 Flutter 引擎，浮窗崩溃不拖垮主窗口 |
| 2026-05-16 | sqflite 用 ffi 版本 | Flutter Desktop 不支持 sqflite 原版 |
| 2026-05-16 | v1.0 只中英互译 | 先验证核心场景 |
| 2026-05-17 | 浏览器选中文字用 Cmd+C 兜底 | macOS AX API (kAXSelectedTextAttribute 等) 对浏览器 AXGroup 元素全部返回 nil。鼠标松开时模拟 Cmd+C → 读剪贴板 → 还原剪贴板。轮询和键盘事件不触发，避免覆盖用户剪贴板 |
| 2026-05-17 | 翻译方向自动检测 | 中文输入 → 英文输出，英文输入 → 中文输出，用 detectLanguage 自动判断 |
| 2026-05-18 | **项目暂停** | 对比浏览器插件方案后，桌面端"选中即翻"差异化不足。浏览器插件（整页翻译、多语言、免费）覆盖了大部分翻译场景。核心护城河（懂电商的翻译）太容易被模仿。后续如需重启，需先想清楚浏览器插件绝对做不到的差异化点 |
