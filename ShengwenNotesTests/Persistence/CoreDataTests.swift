import XCTest
import CoreData
@testable import ShengwenNotes

final class CoreDataTests: XCTestCase {
    var repository: RecordingSessionRepository!
    static var sharedContainer: NSPersistentContainer?

    override func setUp() {
        super.setUp()
        let container: NSPersistentContainer
        if let shared = CoreDataTests.sharedContainer {
            container = shared
        } else {
            container = NSPersistentContainer(name: "ShengwenNotesModel")
            let description = NSPersistentStoreDescription()
            description.type = NSInMemoryStoreType
            container.persistentStoreDescriptions = [description]
            container.loadPersistentStores { _, error in
                XCTAssertNil(error)
            }
            CoreDataTests.sharedContainer = container
        }
        repository = RecordingSessionRepository(context: container.viewContext)
    }

    override func tearDown() {
        super.tearDown()
        if let sessions = try? repository.fetchAllSessions() {
            for session in sessions {
                repository.context.delete(session)
            }
            try? repository.saveContext()
        }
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

    func testSearchSessionsMatchesTitleAndSegmentText() throws {
        let context = repository.context

        let sessionA = try repository.createSession(title: "产品评审会", audioFileURL: "/tmp/a.m4a", duration: 60)
        let segment = TranscriptionSegment(context: context)
        segment.id = UUID()
        segment.text = "预算下周确认"
        segment.speakerLabel = "说话人 1"
        segment.session = sessionA

        _ = try repository.createSession(title: "周报讨论", audioFileURL: "/tmp/b.m4a", duration: 30)
        try repository.saveContext()

        // 匹配标题
        XCTAssertEqual(try repository.searchSessions(matching: "评审").count, 1)
        // 匹配片段文本
        let bySegment = try repository.searchSessions(matching: "预算")
        XCTAssertEqual(bySegment.count, 1)
        XCTAssertEqual(bySegment.first?.title, "产品评审会")
        // 无匹配
        XCTAssertEqual(try repository.searchSessions(matching: "不存在的词").count, 0)
        // 空搜索词返回全部
        XCTAssertEqual(try repository.searchSessions(matching: "  ").count, 2)
    }
}
