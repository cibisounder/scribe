import UIKit

/// Requests a little extra runtime from iOS so an in-flight transcription
/// isn't killed the instant the user switches away from the app.
@MainActor
enum BackgroundTask {
    static func begin(name: String) -> UIBackgroundTaskIdentifier {
        UIApplication.shared.beginBackgroundTask(withName: name)
    }

    static func end(_ identifier: UIBackgroundTaskIdentifier) {
        guard identifier != .invalid else { return }
        UIApplication.shared.endBackgroundTask(identifier)
    }
}
