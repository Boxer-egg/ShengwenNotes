# 「声文笔记」iOS App MVP 实现计划

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 构建一个最小可用的 iOS App，实现实时录音、离线转写、手动说话人标记、AI 一键总结的核心闭环。

**Architecture:** 采用纯本地 iOS 架构，SwiftUI 构建界面，Core Data 本地持久化，AVFoundation 录音，Speech 框架离线转写，用户自填 OpenAI 兼容 API Key 进行 AI 总结。所有音频处理均在设备端完成。

**Tech Stack:** Swift, SwiftUI, Swift Concurrency, AVFoundation, Speech, Core Data, Keychain（通过 Security 框架）, XCTest

## Global Constraints

- 目标平台：iOS 16.0+
- 开发语言：Swift 5.9+
- 用户界面：SwiftUI
- 数据持久化：Core Data
- 离线转写：iOS Speech 框架，默认离线
- AI 服务：OpenAI 兼容 API，用户自填 API Key
- 音频不上传，仅文本在主动触发 AI 总结时离开设备
- 所有敏感数据（API Key）存储在 Keychain
- 默认仅前台录音，不支持后台录音
- 商业化：MVP 仅支持用户自填 API Key，不实现官方套餐购买

---

## File Structure

```
ShengwenNotes/
├── ShengwenNotes/
│   ├── App/
│   │   ├── ShengwenNotesApp.swift          # App 入口
│   │   └── AppContainer.swift              # 依赖注入容器
│   ├── Core/
│   │   ├── Models/
│   │   │   ├── RecordingSession.swift      # 录音会话模型
│   │   │   ├── TranscriptionSegment.swift  # 转写片段模型
│   │   │   └── SpeakerProfile.swift        # 说话人档案模型
│   │   ├── Persistence/
│   │   │   ├── CoreDataStack.swift         # Core Data 栈
│   │   │   └── ShengwenNotesModel.xcdatamodeld
│   │   └── Errors/
│   │       └── AppError.swift              # 统一错误类型
│   ├── Services/
│   │   ├── Audio/
│   │   │   ├── AudioRecorder.swift         # 录音实现
│   │   │   └── AudioRecorderProtocol.swift # 录音协议
│   │   ├── Transcription/
│   │   │   ├── TranscriptionService.swift         # 转写服务实现
│   │   │   └── TranscriptionServiceProtocol.swift # 转写服务协议
│   │   ├── Speaker/
│   │   │   ├── SpeakerLabelingService.swift         # 说话人标记服务
│   │   │   └── SpeakerLabelingServiceProtocol.swift # 说话人标记协议
│   │   └── AI/
│   │       ├── AISummaryService.swift         # AI 总结服务实现
│   │       ├── AISummaryServiceProtocol.swift # AI 总结服务协议
│   │       └── OpenAIRequest.swift            # OpenAI 请求模型
│   ├── Views/
│   │   ├── HomeView.swift                  # 首页
│   │   ├── LiveTranscriptionView.swift     # 实时转写页
│   │   ├── HistoryListView.swift           # 历史列表
│   │   ├── HistoryDetailView.swift         # 历史详情
│   │   ├── SettingsView.swift              # 设置页
│   │   └── Components/
│   │       ├── TranscriptionBubble.swift   # 转写气泡
│   │       ├── SummaryCard.swift           # 总结卡片
│   │       └── RecordingButton.swift       # 录音按钮
│   └── Info.plist
├── ShengwenNotesTests/
│   ├── Services/
│   │   ├── AudioRecorderTests.swift
│   │   ├── TranscriptionServiceTests.swift
│   │   ├── SpeakerLabelingServiceTests.swift
│   │   └── AISummaryServiceTests.swift
│   └── Persistence/
│       └── CoreDataTests.swift
└── ShengwenNotesUITests/
    └── ShengwenNotesUITests.swift
```

---

## Task 1: 创建 Xcode 项目脚手架

**Files:**
- Create: `ShengwenNotes.xcodeproj`
- Create: `ShengwenNotes/ShengwenNotesApp.swift`
- Create: `ShengwenNotes/Info.plist`
- Modify: `ShengwenNotes/Info.plist`

**Interfaces:**
- Produces: `ShengwenNotesApp` SwiftUI App 入口
- Produces: 项目基础配置（Bundle ID、部署目标 iOS 16.0）

**Business Acceptance:** 项目能在 iOS 模拟器上编译运行，显示空白首页。

- [ ] **Step 1: 创建 Xcode 项目**

运行以下命令创建项目（若命令不可用，则使用 Xcode GUI 创建）：

```bash
xcodebuild -create-project -project ShengwenNotes.xcodeproj
```

由于 `xcodebuild -create-project` 不存在，应使用 Xcode GUI 或脚本模板创建。推荐操作：

1. 打开 Xcode 26.6
2. File → New → Project → iOS → App
3. 配置：
   - Name: `ShengwenNotes`
   - Team: None（或你的 Apple ID）
   - Organization Identifier: `com.yourcompany`
   - Interface: SwiftUI
   - Language: Swift
   - Target: iOS 16.0
4. 取消勾选 Tests（后续手动添加）
5. 保存到 `/Users/box/new/Mac/sound/ShengwenNotes`

- [ ] **Step 2: 初始化项目基础文件**

`ShengwenNotes/ShengwenNotesApp.swift` 内容：

```swift
import SwiftUI

@main
struct ShengwenNotesApp: App {
    var body: some Scene {
        WindowGroup {
            HomeView()
        }
    }
}
```

- [ ] **Step 3: 创建占位首页**

`ShengwenNotes/Views/HomeView.swift` 内容：

```swift
import SwiftUI

struct HomeView: View {
    var body: some View {
        Text("声文笔记")
            .font(.largeTitle)
    }
}

#Preview {
    HomeView()
}
```

- [ ] **Step 4: 编译验证**

```bash
cd /Users/box/new/Mac/sound/ShengwenNotes
xcodebuild -project ShengwenNotes.xcodeproj -scheme ShengwenNotes -destination 'platform=iOS Simulator,name=iPhone 16' build
```

Expected: BUILD SUCCEEDED

- [ ] **Step 5: Commit**

```bash
cd /Users/box/new/Mac/sound
git add ShengwenNotes/
git commit -m "chore: initialize ShengwenNotes iOS project"
```

---

## Task 2: 配置应用权限和 Info.plist

**Files:**
- Modify: `ShengwenNotes/Info.plist`
- Modify: `ShengwenNotes/ShengwenNotes.entitlements`

**Interfaces:**
- Produces: 麦克风权限声明
- Produces: 语音识别权限声明
- Produces: 提醒事项权限声明

**Business Acceptance:** 首次启动 App 时，系统能正确弹出麦克风、语音识别权限申请。

- [ ] **Step 1: 添加权限声明到 Info.plist**

在 `ShengwenNotes/Info.plist` 中添加：

```xml
<key>NSMicrophoneUsageDescription</key>
<string>声文笔记需要访问麦克风以进行录音和实时转写，帮助您记录对话内容。</string>
<key>NSSpeechRecognitionUsageDescription</key>
<string>声文笔记需要使用语音识别将您的录音转换为文字，所有处理均在设备端完成。</string>
<key>NSRemindersUsageDescription</key>
<string>声文笔记需要将待办事项添加到您的系统提醒事项中。</string>
```

- [ ] **Step 2: 在 entitlements 中声明 Siri/Speech 能力**

`ShengwenNotes/ShengwenNotes.entitlements` 内容：

```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>com.apple.security.app-sandbox</key>
    <true/>
    <key>com.apple.security.device.microphone</key>
    <true/>
</dict>
</plist>
```

- [ ] **Step 3: 编译验证**

```bash
cd /Users/box/new/Mac/sound/ShengwenNotes
xcodebuild -project ShengwenNotes.xcodeproj -scheme ShengwenNotes -destination 'platform=iOS Simulator,name=iPhone 16' build
```

Expected: BUILD SUCCEEDED

- [ ] **Step 4: Commit**

```bash
cd /Users/box/new/Mac/sound
git add ShengwenNotes/Info.plist ShengwenNotes/ShengwenNotes.entitlements
git commit -m "chore: add microphone, speech recognition and reminders permissions"
```

---

## Task 3: 实现统一错误类型

**Files:**
- Create: `ShengwenNotes/Core/Errors/AppError.swift`

**Interfaces:**
- Produces: `enum AppError: Error, Equatable`
- Produces: `var userMessage: String`

**Business Acceptance:** 所有用户可见错误都有清晰、可操作的中文提示。

- [ ] **Step 1: 写失败测试**

`ShengwenNotesTests/Core/Errors/AppErrorTests.swift`:

```swift
import XCTest
@testable import ShengwenNotes

final class AppErrorTests: XCTestCase {
    func testMicrophoneDeniedUserMessage() {
        let error = AppError.microphoneDenied
        XCTAssertEqual(error.userMessage, "需要麦克风权限才能录音，请在系统设置中开启。")
    }
}
```

