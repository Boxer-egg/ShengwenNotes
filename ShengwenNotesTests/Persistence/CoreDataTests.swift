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
}
