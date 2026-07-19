import Foundation

/// 说话人标记服务默认实现。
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