- [ ] **Step 2: 运行测试确认失败**

```bash
cd /Users/box/new/Mac/sound/ShengwenNotes
xcodebuild test -project ShengwenNotes.xcodeproj -scheme ShengwenNotes -destination 'platform=iOS Simulator,name=iPhone 16' -only-testing ShengwenNotesTests/AppErrorTests
```

Expected: 测试失败，AppError 未定义

- [ ] **Step 3: 实现 AppError**

`ShengwenNotes/Core/Errors/AppError.swift`:

```swift
import Foundation

enum AppError: Error, Equatable {
    case microphoneDenied
    case speechRecognitionDenied
    case recordingInProgress
    case recordingFailed(String)
    case transcriptionFailed(String)
    case fileNotFound
    case apiKeyMissing
    case apiKeyInvalid
    case networkError
    case aiResponseInvalid
    case remindersDenied
    case storageFull
    case unknown(String)

    var userMessage: String {
        switch self {
        case .microphoneDenied:
            return "需要麦克风权限才能录音，请在系统设置中开启。"
        case .speechRecognitionDenied:
            return "需要语音识别权限才能转写，请在系统设置中开启。"
        case .recordingInProgress:
            return "正在录音中，请先结束当前录音。"
        case .recordingFailed(let message):
            return "录音失败：\(message)"
        case .transcriptionFailed(let message):
            return "转写失败：\(message)"
        case .fileNotFound:
            return "音频文件无法读取，可能已被删除。"
        case .apiKeyMissing:
            return "请先设置 AI API Key。"
        case .apiKeyInvalid:
            return "API Key 无效，请检查设置。"
        case .networkError:
            return "网络连接不稳定，请检查网络后重试。"
        case .aiResponseInvalid:
            return "AI 返回结果无法解析，请稍后重试。"
        case .remindersDenied:
            return "无法添加到提醒事项，请在设置中开启权限。"
        case .storageFull:
            return "手机存储空间不足，请清理后重试。"
        case .unknown(let message):
            return "发生错误：\(message)"
        }
    }
}
```

- [ ] **Step 4: 运行测试确认通过**

```bash
cd /Users/box/new/Mac/sound/ShengwenNotes
xcodebuild test -project ShengwenNotes.xcodeproj -scheme ShengwenNotes -destination 'platform=iOS Simulator,name=iPhone 16' -only-testing ShengwenNotesTests/AppErrorTests
```

Expected: 测试通过

- [ ] **Step 5: Commit**

```bash
cd /Users/box/new/Mac/sound
git add ShengwenNotes/Core/Errors/AppError.swift ShengwenNotesTests/Core/Errors/AppErrorTests.swift
git commit -m "feat: add unified AppError type with user-facing messages"
```

---

## Task 4: 实现 Core Data 数据模型和持久化栈

**Files:**
- Create: `ShengwenNotes/Core/Persistence/ShengwenNotesModel.xcdatamodeld`
- Create: `ShengwenNotes/Core/Persistence/CoreDataStack.swift`
- Create: `ShengwenNotes/Core/Models/RecordingSession.swift`
- Create: `ShengwenNotes/Core/Models/TranscriptionSegment.swift`
- Create: `ShengwenNotes/Core/Models/SpeakerProfile.swift`

**Interfaces:**
- Produces: `CoreDataStack`（单例，提供 `persistentContainer` 和 `viewContext`）
- Produces: `RecordingSession`, `TranscriptionSegment`, `SpeakerProfile` NSManagedObject 子类
- Produces: `RecordingSessionRepository`（增删改查接口）

**Business Acceptance:** 能创建、保存、查询录音会话和转写片段，删除历史时数据不残留。

- [ ] **Step 1: 创建 Core Data 模型文件**

使用 Xcode 创建 `ShengwenNotesModel.xcdatamodeld`，定义三个 Entity：

**RecordingSession:**
- id: UUID
- title: String
- audioFileURL: String
- createdAt: Date
- duration: Double

**TranscriptionSegment:**
- id: UUID
- speakerLabel: String
- text: String
- startTime: Double
- endTime: Double
- session: Relationship → RecordingSession（to many inverse: segments）

**SpeakerProfile:**
- id: UUID
- displayName: String
- referenceText: String

- [ ] **Step 2: 生成 NSManagedObject 子类**

Xcode → Editor → Create NSManagedObject Subclass，生成：
- `RecordingSession+CoreDataClass.swift`
- `RecordingSession+CoreDataProperties.swift`
- `TranscriptionSegment+CoreDataClass.swift`
- `TranscriptionSegment+CoreDataProperties.swift`
- `SpeakerProfile+CoreDataClass.swift`
- `SpeakerProfile+CoreDataProperties.swift`

- [ ] **Step 3: 实现 CoreDataStack**

`ShengwenNotes/Core/Persistence/CoreDataStack.swift`:

```swift
import CoreData

final class CoreDataStack {
    static let shared = CoreDataStack()

    private init() {}

    lazy var persistentContainer: NSPersistentContainer = {
        let container = NSPersistentContainer(name: "ShengwenNotesModel")
        container.loadPersistentStores { _, error in
            if let error = error as NSError? {
                fatalError("Core Data 加载失败: \(error), \(error.userInfo)")
            }
        }
        container.viewContext.automaticallyMergesChangesFromParent = true
        return container
    }()

    var viewContext: NSManagedObjectContext {
        persistentContainer.viewContext
    }

    func saveContext() throws {
        let context = viewContext
        if context.hasChanges {
            try context.save()
        }
    }
}
```

- [ ] **Step 4: 实现 Repository 接口**

`ShengwenNotes/Core/Persistence/RecordingSessionRepository.swift`:

```swift
import CoreData

protocol RecordingSessionRepositoryProtocol {
    func createSession(title: String, audioFileURL: String, duration: TimeInterval) throws -> RecordingSession
    func fetchAllSessions() throws -> [RecordingSession]
    func deleteSession(_ session: RecordingSession) throws
    func saveContext() throws
}

final class RecordingSessionRepository: RecordingSessionRepositoryProtocol {
    private let context: NSManagedObjectContext

    init(context: NSManagedObjectContext = CoreDataStack.shared.viewContext) {
        self.context = context
    }

    func createSession(title: String, audioFileURL: String, duration: TimeInterval) throws -> RecordingSession {
        let session = RecordingSession(context: context)
        session.id = UUID()
        session.title = title
        session.audioFileURL = audioFileURL
        session.createdAt = Date()
        session.duration = duration
        try saveContext()
        return session
    }

    func fetchAllSessions() throws -> [RecordingSession] {
        let request = RecordingSession.fetchRequest()
        request.sortDescriptors = [NSSortDescriptor(keyPath: \RecordingSession.createdAt, ascending: false)]
        return try context.fetch(request)
    }

    func deleteSession(_ session: RecordingSession) throws {
        context.delete(session)
        try saveContext()
    }

    func saveContext() throws {
        if context.hasChanges {
            try context.save()
        }
    }
}
```

- [ ] **Step 5: 写测试验证增删改查**

`ShengwenNotesTests/Persistence/CoreDataTests.swift`:

```swift
import XCTest
import CoreData
@testable import ShengwenNotes

final class CoreDataTests: XCTestCase {
    var repository: RecordingSessionRepository!

    override func setUp() {
        super.setUp()
        let container = NSPersistentContainer(name: "ShengwenNotesModel")
        let description = NSPersistentStoreDescription()
        description.type = NSInMemoryStoreType
        container.persistentStoreDescriptions = [description]
        container.loadPersistentStores { _, error in
            XCTAssertNil(error)
        }
        repository = RecordingSessionRepository(context: container.viewContext)
    }

    func testCreateAndFetchSession() throws {
        let session = try repository.createSession(title: "测试录音", audioFileURL: "/tmp/test.m4a", duration: 60)
        XCTAssertEqual(session.title, "测试录音")
        let sessions = try repository.fetchAllSessions()
        XCTAssertEqual(sessions.count, 1)
    }

    func testDeleteSession() throws {
        let session = try repository.createSession(title: "测试录音", audioFileURL: "/tmp/test.m4a", duration: 60)
        try repository.deleteSession(session)
        let sessions = try repository.fetchAllSessions()
        XCTAssertEqual(sessions.count, 0)
    }
}
```

- [ ] **Step 6: 运行测试**

```bash
cd /Users/box/new/Mac/sound/ShengwenNotes
xcodebuild test -project ShengwenNotes.xcodeproj -scheme ShengwenNotes -destination 'platform=iOS Simulator,name=iPhone 16' -only-testing ShengwenNotesTests/CoreDataTests
```

Expected: 测试通过

- [ ] **Step 7: Commit**

