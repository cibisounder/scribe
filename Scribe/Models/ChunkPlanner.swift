import Foundation

/// Splits a long audio track into bounded windows so on-device speech
/// recognition stays reliable and progress can be reported incrementally.
enum ChunkPlanner {
    static let defaultChunkLength: TimeInterval = 55

    static func chunks(totalDuration: TimeInterval, chunkLength: TimeInterval = defaultChunkLength) -> [ClosedRange<TimeInterval>] {
        guard totalDuration > 0, chunkLength > 0 else { return [] }

        var ranges: [ClosedRange<TimeInterval>] = []
        var start: TimeInterval = 0
        while start < totalDuration {
            let end = min(start + chunkLength, totalDuration)
            if end > start {
                ranges.append(start...end)
            }
            start = end
        }
        return ranges
    }
}
