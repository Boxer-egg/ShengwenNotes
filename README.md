# 声文笔记 ShengwenNotes

iOS 实时录音转写笔记应用：录音的同时将语音实时转为文字，支持说话人标记与重命名、一键 AI 总结（关键词 + 待办事项），并可把待办直接写入系统提醒事项。

## 功能特性

- **实时录音转写**：基于 Speech 框架端侧识别（中文普通话），录音与转写共用一路音频流，转写文字实时上屏；识别任务到达系统时长上限后自动重启，支持长时间录音
- **录音与转写解耦**：语音识别不可用时仍正常保存录音，可稍后在详情页补转写
- **导入音频转写**：导入外部音频文件（如其他设备的录音），一键转写并按语句自动分段
- **说话人标记**：对话按说话人分气泡展示，支持重命名与合并（如「说话人 1」→「张三」）
- **历史记录**：录音会话持久化（Core Data），支持标题与对话内容全文搜索、滑动删除
- **AI 一键总结**：调用 OpenAI 兼容 API 提取关键词与结构化待办（负责人/截止时间），点击条目可跳转对话稿出处；API Key 存于系统钥匙串
- **Markdown 导出**：会话导出为带 YAML frontmatter 的 Markdown，兼容 Obsidian 等笔记工具
- **提醒事项联动**：待办事项一键写入系统提醒（EventKit）
- **隐私优先**：首次录音前知情提示；语音识别与音频文件均在设备本地处理，仅总结时的文本会发送到你指定的 AI 服务商

## 技术栈

| 模块 | 实现 |
|------|------|
| UI | SwiftUI（iOS 16+） |
| 语音识别 | Speech（`SFSpeechRecognizer`，端侧识别） |
| 音频采集 | AVFoundation（`AVAudioEngine` 同时喂识别请求与写 m4a 文件） |
| 持久化 | Core Data |
| AI 总结 | OpenAI 兼容 Chat Completions API（URLSession） |
| 密钥存储 | Keychain |
| 工程管理 | XcodeGen（`project.yml`） |

## 构建运行

前置条件：Xcode 15+、iOS 16+ 真机或模拟器（语音识别建议真机）。

```bash
# 如修改了 project.yml，重新生成工程（需 brew install xcodegen）
xcodegen generate

# 打开工程
open ShengwenNotes.xcodeproj
```

或直接命令行构建：

```bash
xcodebuild -project ShengwenNotes.xcodeproj -scheme ShengwenNotes \
  -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO build
```

## 使用说明

1. **设置页**填入 AI 的 API Key / Base URL / 模型名称（不配置则仅无 AI 总结功能）
2. **首页**点击「开始实时聆听」，授权麦克风与语音识别权限后开始录音转写
3. 点击气泡中的说话人名称可重命名或合并；点击「结束录音」保存会话
4. **历史页**支持搜索标题与对话内容；右上角可导入外部音频文件
5. **详情页**右上角菜单：一键总结（点击关键词/待办可跳转对话出处）、导出 Markdown、对未转写录音补转写

## 目录结构

```
ShengwenNotes/
├── Core/               # 错误定义、Core Data 栈、Keychain、工具函数
├── Services/           # 转写（含录音）/ 说话人标记 / AI 总结服务（协议 + 实现）
├── Views/              # 首页、实时转写、历史列表/详情、设置及各组件
└── ShengwenNotesApp.swift
ShengwenNotesTests/     # 单元测试（服务层与持久层）
```

## 权限说明

| 权限 | 用途 |
|------|------|
| 麦克风 | 录音与实时转写 |
| 语音识别 | 设备端语音转文字 |
| 提醒事项 | 将 AI 提取的待办写入系统提醒 |