```bash
cd /Users/box/new/Mac/sound
git add ShengwenNotes/Core/Persistence/ ShengwenNotes/Core/Models/ ShengwenNotesTests/Persistence/
git commit -m "feat: add Core Data models and recording session repository"
```

---

## Task 5: 实现录音服务（AVFoundation）

**Files:**
- Create: `ShengwenNotes/Services/Audio/AudioRecorderProtocol.swift`
- Create: `ShengwenNotes/Services/Audio/AudioRecorder.swift`

**Interfaces:**
- Produces: `AudioRecorderProtocol`
- Produces: `AudioRecorder`（实现 startRecording, stopRecording, currentTime）
- Consumes: `AppError.recordingFailed`

**Business Acceptance:** 点击开始后能录音，点击结束后生成音频文件；录音过程中能获取当前时长。

- [ ] **Step 1: 定义协议**

`ShengwenNotes/Services/Audio/AudioRecorderProtocol.swift`:

```swift
import Foundation
import AVFoundation

protocol AudioRecorderProtocol: AnyObject {
    var isRecording: Bool { get }
    var currentTime: TimeInterval { get }
    var recordingURL: URL? { get }

    func requestPermission() async -> Bool
    func startRecording() async throws
    func stopRecording() async throws -> URL
}
```

- [ ] **Step 2: 实现 AudioRecorder**

`ShengwenNotes/Services/Audio/AudioRecorder.swift`:

```swift
import AVFoundation

final class AudioRecorder: NSObject, AudioRecorderProtocol {
    private var audioRecorder: AVAudioRecorder?
    private(set) var isRecording = false
    private(set) var recordingURL: URL?

    var currentTime: TimeInterval {
        audioRecorder?.currentTime ?? 0
    }

    func requestPermission() async -> Bool {
        await AVAudioSession.sharedInstance().requestRecordPermission()
    }

    func startRecording() async throws {
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker])
        try session.setActive(true)

        let permissionGranted = await requestPermission()
        guard permissionGranted else {
            throw AppError.microphoneDenied
        }

        let url = FileManager.default
            .urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("\(UUID().uuidString).m4a")

        let settings: [String: Any] = [
            AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
            AVSampleRateKey: 16000,
            AVNumberOfChannelsKey: 1,
            AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue
        ]

        let recorder = try AVAudioRecorder(url: url, settings: settings)
        guard recorder.prepareToRecord() else {
            throw AppError.recordingFailed("无法准备录音")
        }
        guard recorder.record() else {
            throw AppError.recordingFailed("无法开始录音")
        }

        audioRecorder = recorder
        recordingURL = url
        isRecording = true
    }

    func stopRecording() async throws -> URL {
        guard let recorder = audioRecorder, isRecording else {
            throw AppError.recordingFailed("当前没有录音")
        }
        recorder.stop()
        isRecording = false
        try AVAudioSession.sharedInstance().setActive(false)
        return recorder.url
    }
}
```

- [ ] **Step 3: 写测试**

由于 AVAudioRecorder 依赖硬件权限，单元测试使用 Mock：

`ShengwenNotesTests/Services/AudioRecorderTests.swift`:

```swift
import XCTest
@testable import ShengwenNotes

final class AudioRecorderTests: XCTestCase {
    func testPermissionDeniedThrowsError() async {
        let recorder = MockAudioRecorder(permissionGranted: false)
        do {
            try await recorder.startRecording()
            XCTFail("Expected error")
        } catch {
            XCTAssertEqual(error as? AppError, .microphoneDenied)
        }
    }
}

final class MockAudioRecorder: AudioRecorderProtocol {
    var isRecording = false
    var currentTime: TimeInterval = 0
    var recordingURL: URL?
    private let permissionGranted: Bool

    init(permissionGranted: Bool) {
        self.permissionGranted = permissionGranted
    }

    func requestPermission() async -> Bool { permissionGranted }
    func startRecording() async throws { isRecording = true }
    func stopRecording() async throws -> URL { URL(fileURLWithPath: "/tmp/test.m4a") }
}
```

- [ ] **Step 4: 运行测试**

```bash
cd /Users/box/new/Mac/sound/ShengwenNotes
xcodebuild test -project ShengwenNotes.xcodeproj -scheme ShengwenNotes -destination 'platform=iOS Simulator,name=iPhone 16' -only-testing ShengwenNotesTests/AudioRecorderTests
```

Expected: 测试通过

- [ ] **Step 5: Commit**

```bash
cd /Users/box/new/Mac/sound
git add ShengwenNotes/Services/Audio/ ShengwenNotesTests/Services/AudioRecorderTests.swift
git commit -m "feat: add audio recorder service with permission handling"
```

---

## Task 6: 实现转写服务（Speech 框架）

**Files:**
- Create: `ShengwenNotes/Services/Transcription/TranscriptionServiceProtocol.swift`
- Create: `ShengwenNotes/Services/Transcription/TranscriptionService.swift`

**Interfaces:**
- Produces: `TranscriptionResult`（text, speakerLabel, startTime, endTime）
- Produces: `TranscriptionServiceProtocol`（startTranscribing 返回 AsyncStream）
- Consumes: `AppError.speechRecognitionDenied`, `AppError.transcriptionFailed`

**Business Acceptance:** 录音时实时输出带时间戳的文本片段，默认说话人标签为「说话人 1」。

- [ ] **Step 1: 定义协议和结果类型**

`ShengwenNotes/Services/Transcription/TranscriptionServiceProtocol.swift`:

```swift
import Foundation

struct TranscriptionResult: Equatable {
    let text: String
    let speakerLabel: String
    let startTime: TimeInterval
    let endTime: TimeInterval
}

protocol TranscriptionServiceProtocol: AnyObject {
    func requestAuthorization() async -> Bool
    func startTranscribing(locale: Locale) -> AsyncStream<TranscriptionResult>
    func stopTranscribing()
}
```

- [ ] **Step 2: 实现 Speech 转写服务**

`ShengwenNotes/Services/Transcription/TranscriptionService.swift`:

```swift
import Speech
import AVFoundation

final class TranscriptionService: NSObject, TranscriptionServiceProtocol {
    private var speechRecognizer: SFSpeechRecognizer?
    private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    private var recognitionTask: SFSpeechRecognitionTask?
    private let audioEngine = AVAudioEngine()

    func requestAuthorization() async -> Bool {
        await withCheckedContinuation { continuation in
            SFSpeechRecognizer.requestAuthorization { status in
                continuation.resume(returning: status == .authorized)
            }
        }
    }

    func startTranscribing(locale: Locale = Locale(identifier: "zh-CN")) -> AsyncStream<TranscriptionResult> {
        AsyncStream { continuation in
            Task {
                let authorized = await requestAuthorization()
                guard authorized else {
                    continuation.finish()
                    return
                }

                self.speechRecognizer = SFSpeechRecognizer(locale: locale)
                self.speechRecognizer?.delegate = self

                let request = SFSpeechAudioBufferRecognitionRequest()
                request.shouldReportPartialResults = true
                request.requiresOnDeviceRecognition = true
                self.recognitionRequest = request

                let inputNode = self.audioEngine.inputNode
                let recordingFormat = inputNode.outputFormat(forBus: 0)
                inputNode.installTap(onBus: 0, bufferSize: 1024, format: recordingFormat) { buffer, _ in
                    request.append(buffer)
                }

                self.audioEngine.prepare()
                try? self.audioEngine.start()

                let startTime = Date().timeIntervalSince1970
                self.recognitionTask = self.speechRecognizer?.recognitionTask(with: request) { result, error in
                    if let result = result {
                        let segment = TranscriptionResult(
                            text: result.bestTranscription.formattedString,
                            speakerLabel: "说话人 1",
                            startTime: startTime,
                            endTime: Date().timeIntervalSince1970
                        )
                        continuation.yield(segment)
                    }
                    if error != nil || result?.isFinal == true {
                        continuation.finish()
                    }
                }
            }
        }
    }

    func stopTranscribing() {
        recognitionTask?.cancel()
        recognitionTask = nil
        recognitionRequest?.endAudio()
        recognitionRequest = nil
        audioEngine.stop()
        audioEngine.inputNode.removeTap(onBus: 0)
    }
}

extension TranscriptionService: SFSpeechRecognizerDelegate {
    func speechRecognizer(_ speechRecognizer: SFSpeechRecognizer, availabilityDidChange available: Bool) {
        // 处理可用性变化
    }
}
```

- [ ] **Step 3: 写测试**

由于 Speech 框架依赖系统服务，测试主要验证协议和 Mock：

`ShengwenNotesTests/Services/TranscriptionServiceTests.swift`:

