import os

enum Log {
    static let app = Logger(subsystem: "com.joonit.blinders", category: "app")
    static let focus = Logger(subsystem: "com.joonit.blinders", category: "focus")

    static func error(_ logger: Logger, _ message: String) {
        logger.error("\(message, privacy: .public)")
    }

    static func info(_ logger: Logger, _ message: String) {
        logger.info("\(message, privacy: .public)")
    }

    static func errorPrivate(_ logger: Logger, _ message: String) {
        logger.error("\(message, privacy: .private)")
    }
}
