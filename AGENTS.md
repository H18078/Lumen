# 仓库协作说明（Lumen）

本项目使用 [wenjinliuu/ios-ci-workflows](https://github.com/wenjinliuu/ios-ci-workflows) 编译和测试。
需要设计、改造 CI 或查询失败原因时，先安装并加载同名 skill：`npx skills add wenjinliuu/ios-ci-workflows`。

## 改代码

- 本机不跑 Xcode。改完 push，让 CI 编译测试，然后看 PR 或 commit 上的报告。
- 新功能必须带测试，CI 会检查。能用逻辑测试就不要用 UI 测试。
- UI 测试用 `waitForExistence` 等条件，不要用 `sleep`。录一次跑一次的演示视频不需要补测试。

## 改测试

CI 会审查测试的删除和修改。删测试只能在以下三种情况下进行：功能本身被删除、测试与其他测试完全重复、测试被更便宜的测试覆盖。三种情况都要在提交说明里写明。
改断言预期值不算"删测试"，但如果改的是与"正确行为"有关的断言，要在提交说明里说清为什么旧断言不对。

## 改界面（有共享快照时）

有意改变界面时，先勾 `record_snapshots` 跑一次，提交说明里列出改了哪些页面，等 CI 重新录制、前端重新渲染后再 push，避免每条 PR 都因快照不匹配失败。

## 分支与范围

- 每条 PR 跑快线；改动交互、关键流程或 UI 测试时，在合并前手动跑一次 `ui` 或 `full`。
- 部署只通过 `git push` 触发 CI 完成；本地不建归档、不上传，MCP 只用于只读排障。

## 项目情况

- App：Lumen，SwiftUI + Liquid Glass，iOS 17+。
- 工程：`Lumen.xcodeproj`，共享 scheme `Lumen`；测试 target `LumenTests`（宿主为 App 的单元测试）。
- CI 配置：`.ios-ci.yml`；入口：`.github/workflows/build-test.yml`（已 pin 到 ios-ci-workflows 的 release commit）。
- 没有 XcodeGen 或同步脚本，`sync_command` 与 `generate_command` 都是 `'true'`。
- 用到 CloudBase 的项目，先额外安装并加载 `cloudbase` skill。