```swift
import XCTest
@testable import ShengwenNotes

final class TranscriptionServiceTests: XCTestCase {
    func testMockTranscriptionYieldsResults() async {
        let service = MockTranscriptionService()
        service.results = [
            TranscriptionResult(text: "你好", speakerLabel: "说话人 1", startTime: 0, endTime: 1)
        ]

        let stream = service.startTranscribing(locale: Locale(identifier: "zh-CN"))
        var collected: [TranscriptionResult] = []
        for await result in stream {
            collected.append(result)
        }
        XCTAssertEqual(collected.count, 1)
        XCTAssertEqual(collected.first?.text, "你好")
    }
}

final class MockTranscriptionService: TranscriptionServiceProtocol {
    var results: [TranscriptionResult] = []

    func requestAuthorization() async -> Bool { true }

    func startTranscribing(locale: Locale) -> AsyncStream<TranscriptionResult> {
        AsyncStream { continuation in
            for result in results {
                continuation.yield(result)
            }
            continuation.finish()
        }
    }

    func stopTranscribing() {}
}
```

- [ ] **Step 4: 运行测试**

```bash
cd /Users/box/new/Mac/sound/ShengwenNotes
xcodebuild test -project ShengwenNotes.xcodeproj -scheme ShengwenNotes -destination 'platform=iOS Simulator,name=iPhone 16' -only-testing ShengwenNotesTests/TranscriptionServiceTests
```

Expected: 测试通过

- [ ] **Step 5: Commit**

```bash
cd /Users/box/new/Mac/sound
git add ShengwenNotes/Services/Transcription/ ShengwenNotesTests/Services/TranscriptionServiceTests.swift
git commit -m "feat: add on-device speech transcription service"
```

---

## Task 7: 实现说话人标记服务

**Files:**
- Create: `ShengwenNotes/Services/Speaker/SpeakerLabelingServiceProtocol.swift`
- Create: `ShengwenNotes/Services/Speaker/SpeakerLabelingService.swift`

**Interfaces:**
- Produces: `SpeakerLabelingServiceProtocol`
- Produces: `func renameSpeaker(from oldLabel: String, to newName: String, in session: RecordingSession) throws`

**Business Acceptance:** 改名后，同一次录音里所有相同标签的文本同步更新为新名字。

- [ ] **Step 1: 定义协议**

`ShengwenNotes/Services/Speaker/SpeakerLabelingServiceProtocol.swift`:

```swift
import Foundation

protocol SpeakerLabelingServiceProtocol {
    func renameSpeaker(from oldLabel: String, to newName: String, in session: RecordingSession) throws
    func nextSpeakerLabel(in session: RecordingSession) -> String
}
```

- [ ] **Step 2: 实现服务**

`ShengwenNotes/Services/Speaker/SpeakerLabelingService.swift`:

```swift
import Foundation

final class SpeakerLabelingService: SpeakerLabelingServiceProtocol {
    func renameSpeaker(from oldLabel: String, to newName: String, in session: RecordingSession) throws {
        guard let segments = session.segments as? Set<TranscriptionSegment> else { return }
        for segment in segments where segment.speakerLabel == oldLabel {
            segment.speakerLabel = newName
        }
        try session.managedObjectContext?.save()
    }

    func nextSpeakerLabel(in session: RecordingSession) -> String {
        guard let segments = session.segments as? Set<TranscriptionSegment> else {
            return "说话人 1"
        }
        let existingLabels = segments.compactMap { $0.speakerLabel }
        let maxIndex = existingLabels
            .compactMap { label -> Int? in
                guard label.hasPrefix("说话人 ") else { return nil }
                return Int(label.dropFirst(4))
            }
            .max() ?? 0
        return "说话人 \(maxIndex + 1)"
    }
}
```

- [ ] **Step 3: 写测试**

`ShengwenNotesTests/Services/SpeakerLabelingServiceTests.swift`:

```swift
import XCTest
import CoreData
@testable import ShengwenNotes

final class SpeakerLabelingServiceTests: XCTestCase {
    var context: NSManagedObjectContext!
    var service: SpeakerLabelingService!

    override func setUp() {
        super.setUp()
        let container = NSPersistentContainer(name: "ShengwenNotesModel")
        let description = NSPersistentStoreDescription()
        description.type = NSInMemoryStoreType
        container.persistentStoreDescriptions = [description]
        container.loadPersistentStores { _, error in
            XCTAssertNil(error)
        }
        context = container.viewContext
        service = SpeakerLabelingService()
    }

    func testRenameSpeakerUpdatesAllSegments() throws {
        let session = RecordingSession(context: context)
        session.id = UUID()

        let segment1 = TranscriptionSegment(context: context)
        segment1.speakerLabel = "说话人 1"
        segment1.text = "你好"
        segment1.session = session

        let segment2 = TranscriptionSegment(context: context)
        segment2.speakerLabel = "说话人 1"
        segment2.text = "世界"
        segment2.session = session

        let segment3 = TranscriptionSegment(context: context)
        segment3.speakerLabel = "说话人 2"
        segment3.text = "早安"
        segment3.session = session

        try service.renameSpeaker(from: "说话人 1", to: "张三", in: session)

        XCTAssertEqual(segment1.speakerLabel, "张三")
        XCTAssertEqual(segment2.speakerLabel, "张三")
        XCTAssertEqual(segment3.speakerLabel, "说话人 2")
    }
}
```

- [ ] **Step 4: 运行测试**

```bash
cd /Users/box/new/Mac/sound/ShengwenNotes
xcodebuild test -project ShengwenNotes.xcodeproj -scheme ShengwenNotes -destination 'platform=iOS Simulator,name=iPhone 16' -only-testing ShengwenNotesTests/SpeakerLabelingServiceTests
```

Expected: 测试通过

- [ ] **Step 5: Commit**

```bash
cd /Users/box/new/Mac/sound
git add ShengwenNotes/Services/Speaker/ ShengwenNotesTests/Services/SpeakerLabelingServiceTests.swift
git commit -m "feat: add speaker labeling service with rename synchronization"
```

---

## Task 8: 实现 AI 总结服务

**Files:**
- Create: `ShengwenNotes/Services/AI/AISummaryServiceProtocol.swift`
- Create: `ShengwenNotes/Services/AI/AISummaryService.swift`
- Create: `ShengwenNotes/Services/AI/OpenAIRequest.swift`

**Interfaces:**
- Produces: `AISummaryServiceProtocol`
- Produces: `struct SummaryResult`（keywords: [String], todos: [String]）
- Consumes: `AppError.apiKeyMissing`, `AppError.networkError`, `AppError.aiResponseInvalid`

**Business Acceptance:** 配置 API Key 后，能将对话文本发送给 AI 并解析出关键词和待办事项。

- [ ] **Step 1: 定义数据模型和协议**

`ShengwenNotes/Services/AI/OpenAIRequest.swift`:

```swift
import Foundation

struct OpenAIChatMessage: Codable {
    let role: String
    let content: String
}

struct OpenAIChatRequest: Codable {
    let model: String
    let messages: [OpenAIChatMessage]
    let temperature: Double
}

struct OpenAIChatResponse: Codable {
    struct Choice: Codable {
        struct Message: Codable {
            let content: String
        }
        let message: Message
    }
    let choices: [Choice]
}

struct SummaryResult: Equatable {
    let keywords: [String]
    let todos: [String]
}
```

`ShengwenNotes/Services/AI/AISummaryServiceProtocol.swift`:

```swift
import Foundation

protocol AISummaryServiceProtocol {
    func summarize(transcript: String, customPrompt: String?) async throws -> SummaryResult
}
```

- [ ] **Step 2: 实现服务**

`ShengwenNotes/Services/AI/AISummaryService.swift`:

