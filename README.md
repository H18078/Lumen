# Lumen · iOS AI 聊天

[![Build & Test](https://github.com/H18078/Lumen/actions/workflows/build-test.yml/badge.svg)](https://github.com/H18078/Lumen/actions/workflows/build-test.yml)

> 仓库：<https://github.com/H18078/Lumen> · 最近一次 CI 绿色运行：[Build & Test](https://github.com/H18078/Lumen/actions/runs/49190906768)（33 个单元测试全部通过，并在 iPhone 17 Pro / iOS 26.5 模拟器上启动截图）

一个纯云端、原生 SwiftUI 的 AI 聊天 App 示例。界面语言为中文，视觉基于 **Liquid Glass**（iOS 26）并为 iOS 17–18 提供材质降级。模型接入使用 [AnyLanguageModel](https://github.com/huggingface/AnyLanguageModel)，只连接云端提供商（OpenAI / Anthropic），**不含任何本地模型**。

```
iOS 17+ · SwiftUI · SwiftData · Xcode 26.4+（Swift 6.3 工具链）
```

![Lumen 在 iPhone 17 Pro / iOS 26.5 模拟器上的首屏（CI 实机截图）](docs/launch.png)

## 功能

- **对话**：流式输出、停止生成、Markdown 渲染（标题/列表/引用/表格/代码块/链接/粗斜体/删除线）、一键复制、token 用量提示。
- **多云接入**：OpenAI（GPT 系列）与 Anthropic（Claude 系列）直接用各自官方 API，请求从设备直连，费用记在用户自己的账户。
- **自带 Key**：API Key 只存 Keychain（`kSecAttrAccessibleAfterFirstUnlock`），不进 UserDefaults、不进 SwiftData、不打日志、不经过任何第三方后端。
- **模型选择**：每个对话独立选择提供商与模型；内置精选清单开箱可用，填写 Key 后可一键从 `/v1/models` 拉取服务端最新列表（失败自动回退内置清单）。
- **会话管理**：SwiftData 持久化，侧滑删除，自动用首条消息生成标题，相对时间显示。
- **每个对话独立参数**：系统提示词、temperature、最大输出 token。
- **Liquid Glass**：iOS 26 上气泡、输入栏、按钮使用真正的 `glassEffect(_:in:)`，操作按钮使用系统 `.glass` / `.glassProminent` 按钮样式，旧系统回退到系统材质；界面完全使用系统背景、系统字体与系统强调色，没有自定义背景图、渐变或光晕。
- **错误处理**：401/403/429/5xx/断网/超时/上下文超限等映射为可执行的中文提示。
- **无障碍与系统适配**：可交互元素 ≥44pt 命中区、图标按钮带中文 VoiceOver 标签、跟随 Dynamic Type 与深浅色、Reduce Motion 时关闭打字点/光标/滚动动画。

## 快速开始

1. 用 **Xcode 26.4 或更新版本** 打开 `Lumen.xcodeproj`（AnyLanguageModel 1.5.0 要求 Swift 6.3 工具链）。
2. 选中 `Lumen` target → Signing & Capabilities → 选择你自己的 Team（工程里没有写死 `DEVELOPMENT_TEAM`）。工程用 Swift 5 语言模式构建，避免手写代码在 Swift 6 严格并发下的误报。
3. 选择 iOS 17+ 模拟器或真机运行。首次启动会提示配置 API Key。
4. 在「设置」中粘贴 OpenAI 或 Anthropic 的 Key，保存后即可开始对话。Key 的自助获取入口在设置页有链接。

> 也可以在对话内点模型胶囊 → 右上角刷新按钮，从服务商拉取当前账号可用的模型列表。

## 云端构建与测试（CI）

仓库接入了 [wenjinliuu/ios-ci-workflows](https://github.com/wenjinliuu/ios-ci-workflows) 的 **等级 1 · Build & Test**：

- push 或开 PR 后，GitHub Actions 会自动编译 `Lumen` 并跑 `LumenTests` 里的单元测试；改动只涉及 Markdown/docs 的提交会被跳过。
- 测试报告、失败原因和录屏都看 PR/commit 上的 CI 报告（本机没有 Xcode，不在本地编译）。
- 需要手动跑时，在 Actions 页面选 `Build & Test` → `Run workflow`；`suite` 选 `fast`（默认）/ `ui` / `full`，需要重录快照再勾 `record_snapshots`。
- 配置在 `.ios-ci.yml`（工程、scheme、工具链版本），入口是 `.github/workflows/build-test.yml`（已 pin 到 release commit `df71d60` / v1.1.0）。协约见 `AGENTS.md`。

最近一次运行（`master`）：33 个单元测试全部通过，CI 同时完成了无签名编译、模拟器启动截图与无障碍树采集。升级 CI 时的协约（新功能带测试、删测试要写理由、界面改动先录快照）见 `AGENTS.md`。

## 构建 IPA（未签名）

仓库里没有 Apple 签名证书，所以 CI 产出的是**未签名 IPA**，不能直接双击安装：

1. GitHub → Actions → **Build IPA** → `Run workflow`（配置默认 `Release`）。
2. 跑完后下载 artifact `Lumen-unsigned-ipa`，里面是 `Lumen-unsigned.ipa`（`Payload/Lumen.app`，arm64，iOS 17.0+）。
3. 用 Sideloadly / AltStore 等工具，以你自己的 Apple ID 免费重签名后安装到设备（免费账号有效期 7 天，需要开发者模式）。
4. 想要真正可分发的 IPA / TestFlight，需要 Apple Developer 证书与 App Store Connect 密钥，接入等级 2（签名 + 上传）后才能由 CI 直接产出。

构建任务：<https://github.com/H18078/Lumen/actions/workflows/build-ipa.yml>

## 目录结构

```
Lumen/
├── LumenApp.swift              # App 入口：ModelContainer、环境注入
├── Models/
│   ├── Conversation.swift      # SwiftData 模型 + 展示/排序派生属性
│   └── ChatMessage.swift       # 消息模型 + 追加逻辑
├── Core/
│   ├── ChatEngine.swift        # AnyLanguageModel 封装：流式事件、用量、取消
│   ├── AppSettings.swift       # 偏好（UserDefaults）+ Key 生命周期（Keychain）
│   ├── Keychain.swift          # Security 框架薄封装
│   ├── ModelDirectory.swift    # /v1/models 拉取 + 回退
│   ├── ProviderCatalog.swift   # 提供商元数据与内置模型清单
│   └── ErrorPresenter.swift    # 错误 → 中文可操作提示
├── DesignSystem/
│   ├── Theme.swift             # 尺寸与字体度量
│   ├── GlassSurface.swift      # Liquid Glass / 材质降级（唯一可用性分界点）
│   ├── Components.swift        # 玻璃卡片、区块标题等
│   └── MarkdownView.swift      # 轻量 Markdown 渲染器
├── Features/
│   ├── Conversations/          # 对话列表
│   ├── Chat/                   # 聊天页、气泡、输入栏、模型选择、对话设置
│   └── Settings/               # 全局设置、API Key 管理
├── Assets.xcassets/            # AppIcon、AccentColor
└── docs/ios26-liquid-glass-api.md   # Liquid Glass API 速查（研究笔记）

LumenTests/                      # 单元测试（CI 入口）
├── ChatEngineTests.swift        # Transcript 组装、temperature 夹取
├── ConversationStoreTests.swift # SwiftData 持久化/级联/标题
├── ProviderCatalogTests.swift   # 模型清单与展示名
├── AppSettingsTests.swift       # 偏好校验与持久化
└── ErrorPresenterTests.swift    # 错误 → 中文提示

.ios-ci.yml                      # CI 配置（工程/scheme/工具链）
.github/workflows/build-test.yml # CI 入口（pin 到 ios-ci-workflows release）
AGENTS.md                        # 协作约定（测试、快照、部署规则）
scripts/make_app_icon.py         # 可复现地生成 App 图标
```

## 架构

```
ConversationListView ──► ChatView ──► ChatEngine ──► AnyLanguageModel
      (SwiftData)          (SwiftUI)    (流式事件)      ├── OpenAILanguageModel
                                                        └── AnthropicLanguageModel
```

- `ChatEngine` 把持久化的 `Conversation` 转成 `Transcript`（历史 + 系统提示词），用 `LanguageModelSession(model:tools:transcript:)` 重建会话，再 `streamResponse(to:options:)` 流式返回。
- 每个事件是 `.token(String)` / `.usage(input:output:)` / `.finished`，流结束用 `AsyncThrowingStream` 的 continuation 收尾，用户点「停止」时取消 Task 并保留已生成的部分内容。
- 视图层只依赖 `AppSettings`（`@Observable`）与 `ModelDirectory`（`@Observable`），通过 environment 注入；模型默认可在运行时切换。

## Liquid Glass 说明

- iOS 26：`GlassSurface` 使用 `View.glassEffect(_:in:)`，输入栏与可点卡片用 `.interactive()`；欢迎页与设置页的主按钮使用系统 `.buttonStyle(.glass)` / `.buttonStyle(.glassProminent)`。
- iOS 17–25：同一套视图自动回退到 `.ultraThinMaterial` + 细描边，圆角与间距完全一致，因此不会出现两套布局。
- 所有 `26.0` API 都集中在 `GlassSurface.swift` 与两个 `#available` 分支里，想调整视觉只需改这一处。
- 更完整的 API 速查（含 `Glass`、`ConcentricRectangle`、`scrollEdgeEffectStyle` 等）见 [docs/ios26-liquid-glass-api.md](docs/ios26-liquid-glass-api.md)。

## 隐私

- 对话内容只会发送给用户所选的模型提供商（`api.openai.com` 或 `api.anthropic.com`）。
- Key 存于系统钥匙串；App 只读取是否存在用于 UI 状态，不写入日志、不上传。
- 清除 Key 会同时清空该提供商的模型缓存列表。

## 已知限制

- 本仓库在 Linux 上生成，**本地没有 Xcode 可用**；编译与测试以 CI 结果为准（见上一节）。代码按 iOS 17 + Xcode 26 SDK 的手写工程校验过结构，首次 CI 运行仍可能需要按编译器提示微调（最可能是个别 SDK 签名差异或 Swift 6 并发标注）。
- 未包含 App Store 签名用的 Team、隐私清单（PrivacyInfo.xcprivacy）与 TestFlight 分发（如需，可按 `ios-ci-workflows` 的等级 2 接入并配置对应 Secrets）。
- 没有实现多模态（图片/语音）、联网搜索与提示词库。
