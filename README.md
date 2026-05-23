<p align="center">
  <img src="assets/images/tray_icon.png" width="80" alt="SellerTrans">
</p>

<h1 align="center">SellerTrans</h1>

<p align="center">
  <strong>macOS 系统级"选中即翻"工具 · 为跨境电商卖家而生</strong>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/platform-macOS-lightgrey?logo=apple" alt="platform">
  <img src="https://img.shields.io/badge/Fluent-Dart-0175C2?logo=dart" alt="flutter">
  <img src="https://img.shields.io/badge/Status-Archived-inactive?logo=github" alt="status">
  <img src="https://img.shields.io/badge/license-MIT-green" alt="license">
</p>

---

## 这是什么

在任意 macOS 应用中选中文字 → 自动弹出浮窗展示 AI 翻译。不需要复制粘贴，不需要切换窗口，不打断工作流。

专为跨境电商卖家设计：内置 200 条电商术语（"包邮 → Free Shipping"），支持用户自定义术语表，确保 Listing 文案的专业一致性。

> **项目状态**: 已于 2026-05-18 归档暂停。核心功能已可用，但经过验证，浏览器内翻译需求已被免费插件充分覆盖，桌面端差异化不足。详见下方[为什么暂停](#为什么暂停)。

## 功能

- **系统级选中即翻** — 浏览器、微信、Excel、PDF、Slack 等任意应用内选中文字即可触发
- **AI 翻译引擎** — 调用大模型 API，翻译方向自动检测（中→英 / 英→中）
- **电商术语引擎** — 内置 200 条术语 + 用户自定义，四级优先级匹配
- **多窗口浮窗** — 独立窗口渲染翻译结果，崩溃不拖垮主程序
- **静默弹出** — 浮窗显示后自动归还焦点到原应用，不打断工作
- **历史记录** — 最近翻译保存在本地，支持回溯
- **标题生成** (规划中) — 中文描述一键生成优化标题 + Bullet Points

## 截图

> 待补充。项目暂停时尚未完成 UI 截图。

## 技术架构

```
┌──────────────────────────────────────────────────┐
│                  Flutter App                       │
│  ┌──────────┐  ┌──────────┐  ┌────────────────┐  │
│  │ Main     │  │ Popup    │  │ Settings /     │  │
│  │ Hidden   │  │ Window   │  │ Term Manager   │  │
│  └────┬─────┘  └────┬─────┘  └───────┬────────┘  │
│       │              │               │            │
│  ┌────┴──────────────┴───────────────┴─────────┐  │
│  │           Services Layer (GetX)              │  │
│  │  TranslateService · TermEngine · History    │  │
│  └────────────────────┬────────────────────────┘  │
│                       │                            │
│  ┌────────────────────┴────────────────────────┐  │
│  │         text_selection Plugin                │  │
│  │  ┌─────────────────┐  ┌───────────────────┐ │  │
│  │  │ macOS: AXUI     │  │ Windows: UI       │ │  │
│  │  │ Element API +   │  │ Automation API    │ │  │
│  │  │ Cmd+C Fallback  │  │ (规划中)           │ │  │
│  │  └─────────────────┘  └───────────────────┘ │  │
│  └──────────────────────────────────────────────┘  │
└──────────────────────────────────────────────────┘
```

每个窗口运行独立 Flutter Engine（通过 `desktop_multi_window`），窗口崩溃不会互相影响。

## 技术栈

| 层 | 技术 |
|---|---|
| 框架 | Flutter 3.29+ (macOS Desktop) |
| 状态管理 | GetX |
| 多窗口 | desktop_multi_window |
| 窗口控制 | window_manager |
| 原生插件 | 自研 `text_selection` 插件 (Swift + C++) |
| 网络 | dio |
| 本地存储 | sqflite (FFI) |
| 系统托盘 | system_tray |

## 快速开始

### 前置条件

- macOS 14+
- Flutter 3.29+
- Xcode 16+

### 安装 & 运行

```bash
# 安装依赖
flutter pub get

# 运行 (debug 模式)
flutter run -d macos

# 打包
flutter build macos --release
```

首次运行需在 **系统设置 → 隐私与安全性 → 辅助功能** 中授权 SellerTrans，否则无法获取选中文字。

## 项目结构

```
lib/
├── main.dart                    # 入口
├── pages/
│   ├── main_hidden/             # 隐藏主窗口 (托盘后台)
│   ├── popup/                   # 翻译浮窗 (独立窗口)
│   ├── settings/                # 设置 (API Key 等)
│   ├── term_manager/            # 术语管理
│   ├── title_gen/               # 标题生成 (规划中)
│   └── history/                 # 翻译历史
├── services/
│   ├── translate_service.dart   # 翻译主流程
│   ├── term_engine.dart         # 术语匹配引擎
│   ├── selection_service.dart   # EventChannel 封装
│   └── anti_false_trigger.dart  # 防误触规则引擎
└── model/                       # 数据实体

plugins/
└── text_selection/              # 原生文字选中插件
    ├── lib/text_selection.dart  # Dart 接口
    ├── macos/                   # macOS 实现 (Swift)
    └── windows/                 # Windows 实现 (C++)
```

## 核心难点攻克

### 1. 浏览器内无法获取选中文字

macOS Accessibility API (`kAXSelectedTextAttribute`) 对浏览器（Safari/Chrome/Firefox）的 AXGroup 元素返回空值。

**解决方案**: 鼠标松开时通过 CGEvent 模拟 Cmd+C → 读剪贴板 → 还原剪贴板内容，对用户无感知。通过 `NSWorkspace.frontmostApplication.bundleIdentifier` 白名单限制仅浏览器触发 Cmd+C，避免误操作。

### 2. 三类误触发场景

| 场景 | 问题 | 解决 |
|---|---|---|
| Finder 文件选中 | 文件名被当作文本触发翻译 | Cmd+C 白名单 (仅浏览器) |
| Android Studio 光标点击 | 光标位置被识别为"选中整行" | CFRange.length 判定，长度为 0 = 不触发 |
| 跨窗口带入已有选中 | 切换窗口时旧选中被重新推送 | 仅 leftMouseUp 事件推送，轮询不推送 |

### 3. 浮窗抢焦点

`desktop_multi_window` 显示新窗口时调用 `NSApp.activate` 导致焦点从当前应用转移。

**解决方案**: `nonactivatingPanel` 阻止窗口成为 Key Window + 弹出前记录前台应用 PID → `applicationDidBecomeActive` 中归还焦点。

## 为什么暂停

经过对比验证，得出以下结论：

1. **浏览器内翻译已被充分满足** — Chrome 内置翻译、DeepL 插件、沉浸式翻译等免费工具覆盖了 80% 以上翻译场景，支持整页翻译和多语言
2. **桌面端差异化不足** — 跨境电商卖家大部分翻译发生在浏览器（Amazon Seller Central 网页版），纯桌面应用场景太窄
3. **护城河不够深** — "电商术语引擎"作为差异化不够，任何翻译插件加一个术语表就能模仿

**如果你要基于此项目继续开发**，建议先想清楚：有什么是浏览器插件绝对做不到的？

## 开源协议

MIT License. 详见 [LICENSE](LICENSE) 文件。

---

<p align="center">
  <sub>Built with Flutter · macOS native magic · Weekend hacking</sub>
</p>