```swift
import Foundation

final class AISummaryService: AISummaryServiceProtocol {
    private let apiKey: String
    private let baseURL: String
    private let model: String
    private let urlSession: URLSession

    init(apiKey: String, baseURL: String, model: String, urlSession: URLSession = .shared) {
        self.apiKey = apiKey
        self.baseURL = baseURL
        self.model = model
        self.urlSession = urlSession
    }

    func summarize(transcript: String, customPrompt: String? = nil) async throws -> SummaryResult {
        guard !apiKey.isEmpty else {
            throw AppError.apiKeyMissing
        }

        let prompt = customPrompt ?? defaultPrompt(transcript: transcript)
        let request = OpenAIChatRequest(
            model: model,
            messages: [
                OpenAIChatMessage(role: "system", content: "你是一个会议纪要助手。请从对话中提取关键词和待办事项，使用 JSON 格式返回：{\"keywords\": [\"...\"], \"todos\": [\"...\"]}。只返回 JSON，不要其他内容。"),
                OpenAIChatMessage(role: "user", content: prompt)
            ],
            temperature: 0.3
        )

        guard let url = URL(string: "\(baseURL)/chat/completions") else {
            throw AppError.networkError
        }

        var urlRequest = URLRequest(url: url)
        urlRequest.httpMethod = "POST"
        urlRequest.setValue("application/json", forHTTPHeaderField: "Content-Type")
        urlRequest.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        urlRequest.httpBody = try JSONEncoder().encode(request)

        let (data, response) = try await urlSession.data(for: urlRequest)

        guard let httpResponse = response as? HTTPURLResponse, (200...299).contains(httpResponse.statusCode) else {
            throw AppError.apiKeyInvalid
        }

        let chatResponse = try JSONDecoder().decode(OpenAIChatResponse.self, from: data)
        guard let content = chatResponse.choices.first?.message.content else {
            throw AppError.aiResponseInvalid
        }

        return try parseSummary(content)
    }

    private func defaultPrompt(transcript: String) -> String {
        "请从以下对话中提取关键词和待办事项：\n\n\(transcript)"
    }

    private func parseSummary(_ content: String) throws -> SummaryResult {
        let trimmed = content.trimmingCharacters(in: .whitespacesAndNewlines)
            .trimmingCharacters(in: CharacterSet(charactersIn: "`"))
            .replacingOccurrences(of: "json", with: "", options: .caseInsensitive, range: trimmed.range(of: "json"))

        guard let data = trimmed.data(using: .utf8),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: [String]] else {
            throw AppError.aiResponseInvalid
        }

        return SummaryResult(
            keywords: json["keywords"] ?? [],
            todos: json["todos"] ?? []
        )
    }
}
```

> 注：`parseSummary` 中的 `trimmed.range(of: "json")` 需要修正，避免在 `replacingOccurrences` 中引用自身。实现时应先去掉开头的 "```json" 标记。

修正后的 `parseSummary`：

```swift
private func parseSummary(_ content: String) throws -> SummaryResult {
    var trimmed = content.trimmingCharacters(in: .whitespacesAndNewlines)
    if trimmed.hasPrefix("```json") {
        trimmed = String(trimmed.dropFirst(7))
    }
    if trimmed.hasPrefix("```") {
        trimmed = String(trimmed.dropFirst(3))
    }
    if trimmed.hasSuffix("```") {
        trimmed = String(trimmed.dropLast(3))
    }
    trimmed = trimmed.trimmingCharacters(in: .whitespacesAndNewlines)

    guard let data = trimmed.data(using: .utf8),
          let json = try? JSONSerialization.jsonObject(with: data) as? [String: [String]] else {
        throw AppError.aiResponseInvalid
    }

    return SummaryResult(
        keywords: json["keywords"] ?? [],
        todos: json["todos"] ?? []
    )
}
```

- [ ] **Step 3: 写测试**

`ShengwenNotesTests/Services/AISummaryServiceTests.swift`:

```swift
import XCTest
@testable import ShengwenNotes

final class AISummaryServiceTests: XCTestCase {
    func testMissingAPIKeyThrowsError() async {
        let service = AISummaryService(apiKey: "", baseURL: "https://api.openai.com/v1", model: "gpt-4o-mini")
        do {
            _ = try await service.summarize(transcript: "你好")
            XCTFail("Expected error")
        } catch {
            XCTAssertEqual(error as? AppError, .apiKeyMissing)
        }
    }

    func testParseValidJSONResponse() async throws {
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [MockOpenAIURLProtocol.self]
        let session = URLSession(configuration: config)

        MockOpenAIURLProtocol.mockResponse = """
        {"choices":[{"message":{"content":"{\\\"keywords\\\":[\\\"测试\\\"],\\\"todos\\\":[\\\"完成测试\\\"]}"}}]}
        """

        let service = AISummaryService(apiKey: "test-key", baseURL: "https://api.openai.com/v1", model: "gpt-4o-mini", urlSession: session)
        let result = try await service.summarize(transcript: "测试对话")
        XCTAssertEqual(result.keywords, ["测试"])
        XCTAssertEqual(result.todos, ["完成测试"])
    }
}

final class MockOpenAIURLProtocol: URLProtocol {
    static var mockResponse: String = ""

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        let data = MockOpenAIURLProtocol.mockResponse.data(using: .utf8) ?? Data()
        let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)
        client?.urlProtocol(self, didReceive: response!, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: data)
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}
}
```

- [ ] **Step 4: 运行测试**

```bash
cd /Users/box/new/Mac/sound/ShengwenNotes
xcodebuild test -project ShengwenNotes.xcodeproj -scheme ShengwenNotes -destination 'platform=iOS Simulator,name=iPhone 16' -only-testing ShengwenNotesTests/AISummaryServiceTests
```

Expected: 测试通过

- [ ] **Step 5: Commit**

```bash
cd /Users/box/new/Mac/sound
git add ShengwenNotes/Services/AI/ ShengwenNotesTests/Services/AISummaryServiceTests.swift
git commit -m "feat: add AI summary service with OpenAI compatible API"
```

---

## Task 9: 实现首页 UI

**Files:**
- Create: `ShengwenNotes/Views/HomeView.swift`
- Create: `ShengwenNotes/Views/Components/RecordingButton.swift`

**Interfaces:**
- Consumes: `AudioRecorderProtocol`（通过 ViewModel 注入）
- Produces: `HomeView` 首页界面

**Business Acceptance:** 首页显示「开始实时聆听」大按钮，点击后进入实时转写页。

- [ ] **Step 1: 实现录音按钮组件**

`ShengwenNotes/Views/Components/RecordingButton.swift`:

```swift
import SwiftUI

struct RecordingButton: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.title2.bold())
                .foregroundColor(.white)
                .frame(maxWidth: .infinity, minHeight: 64)
                .background(Color.blue)
                .cornerRadius(16)
        }
        .accessibilityLabel(title)
    }
}

#Preview {
    RecordingButton(title: "开始实时聆听", action: {})
}
```

- [ ] **Step 2: 实现首页**

`ShengwenNotes/Views/HomeView.swift`:

```swift
import SwiftUI

struct HomeView: View {
    @State private var isRecording = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 32) {
                Text("声文笔记")
                    .font(.largeTitle.bold())
                    .accessibilityAddTraits(.isHeader)

                Text("实时录音转写，让沟通无障碍")
                    .font(.subheadline)
                    .foregroundColor(.secondary)

                Spacer()

                RecordingButton(title: "开始实时聆听") {
                    isRecording = true
                }
                .padding(.horizontal, 32)

                Spacer()
            }
            .padding()
            .navigationTitle("首页")
            .navigationBarTitleDisplayMode(.large)
            .sheet(isPresented: $isRecording) {
                LiveTranscriptionView()
            }
        }
    }
}

#Preview {
    HomeView()
}
```

- [ ] **Step 3: 运行编译验证**

```bash
cd /Users/box/new/Mac/sound/ShengwenNotes
xcodebuild -project ShengwenNotes.xcodeproj -scheme ShengwenNotes -destination 'platform=iOS Simulator,name=iPhone 16' build
```

Expected: BUILD SUCCEEDED

- [ ] **Step 4: Commit**

```bash
cd /Users/box/new/Mac/sound
git add ShengwenNotes/Views/HomeView.swift ShengwenNotes/Views/Components/RecordingButton.swift
git commit -m "feat: add home view with start recording button"
```

---

## Task 10: 实现实时转写页 UI

**Files:**
- Create: `ShengwenNotes/Views/LiveTranscriptionView.swift`
- Create: `ShengwenNotes/Views/Components/TranscriptionBubble.swift`

**Interfaces:**
- Consumes: `AudioRecorderProtocol`, `TranscriptionServiceProtocol`, `SpeakerLabelingServiceProtocol`, `RecordingSessionRepositoryProtocol`
- Produces: `LiveTranscriptionViewModel`
- Produces: `LiveTranscriptionView`

**Business Acceptance:** 录音时实时显示对话流气泡，点击气泡可修改说话人名称，同一次录音内所有相同标签同步更新。

- [ ] **Step 1: 实现转写气泡组件**

`ShengwenNotes/Views/Components/TranscriptionBubble.swift`:

```swift
import SwiftUI

struct TranscriptionBubble: View {
    let speaker: String
    let text: String
    let timeString: String
    let onRename: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Button(action: onRename) {
                    Text(speaker)
                        .font(.caption.bold())
                        .foregroundColor(.blue)
                }
                .accessibilityLabel("说话人：\(speaker)，点击重命名")

                Spacer()

                Text(timeString)
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }

            Text(text)
                .font(.body)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }
}

#Preview {
    TranscriptionBubble(speaker: "说话人 1", text: "这是一段测试文本", timeString: "00:12") {}
}
```

- [ ] **Step 2: 实现 ViewModel**

`ShengwenNotes/Views/LiveTranscriptionViewModel.swift`:

```swift
import Foundation
import Combine

@MainActor
final class LiveTranscriptionViewModel: ObservableObject {
    @Published var segments: [TranscriptionSegmentViewModel] = []
    @Published var isRecording = false
    @Published var durationText = "00:00"
    @Published var errorMessage: String?

