import XCTest
import Network
@testable import ReWatch

/// Regression tests for the 2026-12-06 security review. Each one fails on
/// the code as it was before that day's fixes.
@MainActor
final class SecurityTests: XCTestCase {
    private var root: URL!

    override func setUp() async throws {
        root = FileManager.default.temporaryDirectory
            .appendingPathComponent("rewatch-security-tests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
    }

    override func tearDown() async throws {
        try? FileManager.default.removeItem(at: root)
    }

    // MARK: Only ReWatch's own Inbox copies may be deleted after playing

    func testAFileInAnotherFolderCalledInboxIsNotATemporaryCopy() throws {
        // The bug: any path containing "/Documents/Inbox/" counted, so this
        // file (think iCloud Drive/Documents/Inbox) was deleted after playing.
        let theirs = root.appendingPathComponent("iCloud/Documents/Inbox", isDirectory: true)
        try FileManager.default.createDirectory(at: theirs, withIntermediateDirectories: true)
        let holiday = theirs.appendingPathComponent("holiday.mp4")
        try Data("frames".utf8).write(to: holiday)

        XCTAssertFalse(Recents.isInAppInbox(holiday))
    }

    func testOnlyFilesInsideTheGivenInboxCount() throws {
        let inbox = root.appendingPathComponent("Documents/Inbox", isDirectory: true)
        try FileManager.default.createDirectory(at: inbox, withIntermediateDirectories: true)
        let sibling = root.appendingPathComponent("Documents/InboxArchive", isDirectory: true)
        try FileManager.default.createDirectory(at: sibling, withIntermediateDirectories: true)

        XCTAssertTrue(Recents.isInAppInbox(inbox.appendingPathComponent("shared.mkv"), inbox: inbox))
        // A folder whose name merely starts with "Inbox".
        XCTAssertFalse(Recents.isInAppInbox(sibling.appendingPathComponent("keep.mkv"), inbox: inbox))
        // A path that climbs back out of the Inbox.
        XCTAssertFalse(Recents.isInAppInbox(inbox.appendingPathComponent("../keep.mkv"), inbox: inbox))
        // The Inbox folder itself is not a file in it.
        XCTAssertFalse(Recents.isInAppInbox(inbox, inbox: inbox))
    }

    // MARK: Opening a file must not make the device contact the network

    /// The other side of the lock-down: a playlist of files on the device
    /// must still play. (access-references=no, tried first, broke this.)
    func testAPlaylistOfLocalFilesStillPlays() async throws {
        let tiny = Bundle(for: Self.self).url(forResource: "tiny", withExtension: "mp4")!
        try FileManager.default.copyItem(at: tiny, to: root.appendingPathComponent("tiny.mp4"))
        let list = root.appendingPathComponent("local.m3u")
        try Data("#EXTM3U\ntiny.mp4\n".utf8).write(to: list)

        let player = MPVPlayer(headless: true, watchLaterFolder: root.appendingPathComponent("watch_later"))
        player.load(list, title: "local")
        try await waitUntil("the playlist's file loads") { player.duration > 0 }
        XCTAssertNil(player.failure)
        player.shutdown()
    }

    /// Counts connections to a port on this machine. If mpv tries to fetch
    /// an address from a playlist, it shows up here.
    private final class Listener: @unchecked Sendable {
        let listener: NWListener
        private let lock = NSLock()
        private var count = 0
        var connections: Int { lock.lock(); defer { lock.unlock() }; return count }

        init() throws {
            listener = try NWListener(using: .tcp, on: .any)
            listener.newConnectionHandler = { [weak self] connection in
                guard let self else { return }
                self.lock.lock(); self.count += 1; self.lock.unlock()
                connection.cancel()
            }
            listener.start(queue: .global())
        }
        var port: UInt16 { listener.port?.rawValue ?? 0 }
    }

    func testPlaylistsCannotReachTheNetwork() async throws {
        let server = try Listener()
        try await waitUntil("the test listener has a port") { server.port != 0 }

        // Control: the listener really does count connections. Without this
        // a broken listener would make the test pass for the wrong reason.
        let probe = NWConnection(host: "127.0.0.1", port: NWEndpoint.Port(rawValue: server.port)!, using: .tcp)
        probe.start(queue: .global())
        try await waitUntil("the control connection is counted") { server.connections == 1 }
        probe.cancel()

        // A real playlist, and a "video" that is really a playlist: both
        // made ReWatch fetch the address before the fix. The third is an
        // HLS stream description, where the file format itself, not the
        // playlist reader, goes looking for the address.
        let address = "http://127.0.0.1:\(server.port)"
        let playlist = "#EXTM3U\n\(address)/track.mp3\n"
        let hls = "#EXTM3U\n#EXT-X-VERSION:3\n#EXT-X-TARGETDURATION:4\n#EXT-X-MEDIA-SEQUENCE:0\n#EXTINF:4.0,\n\(address)/segment0.ts\n#EXT-X-ENDLIST\n"
        for (name, body) in [("list.m3u", playlist), ("looks-like-a-video.mp4", playlist), ("stream.mp4", hls), ("stream.ts", hls)] {
            let file = root.appendingPathComponent(name)
            try Data(body.utf8).write(to: file)
            let player = MPVPlayer(headless: true, watchLaterFolder: root.appendingPathComponent("watch_later"))
            player.load(file, title: name)
            // Long enough for mpv to read the playlist and try its entry.
            try await Task.sleep(for: .seconds(2.5))
            player.shutdown()
        }

        XCTAssertEqual(server.connections, 1, "only the control connection; mpv made \(server.connections - 1)")
        server.listener.cancel()
    }
}
