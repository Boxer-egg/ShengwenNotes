import XCTest
import CoreData
@testable import ShengwenNotes

final class SpeakerLabelingServiceTests: XCTestCase {
    var context: NSManagedObjectContext!
    var service: SpeakerLabelingService!
    static var sharedContainer: NSPersistentContainer?

    override func setUp() {
        super.setUp()
        let container: NSPersistentContainer
        if let shared = SpeakerLabelingServiceTests.sharedContainer {
            container = shared
        } else {
            container = NSPersistentContainer(name: "ShengwenNotesModel")
            let description = NSPersistentStoreDescription()
            description.type = NSInMemoryStoreType
            container.persistentStoreDescriptions = [description]
            container.loadPersistentStores { _, error in
                XCTAssertNil(error)
            }
            SpeakerLabelingServiceTests.sharedContainer = container
        }
        context = container.viewContext
        service = SpeakerLabelingService()
    }

    override func tearDown() {
        super.tearDown()
        if let sessions = try? context.fetch(RecordingSession.fetchRequest()) {
            for session in sessions {
                context.delete(session)
            }
            try? context.save()
        }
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

    func testNextSpeakerLabel() {
        let session = RecordingSession(context: context)
        session.id = UUID()

        XCTAssertEqual(service.nextSpeakerLabel(in: session), "说话人 1")

        let segment = TranscriptionSegment(context: context)
        segment.speakerLabel = "说话人 1"
        segment.session = session

        XCTAssertEqual(service.nextSpeakerLabel(in: session), "说话人 2")
    }
}