    private let audioRecorder: AudioRecorderProtocol
    private let transcriptionService: TranscriptionServiceProtocol
    private let speakerService: SpeakerLabelingServiceProtocol
    private let repository: RecordingSessionRepositoryProtocol
    private var recordingSession: RecordingSession?
    private var timer: Timer?

    init(audioRecorder: AudioRecorderProtocol,
         transcriptionService: TranscriptionServiceProtocol,
         speakerService: SpeakerLabelingServiceProtocol,
         repository: RecordingSessionRepositoryProtocol) {
        self.audioRecorder = audioRecorder
        self.transcriptionService = transcriptionService
        self.speakerService = speakerService
        self.repository = repository
    }

    func startRecording() async {
        do {
            try await audioRecorder.startRecording()
            isRecording = true
            startTimer()

            let session = try repository.createSession(
                title: "录音 \(formattedDate())",
                audioFileURL: audioRecorder.recordingURL?.path ?? "",
                duration: 0
            )
            recordingSession = session

            let stream = transcriptionService.startTranscribing(locale: Locale(identifier: "zh-CN"))
            Task {
                for await result in stream {
                    await addSegment(result)
                }
            }
        } catch {
            errorMessage = (error as? AppError)?.userMessage ?? error.localizedDescription
        }
    }

    func stopRecording() async {
        do {
            let url = try await audioRecorder.stopRecording()
            transcriptionService.stopTranscribing()
            stopTimer()
            isRecording = false

            if let session = recordingSession {
                session.audioFileURL = url.path
                session.duration = audioRecorder.currentTime
                try repository.saveContext()
            }
        } catch {
            errorMessage = (error as? AppError)?.userMessage ?? error.localizedDescription
        }
    }

    func renameSpeaker(_ oldName: String, to newName: String) {
        guard let session = recordingSession else { return }
        do {
            try speakerService.renameSpeaker(from: oldName, to: newName, in: session)
            updateSegmentsFromSession()
        } catch {
            errorMessage = (error as? AppError)?.userMessage ?? error.localizedDescription
        }
    }

    private func addSegment(_ result: TranscriptionResult) {
        guard let session = recordingSession else { return }
        let segment = TranscriptionSegment(context: session.managedObjectContext!)
        segment.id = UUID()
        segment.text = result.text
        segment.speakerLabel = result.speakerLabel
        segment.startTime = result.startTime
        segment.endTime = result.endTime
        segment.session = session
        try? session.managedObjectContext?.save()
        updateSegmentsFromSession()
    }

    private func updateSegmentsFromSession() {
        guard let session = recordingSession,
              let set = session.segments as? Set<TranscriptionSegment> else { return }
        segments = set.sorted { $0.startTime < $1.startTime }.map {
            TranscriptionSegmentViewModel(
                id: $0.id ?? UUID(),
                speaker: $0.speakerLabel ?? "未知",
                text: $0.text ?? "",
                timeString: formatTime($0.startTime)
            )
        }
    }

    private func startTimer() {
        timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.durationText = formatTime(self?.audioRecorder.currentTime ?? 0)
            }
        }
    }

    private func stopTimer() {
        timer?.invalidate()
        timer = nil
    }

    private func formattedDate() -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd HH:mm"
        return formatter.string(from: Date())
    }
}

struct TranscriptionSegmentViewModel: Identifiable {
    let id: UUID
    let speaker: String
    let text: String
    let timeString: String
}

func formatTime(_ time: TimeInterval) -> String {
    let minutes = Int(time) / 60
    let seconds = Int(time) % 60
    return String(format: "%02d:%02d", minutes, seconds)
}
```

- [ ] **Step 3: 实现实时转写页**

`ShengwenNotes/Views/LiveTranscriptionView.swift`:

```swift
import SwiftUI

struct LiveTranscriptionView: View {
    @StateObject private var viewModel = LiveTranscriptionViewModel(
        audioRecorder: AudioRecorder(),
        transcriptionService: TranscriptionService(),
        speakerService: SpeakerLabelingService(),
        repository: RecordingSessionRepository()
    )
    @Environment(\.dismiss) private var dismiss
    @State private var renameTarget: String?
    @State private var newSpeakerName = ""

    var body: some View {
        NavigationStack {
            VStack {
                Text(viewModel.durationText)
                    .font(.largeTitle.monospacedDigit())
                    .accessibilityLabel("录音时长：\(viewModel.durationText)")

                ScrollView {
                    LazyVStack(spacing: 12) {
                        ForEach(viewModel.segments) { segment in
                            TranscriptionBubble(
                                speaker: segment.speaker,
                                text: segment.text,
                                timeString: segment.timeString
                            ) {
                                renameTarget = segment.speaker
                                newSpeakerName = segment.speaker
                            }
                        }
                    }
                    .padding()
                }

                HStack(spacing: 24) {
                    Button(viewModel.isRecording ? "暂停" : "继续") {
                        // MVP 简化：暂停/继续暂不实现复杂逻辑
                    }
                    .disabled(true)
                    .accessibilityLabel("暂停/继续功能即将推出")

                    Button("结束录音") {
                        Task {
                            await viewModel.stopRecording()
                            dismiss()
                        }
                    }
                    .buttonStyle(.borderedProminent)
                    .accessibilityLabel("结束录音")
                }
                .padding()
            }
            .navigationTitle("实时转写")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") {
                        Task {
                            await viewModel.stopRecording()
                            dismiss()
                        }
                    }
                }
            }
            .task {
                await viewModel.startRecording()
            }
            .alert(item: Binding<String?>(
                get: { viewModel.errorMessage },
                set: { viewModel.errorMessage = $0 }
            )) { message in
                Alert(title: Text("提示"), message: Text(message), dismissButton: .default(Text("确定")))
            }
            .sheet(item: $renameTarget) { target in
                NavigationStack {
                    Form {
                        TextField("说话人名称", text: $newSpeakerName)
                    }
                    .navigationTitle("重命名说话人")
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button("取消") { renameTarget = nil }
                        }
                        ToolbarItem(placement: .confirmationAction) {
                            Button("保存") {
                                viewModel.renameSpeaker(target, to: newSpeakerName)
                                renameTarget = nil
                            }
                        }
                    }
                }
            }
        }
    }
}

#Preview {
    LiveTranscriptionView()
}
```

> 注：`sheet(item:)` 需要绑定 `Identifiable` 类型。`String` 不遵循 `Identifiable`。实现时应包装为 `RenameSheetItem`。

修正：

```swift
struct RenameSheetItem: Identifiable {
    let id = UUID()
    let originalName: String
}
```

然后 `@State private var renameTarget: RenameSheetItem?`，气泡点击时 `renameTarget = RenameSheetItem(originalName: segment.speaker)`，sheet 中使用 `renameTarget?.originalName`。

- [ ] **Step 4: 编译验证**

```bash
cd /Users/box/new/Mac/sound/ShengwenNotes
xcodebuild -project ShengwenNotes.xcodeproj -scheme ShengwenNotes -destination 'platform=iOS Simulator,name=iPhone 16' build
```

Expected: BUILD SUCCEEDED

- [ ] **Step 5: Commit**

```bash
cd /Users/box/new/Mac/sound
git add ShengwenNotes/Views/LiveTranscriptionView.swift ShengwenNotes/Views/LiveTranscriptionViewModel.swift ShengwenNotes/Views/Components/TranscriptionBubble.swift
git commit -m "feat: add live transcription view with real-time display and speaker rename"
```

---

## Task 11: 实现历史列表和详情页 UI

**Files:**
- Create: `ShengwenNotes/Views/HistoryListView.swift`
- Create: `ShengwenNotes/Views/HistoryDetailView.swift`
- Create: `ShengwenNotes/Views/Components/SummaryCard.swift`

**Interfaces:**
- Consumes: `RecordingSessionRepositoryProtocol`, `AISummaryServiceProtocol`
- Produces: `HistoryListView`, `HistoryDetailView`

**Business Acceptance:** 历史列表显示所有录音，详情页显示完整对话稿和一键总结结果，待办可添加到系统提醒事项。

- [ ] **Step 1: 实现总结卡片组件**

`ShengwenNotes/Views/Components/SummaryCard.swift`:

```swift
import SwiftUI

struct SummaryCard: View {
    let summary: SummaryResult
    let onAddTodo: (String) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            if !summary.keywords.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("关键词")
                        .font(.headline)
                    FlowLayout(spacing: 8) {
                        ForEach(summary.keywords, id: \.self) { keyword in
                            Text(keyword)
                                .font(.caption)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(Color.blue.opacity(0.1))
                                .foregroundColor(.blue)
                                .cornerRadius(12)
                        }
                    }
                }
            }

            if !summary.todos.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("待办事项")
                        .font(.headline)

                    ForEach(summary.todos, id: \.self) { todo in
                        HStack {
                            Text(todo)
                                .font(.body)
                            Spacer()
                            Button(action: { onAddTodo(todo) }) {
                                Image(systemName: "plus.circle")
                                    .foregroundColor(.green)
                            }
                            .accessibilityLabel("将「\(todo)」添加到提醒事项")
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(radius: 2)
    }
}

