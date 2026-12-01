import CoreData

/// 录音会话仓库协议，定义对 `RecordingSession` 的增删改查接口。
protocol RecordingSessionRepositoryProtocol {
    /// 创建并保存一个新的录音会话。
    /// - Parameters:
    ///   - title: 会话标题。
    ///   - audioFileURL: 音频文件路径字符串。
    ///   - duration: 录音时长（秒）。
    /// - Returns: 新创建的 `RecordingSession` 实例。
    /// - Throws: Core Data 保存错误。
    func createSession(title: String, audioFileURL: String, duration: TimeInterval) throws -> RecordingSession

    /// 获取所有录音会话，按创建时间倒序排列。
    /// - Returns: 录音会话数组。
    /// - Throws: Core Data 查询错误。
    func fetchAllSessions() throws -> [RecordingSession]

    /// 全文搜索：匹配会话标题或任一对话片段文本。
    /// - Parameter query: 搜索关键词（大小写不敏感）。
    /// - Returns: 匹配的录音会话数组，按创建时间倒序排列。
    /// - Throws: Core Data 查询错误。
    func searchSessions(matching query: String) throws -> [RecordingSession]

    /// 删除指定的录音会话，并同步删除其磁盘上的音频文件。
    /// - Parameter session: 待删除的会话。
    /// - Throws: Core Data 保存错误。
    func deleteSession(_ session: RecordingSession) throws

    /// 保存上下文中的未提交变更。
    /// - Throws: Core Data 保存错误。
    func saveContext() throws
}

/// `RecordingSessionRepositoryProtocol` 的默认实现。
final class RecordingSessionRepository: RecordingSessionRepositoryProtocol {
    let context: NSManagedObjectContext

    /// 初始化仓库。
    /// - Parameter context: 用于执行 Core Data 操作的托管对象上下文。默认使用 `CoreDataStack.shared.viewContext`。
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

    func searchSessions(matching query: String) throws -> [RecordingSession] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            return try fetchAllSessions()
        }
        let request = RecordingSession.fetchRequest()
        request.predicate = NSPredicate(
            format: "title CONTAINS[cd] %@ OR SUBQUERY(segments, $segment, $segment.text CONTAINS[cd] %@).@count > 0",
            trimmed, trimmed
        )
        request.sortDescriptors = [NSSortDescriptor(keyPath: \RecordingSession.createdAt, ascending: false)]
        return try context.fetch(request)
    }

    func deleteSession(_ session: RecordingSession) throws {
        // 同步删除磁盘上的录音文件，避免残留占用存储空间。
        if let path = session.audioFileURL, !path.isEmpty {
            try? FileManager.default.removeItem(atPath: path)
        }
        context.delete(session)
        try saveContext()
    }

    func saveContext() throws {
        if context.hasChanges {
            try context.save()
        }
    }
}
