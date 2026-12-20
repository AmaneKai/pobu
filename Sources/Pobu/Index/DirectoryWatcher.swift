import CoreServices
import Foundation

/// Calls back when anything changes inside the watched folders, using FSEvents.
final class DirectoryWatcher: @unchecked Sendable {
    private final class Handler {
        let onChange: @Sendable () -> Void
        init(_ onChange: @escaping @Sendable () -> Void) { self.onChange = onChange }
    }

    private let handler: Handler
    private var stream: FSEventStreamRef?

    /// Changes arriving within `latency` seconds of each other are reported once.
    init(
        directories: [URL],
        latency: TimeInterval = 1,
        onChange: @escaping @Sendable () -> Void
    ) {
        handler = Handler(onChange)
        var context = FSEventStreamContext(
            version: 0,
            info: Unmanaged.passUnretained(handler).toOpaque(),
            retain: { info in
                guard let info else { return nil }
                return UnsafeRawPointer(
                    Unmanaged.passRetained(
                        Unmanaged<Handler>.fromOpaque(info).takeUnretainedValue()
                    ).toOpaque())
            },
            release: { info in
                guard let info else { return }
                Unmanaged<Handler>.fromOpaque(info).release()
            },
            copyDescription: nil)
        let callback: FSEventStreamCallback = { _, info, _, _, _, _ in
            guard let info else { return }
            Unmanaged<Handler>.fromOpaque(info).takeUnretainedValue().onChange()
        }

        stream = FSEventStreamCreate(
            nil, callback, &context, directories.map(\.path) as CFArray,
            FSEventStreamEventId(kFSEventStreamEventIdSinceNow), latency,
            FSEventStreamCreateFlags(kFSEventStreamCreateFlagNone))
        if let stream {
            FSEventStreamSetDispatchQueue(stream, DispatchQueue(label: "pobu.watcher"))
            FSEventStreamStart(stream)
        }
    }

    deinit {
        if let stream {
            FSEventStreamStop(stream)
            FSEventStreamSetDispatchQueue(stream, nil)
            FSEventStreamInvalidate(stream)
            FSEventStreamRelease(stream)
        }
    }
}