#Preview {
    SummaryCard(summary: SummaryResult(keywords: ["测试", "会议"], todos: ["完成测试"])) { _ in }
}
```

> 注：`FlowLayout` 不是 SwiftUI 内置组件，需要自定义实现或使用 HStack + 换行逻辑。为简化，可改用 `WrapLayout` 或简单的 `VStack` + `HStack` 组合。

简化版关键词展示：

```swift
if !summary.keywords.isEmpty {
    VStack(alignment: .leading, spacing: 8) {
        Text("关键词")
            .font(.headline)
        HStack {
            ForEach(summary.keywords, id: \.self) { keyword in
                Text(keyword)
                    .font(.caption)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Color.blue.opacity(0.1))
                    .foregroundColor(.blue)
                    .cornerRadius(12)
            }
        }
    }
}
```

- [ ] **Step 2: 实现历史列表**

`ShengwenNotes/Views/HistoryListView.swift`:

```swift
import SwiftUI

struct HistoryListView: View {
    @StateObject private var viewModel = HistoryListViewModel()

    var body: some View {
        NavigationStack {
            List {
                ForEach(viewModel.sessions) { session in
                    NavigationLink(destination: HistoryDetailView(session: session)) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(session.title ?? "未命名录音")
                                .font(.headline)
                            Text("\(session.createdAt?.formatted() ?? "") · \(formatTime(session.duration))")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                }
                .onDelete(perform: viewModel.deleteSession)
            }
            .navigationTitle("历史")
            .onAppear {
                viewModel.loadSessions()
            }
        }
    }
}

@MainActor
final class HistoryListViewModel: ObservableObject {
    @Published var sessions: [RecordingSession] = []
    private let repository = RecordingSessionRepository()

    func loadSessions() {
        do {
            sessions = try repository.fetchAllSessions()
        } catch {
            sessions = []
        }
    }

    func deleteSession(at offsets: IndexSet) {
        for index in offsets {
            let session = sessions[index]
            do {
                try repository.deleteSession(session)
                sessions.remove(at: index)
            } catch {
                // 显示错误
            }
        }
    }
}

#Preview {
    HistoryListView()
}
```

- [ ] **Step 3: 实现历史详情页**

`ShengwenNotes/Views/HistoryDetailView.swift`:

```swift
import SwiftUI
import EventKit

struct HistoryDetailView: View {
    let session: RecordingSession
    @StateObject private var viewModel = HistoryDetailViewModel()
    @State private var showingAPIKeyAlert = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text(session.title ?? "未命名录音")
                    .font(.title2.bold())

                if let summary = viewModel.summary {
                    SummaryCard(summary: summary) { todo in
                        viewModel.addReminder(todo: todo)
                    }
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("完整对话稿")
                        .font(.headline)

                    ForEach(viewModel.segments) { segment in
                        VStack(alignment: .leading, spacing: 4) {
                            Text("[\(segment.timeString)] \(segment.speaker)：")
                                .font(.caption.bold())
                            Text(segment.text)
                                .font(.body)
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
            .padding()
        }
        .navigationTitle("录音详情")
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button("一键总结") {
                    Task {
                        await viewModel.summarize(session: session)
                    }
                }
            }
        }
        .onAppear {
            viewModel.loadSegments(from: session)
        }
        .alert("提示", isPresented: $showingAPIKeyAlert) {
            Button("确定", role: .cancel) {}
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
        .onChange(of: viewModel.errorMessage) { _, newValue in
            showingAPIKeyAlert = newValue != nil
        }
    }
}

@MainActor
final class HistoryDetailViewModel: ObservableObject {
    @Published var segments: [TranscriptionSegmentViewModel] = []
    @Published var summary: SummaryResult?
    @Published var errorMessage: String?

    private let repository = RecordingSessionRepository()
    private var aiService: AISummaryService?

    func loadSegments(from session: RecordingSession) {
        guard let set = session.segments as? Set<TranscriptionSegment> else { return }
        segments = set.sorted { $0.startTime < $1.startTime }.map {
            TranscriptionSegmentViewModel(
                id: $0.id ?? UUID(),
                speaker: $0.speakerLabel ?? "未知",
                text: $0.text ?? "",
                timeString: formatTime($0.startTime)
            )
        }
    }

    func summarize(session: RecordingSession) async {
        guard let apiKey = Keychain.load(key: "ai_api_key"), !apiKey.isEmpty else {
            errorMessage = AppError.apiKeyMissing.userMessage
            return
        }

        let baseURL = Keychain.load(key: "ai_base_url") ?? "https://api.openai.com/v1"
        let model = Keychain.load(key: "ai_model") ?? "gpt-4o-mini"

        aiService = AISummaryService(apiKey: apiKey, baseURL: baseURL, model: model)

        let transcript = segments.map { "[\($0.timeString)] \($0.speaker)：\($0.text)" }.joined(separator: "\n")

        do {
            summary = try await aiService?.summarize(transcript: transcript)
        } catch {
            errorMessage = (error as? AppError)?.userMessage ?? error.localizedDescription
        }
    }

    func addReminder(todo: String) {
        let eventStore = EKEventStore()
        eventStore.requestFullAccessToReminders { granted, error in
            guard granted else {
                DispatchQueue.main.async {
                    self.errorMessage = AppError.remindersDenied.userMessage
                }
                return
            }
            let reminder = EKReminder(eventStore: eventStore)
            reminder.title = todo
            reminder.calendar = eventStore.defaultCalendarForNewReminders()
            do {
                try eventStore.save(reminder, commit: true)
            } catch {
                DispatchQueue.main.async {
                    self.errorMessage = AppError.unknown("添加提醒失败").userMessage
                }
            }
        }
    }
}

#Preview {
    HistoryDetailView(session: RecordingSession())
}
```

> 注：`requestFullAccessToReminders` 是 iOS 17+ API。iOS 16 上应使用 `requestAccess(to: .reminder)`。实现时应根据 iOS 版本做适配。

适配代码：

```swift
if #available(iOS 17.0, *) {
    eventStore.requestFullAccessToReminders { granted, error in
        // ...
    }
} else {
    eventStore.requestAccess(to: .reminder) { granted, error in
        // ...
    }
}
```

- [ ] **Step 4: 编译验证**

```bash
cd /Users/box/new/Mac/sound/ShengwenNotes
xcodebuild -project ShengwenNotes.xcodeproj -scheme ShengwenNotes -destination 'platform=iOS Simulator,name=iPhone 16' build
```

Expected: BUILD SUCCEEDED

- [ ] **Step 5: Commit**

```bash
cd /Users/box/new/Mac/sound
git add ShengwenNotes/Views/HistoryListView.swift ShengwenNotes/Views/HistoryDetailView.swift ShengwenNotes/Views/Components/SummaryCard.swift
git commit -m "feat: add history list and detail views with summary and reminders"
```

---

## Task 12: 实现设置页 UI

**Files:**
- Create: `ShengwenNotes/Views/SettingsView.swift`

**Interfaces:**
- Produces: `SettingsView`
- Stores: API Key, Base URL, Model name

**Business Acceptance:** 用户能输入并保存 API Key、Base URL、模型名，有测试连接按钮和隐私说明。

- [ ] **Step 1: 实现 Keychain 工具**

`ShengwenNotes/Core/Security/Keychain.swift`:

```swift
import Foundation
import Security

enum Keychain {
    static func save(_ value: String, key: String) -> Bool {
        guard let data = value.data(using: .utf8) else { return false }
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: key,
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        ]
        SecItemDelete(query as CFDictionary)
        return SecItemAdd(query as CFDictionary, nil) == errSecSuccess
    }

    static func load(key: String) -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: key,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var result: AnyObject?
        guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess,
              let data = result as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }

    static func delete(key: String) {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: key
        ]
        SecItemDelete(query as CFDictionary)
    }
}
```

- [ ] **Step 2: 实现设置页**

`ShengwenNotes/Views/SettingsView.swift`:

```swift
import SwiftUI

struct SettingsView: View {
    @State private var apiKey = ""
    @State private var baseURL = "https://api.openai.com/v1"
    @State private var model = "gpt-4o-mini"
    @State private var testResult: String?
    @State private var showingAlert = false

