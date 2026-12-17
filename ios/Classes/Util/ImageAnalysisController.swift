import Foundation

/// Process-wide gate for widget/TF frame delivery. Preview stays active.
enum ImageAnalysisController {
    private static let lock = NSLock()
    private static var running = true

    static var isRunning: Bool {
        lock.lock()
        defer { lock.unlock() }
        return running
    }

    static func start() {
        lock.lock()
        running = true
        lock.unlock()
    }

    static func stop() {
        lock.lock()
        running = false
        lock.unlock()
    }
}