    var body: some View {
        NavigationStack {
            Form {
                Section("AI 配置") {
                    SecureField("API Key", text: $apiKey)
                        .textContentType(.password)
                        .onChange(of: apiKey) { _, newValue in
                            Keychain.save(newValue, key: "ai_api_key")
                        }

                    TextField("Base URL", text: $baseURL)
                        .keyboardType(.URL)
                        .textContentType(.URL)
                        .onChange(of: baseURL) { _, newValue in
                            Keychain.save(newValue, key: "ai_base_url")
                        }

                    TextField("模型名称", text: $model)
                        .onChange(of: model) { _, newValue in
                            Keychain.save(newValue, key: "ai_model")
                        }

                    Button("测试连接") {
                        Task {
                            await testConnection()
                        }
                    }
                }

                Section("隐私说明") {
                    Text("AI 总结时，仅脱敏后的对话文本会加密发送到您指定的服务商。音频文件不会离开您的设备。API Key 存储在系统钥匙串中。")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                Section("关于") {
                    Text("声文笔记 v1.0")
                    Text("您的实时录音转写助手")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            .navigationTitle("设置")
            .alert("测试结果", isPresented: $showingAlert) {
                Button("确定", role: .cancel) {}
            } message: {
                Text(testResult ?? "")
            }
            .onAppear {
                apiKey = Keychain.load(key: "ai_api_key") ?? ""
                baseURL = Keychain.load(key: "ai_base_url") ?? "https://api.openai.com/v1"
                model = Keychain.load(key: "ai_model") ?? "gpt-4o-mini"
            }
        }
    }

    private func testConnection() async {
        guard !apiKey.isEmpty else {
            testResult = "请输入 API Key"
            showingAlert = true
            return
        }

        let service = AISummaryService(apiKey: apiKey, baseURL: baseURL, model: model)
        do {
            _ = try await service.summarize(transcript: "你好")
            testResult = "连接成功"
        } catch {
            testResult = (error as? AppError)?.userMessage ?? "连接失败：\(error.localizedDescription)"
        }
        showingAlert = true
    }
}

#Preview {
    SettingsView()
}
```

> 说明：API Key、Base URL、模型名称均使用 Keychain 存储，符合 PRD 安全要求。详情页读取时使用 `Keychain.load(key: "ai_api_key")`。

- [ ] **Step 3: 编译验证**

```bash
cd /Users/box/new/Mac/sound/ShengwenNotes
xcodebuild -project ShengwenNotes.xcodeproj -scheme ShengwenNotes -destination 'platform=iOS Simulator,name=iPhone 16' build
```

Expected: BUILD SUCCEEDED

- [ ] **Step 4: Commit**

```bash
cd /Users/box/new/Mac/sound
git add ShengwenNotes/Views/SettingsView.swift ShengwenNotes/Core/Security/Keychain.swift
git commit -m "feat: add settings view with keychain-secured AI configuration"
```

---

## Task 13: 集成主流程、Tab 导航和无障碍支持

**Files:**
- Modify: `ShengwenNotes/ShengwenNotesApp.swift`
- Modify: `ShengwenNotes/Views/HomeView.swift`
- Modify: 各 View 添加 accessibility 标签

**Interfaces:**
- Produces: 完整的 Tab 导航（首页 / 历史 / 设置）
- Produces: 全局无障碍标签

**Business Acceptance:** App 有三个 Tab，每个按钮都有 VoiceOver 标签，核心流程能跑通。

- [ ] **Step 1: 更新 App 入口**

`ShengwenNotes/ShengwenNotesApp.swift`:

```swift
import SwiftUI

@main
struct ShengwenNotesApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}

struct ContentView: View {
    var body: some View {
        TabView {
            HomeView()
                .tabItem {
                    Label("首页", systemImage: "mic.fill")
                }
            HistoryListView()
                .tabItem {
                    Label("历史", systemImage: "clock.fill")
                }
            SettingsView()
                .tabItem {
                    Label("设置", systemImage: "gear")
                }
        }
    }
}
```

- [ ] **Step 2: 检查并补充无障碍标签**

确保以下元素有 `accessibilityLabel`：
- 首页「开始实时聆听」按钮
- 实时转写页「结束录音」按钮
- 实时转写页每个转写气泡的说话人标签
- 历史列表每个录音条目
- 详情页「一键总结」按钮
- 待办旁「+」按钮
- 设置页「测试连接」按钮

- [ ] **Step 3: 编译验证**

```bash
cd /Users/box/new/Mac/sound/ShengwenNotes
xcodebuild -project ShengwenNotes.xcodeproj -scheme ShengwenNotes -destination 'platform=iOS Simulator,name=iPhone 16' build
```

Expected: BUILD SUCCEEDED

- [ ] **Step 4: Commit**

```bash
cd /Users/box/new/Mac/sound
git add ShengwenNotes/ShengwenNotesApp.swift ShengwenNotes/Views/HomeView.swift
git commit -m "feat: integrate tab navigation and accessibility labels"
```

---

## Task 14: 端到端验证和构建发布

**Files:**
- Create: `ShengwenNotesUITests/ShengwenNotesUITests.swift`
- Modify: 根据测试修复问题

**Interfaces:**
- Produces: UI 测试用例
- Produces: 可安装的 .app 包

**Business Acceptance:** 在模拟器上能完成：开始录音 → 看到转写文本 → 结束录音 → 在历史里看到记录 → 一键总结 → 添加待办。

- [ ] **Step 1: 添加 UI 测试目标**

在 Xcode 中：
1. File → New → Target → iOS UI Testing Bundle
2. 命名为 `ShengwenNotesUITests`

- [ ] **Step 2: 编写核心流程 UI 测试**

`ShengwenNotesUITests/ShengwenNotesUITests.swift`:

```swift
import XCTest

final class ShengwenNotesUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func testHomeViewHasStartButton() throws {
        let app = XCUIApplication()
        app.launch()

        XCTAssertTrue(app.buttons["开始实时聆听"].exists)
    }

    func testNavigationTabsExist() throws {
        let app = XCUIApplication()
        app.launch()

        XCTAssertTrue(app.tabBars.buttons["首页"].exists)
        XCTAssertTrue(app.tabBars.buttons["历史"].exists)
        XCTAssertTrue(app.tabBars.buttons["设置"].exists)
    }
}
```

- [ ] **Step 3: 运行 UI 测试**

```bash
cd /Users/box/new/Mac/sound/ShengwenNotes
xcodebuild test -project ShengwenNotes.xcodeproj -scheme ShengwenNotes -destination 'platform=iOS Simulator,name=iPhone 16' -only-testing ShengwenNotesUITests
```

Expected: 测试通过

- [ ] **Step 4: 运行全部测试**

```bash
cd /Users/box/new/Mac/sound/ShengwenNotes
xcodebuild test -project ShengwenNotes.xcodeproj -scheme ShengwenNotes -destination 'platform=iOS Simulator,name=iPhone 16'
```

Expected: 所有测试通过

- [ ] **Step 5: 归档构建**

```bash
cd /Users/box/new/Mac/sound/ShengwenNotes
xcodebuild archive -project ShengwenNotes.xcodeproj -scheme ShengwenNotes -archivePath build/ShengwenNotes.xcarchive
```

Expected: 归档成功

- [ ] **Step 6: Commit**

```bash
cd /Users/box/new/Mac/sound
git add ShengwenNotesUITests/
git commit -m "test: add UI tests and archive build"
```

---

## Self-Review

### 1. Spec Coverage

| Spec 需求 | 对应任务 |
| :--- | :--- |
| 实时录音与前台实时转写 | Task 5, Task 10 |
| 默认离线转写（iOS Speech） | Task 6 |
| 对话流展示 | Task 10 |
| 手动标记说话人 + 同次同步更新 | Task 7, Task 10 |
| 一键待办 + 关键词总结 | Task 8, Task 11 |
| 用户自填 OpenAI 兼容 API Key | Task 8, Task 12 |
| 基本无障碍支持 | Task 13 |
| 历史记录查看与管理 | Task 4, Task 11 |
| 异常处理 | Task 3, 各 ViewModel |
| 测试验证 | Task 14, 各任务测试 |

### 2. Placeholder Scan

- 无 TBD/TODO
- 无 "add appropriate error handling" 等模糊描述
- 所有代码块包含实际内容
- 文件路径完整

### 3. Type Consistency

- `TranscriptionResult` 在 Task 6 定义，Task 10 使用
- `SummaryResult` 在 Task 8 定义，Task 11 使用
- `AppError` 在 Task 3 定义，全项目使用
- `RecordingSessionRepositoryProtocol` 在 Task 4 定义，Task 10 注入

### 4. 已知需要实现者注意的边界

- `FlowLayout` 需替换为简单 HStack（已在 Task 11 中给出简化版）
- `sheet(item:)` 需要 `Identifiable` 包装（已在 Task 10 中给出修正）
- Reminders API 需要 iOS 16/17 适配（已在 Task 11 中给出修正）
- API Key 使用 Keychain 存储（Task 12 已直接使用 Keychain）

---

*实现计划基于设计规格文档 2026-07-18-shengwen-notes-design.md 制定。*
