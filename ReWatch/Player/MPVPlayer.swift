import Foundation
import QuartzCore
#if os(iOS)
import UIKit
#else
import AppKit
#endif
import Libmpv

/// Swift wrapper around one libmpv instance: the same engine as the mpv
/// desktop player, driven through its C API (mpv_command, properties,
/// events). One instance per file played; call `shutdown()` when done.
///
/// Threading: commands are sent from the main thread (libmpv is thread
/// safe). mpv reports back through events, which are read on `queue` and
/// then published on the main thread for SwiftUI.
final class MPVPlayer: ObservableObject {
    @Published private(set) var position: Double = 0
    @Published private(set) var duration: Double = 0
    @Published private(set) var isPaused = false
    @Published private(set) var isBuffering = false
    /// False for plain audio. True for video, and for audio files with
    /// embedded cover art (mpv shows the art as a one-frame video).
    @Published private(set) var hasVideo = false
    @Published private(set) var reachedEnd = false
    /// Why the file couldn't be played, in words for the person watching.
    /// Set when mpv gives up on a file (missing, unreadable, not media).
    @Published private(set) var failure: String?

    /// Watched to the end. mpv's eof-reached alone isn't enough: it turns
    /// on as soon as mpv has *read* the whole file, which for a song can
    /// be long before it has finished *playing* it. So also require the
    /// position to be within a second of the end.
    var isFinished: Bool {
        reachedEnd && duration > 0 && position >= duration - 1
    }

    /// A moving picture is on screen right now, so the screen should stay
    /// on. Not for music with cover art: mpv shows the cover as a "video"
    /// of one frame, and a phone that never locks while playing an album
    /// would drain its battery.
    var keepsScreenAwake: Bool {
        guard hasVideo, !isPaused, !isShutDown else { return false }
        guard let value = mpv_get_property_string(mpv, "current-tracks/video/albumart") else { return true }
        defer { mpv_free(value) }
        return String(cString: value) != "yes"
    }

    let layer = MetalLayer()

    private let mpv: OpaquePointer
    private let queue = DispatchQueue(label: "dev.jey.rewatch.mpv", qos: .userInitiated)
    private var isShutDown = false
    /// The file being played and whether its read permission was switched
    /// on, so it can be switched off once mpv is done with it.
    private var openFile: (url: URL, scoped: Bool)?
    /// Runs on the main thread after mpv has been destroyed.
    var onClosed: (() -> Void)?
    /// Lock screen, Control Center, headphone buttons and the phone's audio
    /// rules (calls, unplugged headphones). Nil when headless (tests).
    private let controls: SystemMediaControls?
    /// Only touched on `queue`. Stops the event loop once mpv is destroyed.
    private var destroyed = false

    // Ids passed to mpv_observe_property, so events can be matched without
    // string compares.
    private enum Observed: UInt64, CaseIterable {
        case position = 1, duration, pause, buffering, video, end

        var name: String {
            switch self {
            case .position: "time-pos"
            case .duration: "duration"
            case .pause: "pause"
            case .buffering: "paused-for-cache"
            case .video: "vo-configured"
            case .end: "eof-reached"
            }
        }
        var format: mpv_format {
            switch self {
            case .position, .duration: MPV_FORMAT_DOUBLE
            default: MPV_FORMAT_FLAG
            }
        }
    }

    /// - Parameters:
    ///   - headless: no picture, no sound and no system controls. Only for
    ///     tests, which need the real mpv logic without a screen.
    ///   - watchLaterFolder: where resume positions are saved. Tests pass
    ///     their own folder so they never touch the app's real positions.
    init(headless: Bool = false, watchLaterFolder: URL = MPVPlayer.watchLaterFolder) {
        guard let handle = mpv_create() else { fatalError("libmpv failed to start") }
        mpv = handle
        controls = headless ? nil : SystemMediaControls()

        layer.framebufferOnly = true
        layer.backgroundColor = CGColor(gray: 0, alpha: 1)

        // Options must be set before mpv_initialize. Reference:
        // https://mpv.io/manual/stable/#options
        if headless {
            setOption("vo", "null")
            setOption("ao", "null")
        } else {
            // "wid" tells mpv where to draw: the layer's memory address,
            // passed as a 64-bit number. Unmanaged gets that address without
            // changing who owns the layer (the player keeps it alive in
            // `layer`).
            var layerAddress = Int64(Int(bitPattern: Unmanaged.passUnretained(layer).toOpaque()))
            mpv_set_option(mpv, "wid", MPV_FORMAT_INT64, &layerAddress)
            setOption("vo", "gpu-next")
            setOption("gpu-api", "vulkan")
            setOption("gpu-context", "moltenvk")
            // Hardware decoding: far less battery than decoding on the CPU.
            setOption("hwdec", "videotoolbox")
        }
        // At the end of a file, stay paused on the last frame instead of
        // unloading it, so the controls still have something to show.
        setOption("keep-open", "yes")
        // Subtitles: pick the track in the phone's language, else a default.
        setOption("subs-match-os-language", "yes")
        setOption("subs-fallback", "yes")
        // Resume where you left off ("watch later"), mpv's own feature.
        // Keyed on the file name only: the app's folder path changes when
        // iOS updates or restores the app, which would lose every position.
        try? FileManager.default.createDirectory(at: watchLaterFolder, withIntermediateDirectories: true)
        setOption("watch-later-dir", watchLaterFolder.path)
        setOption("ignore-path-in-watch-later-config", "yes")
        // ReWatch plays local files only, so mpv is kept off the network.
        // Without these, a playlist (or a file merely named like a video
        // that is really a playlist) could make the device contact any
        // address it listed, which gives away the person's IP address and
        // when they opened the file; and https addresses were fetched
        // without checking the server's certificate. Found in the
        // 2026-12-06 security review; MPVPlayerTests has the proof.
        //
        // - protocol_whitelist=file, twice: FFmpeg does all of mpv's network
        //   reading here, and may now open local files and nothing else.
        //   "stream" covers addresses mpv opens itself (playlist entries);
        //   "demuxer" covers ones a file format pulls in while being read
        //   (the segments of an HLS stream description, for example).
        // - tls-verify=yes: if a network path is ever opened up again,
        //   certificates get checked. mpv's default is no.
        // Not used: access-references=no. It sounds right but also stops
        // playlists of local files from playing (tested).
        setOption("stream-lavf-o", "protocol_whitelist=file")
        setOption("demuxer-lavf-o", "protocol_whitelist=file")
        setOption("tls-verify", "yes")
        // No scripts and no yt-dlp lookups. On iOS mpv has no script engine
        // at all; the Mac build carries Lua, so say it outright. These two
        // don't exist in every build, so a refusal is not an error.
        mpv_set_option_string(mpv, "load-scripts", "no")
        mpv_set_option_string(mpv, "ytdl", "no")
        #if DEBUG
        mpv_request_log_messages(mpv, "warn")
        #endif

        check(mpv_initialize(mpv))

        // Don't save which video track was on. The app switches video off
        // in the background and saves right then (didEnterBackground), so
        // the saved file said "vid=no" and the next play was sound only.
        // change-list, after initialize: the "-remove" option suffix set
        // through mpv_set_option_string had no effect (tested).
        command("change-list", "watch-later-options", "remove", "vid")

        for property in Observed.allCases {
            mpv_observe_property(mpv, property.rawValue, property.name, property.format)
        }

        // mpv calls this from its own thread whenever events are waiting.
        // passUnretained: no retain cycle, which is why shutdown() must
        // clear the callback before this object can go away.
        mpv_set_wakeup_callback(mpv, { context in
            guard let context else { return }
            Unmanaged<MPVPlayer>.fromOpaque(context).takeUnretainedValue().drainEvents()
        }, Unmanaged.passUnretained(self).toOpaque())

        #if os(iOS)
        // Mac apps keep drawing when they're not in front, so this is iOS only.
        NotificationCenter.default.addObserver(self, selector: #selector(didEnterBackground),
                                               name: UIApplication.didEnterBackgroundNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(willEnterForeground),
                                               name: UIApplication.willEnterForegroundNotification, object: nil)
        #else
        // Quitting the Mac app doesn't close its windows one by one first,
        // so the player would never get to save its place. Save on quit.
        NotificationCenter.default.addObserver(self, selector: #selector(appWillTerminate),
                                               name: NSApplication.willTerminateNotification, object: nil)
        #endif
    }

    deinit { shutdown() }

    static var watchLaterFolder: URL {
        let folder = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("watch_later", isDirectory: true)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder
    }

    // MARK: Controls

    /// `title` is what the lock screen and Control Center show.
    func load(_ url: URL, title: String) {
        // A file outside the app (opened, dropped, shared) can only be read
        // while its security scope is switched on: for the whole playback.
        openFile = (url, url.startAccessingSecurityScopedResource())
        failure = nil
        controls?.attach(to: self, title: title)
        // "vid=auto" as a per-file option (applied after the resume file):
        // positions saved before the fix above still carry "vid=no", and
        // this overrides it. -1 = no playlist index, needed to reach options.
        command("loadfile", url.path, "replace", "-1", "vid=auto")
    }

    func togglePause() { setFlag("pause", !isPaused) }
    func play() { setFlag("pause", false) }
    func pause() { setFlag("pause", true) }

    func seek(to seconds: Double) {
        command("seek", String(seconds), "absolute")
    }

    func skip(_ seconds: Double) {
        command("seek", String(seconds), "relative")
    }

    /// Call when the video surface changes size (rotation, folding or
    /// unfolding, split screen, a resized Mac window).
    ///
    /// MPVKit's video output reads the surface size once, when a video
    /// track starts, and never again (its resize hook is not implemented).
    /// Without this, the picture stayed at the old size after a rotation:
    /// stretched while paused, small in a corner while playing. Restarting
    /// the video track makes mpv read the size again; it carries on from
    /// the same position, and the sound doesn't stop. The same restart
    /// already happens whenever the app returns from the background.
    ///
    /// Waits a moment first, because a rotation or a window drag changes
    /// the size many times in a row.
    func surfaceResized() {
        resizeWork?.cancel()
        let work = DispatchWorkItem { [weak self] in
            guard let self, self.hasVideo else { return }
            self.setString("vid", "no")
            self.setString("vid", "auto")
        }
        resizeWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3, execute: work)
    }
    private var resizeWork: DispatchWorkItem?

    /// Next subtitle / audio track, the same as pressing j / # in mpv.
    /// The "osd-msg" prefix makes mpv print the new track's name on the
    /// video, so there's no track menu to build.
    func cycleSubtitles() { commandString("osd-msg cycle sub") }
    func cycleAudio() { commandString("osd-msg cycle audio") }

    /// Saves the resume position (or forgets it if the file was finished,
    /// so a rewatch starts from the top) and destroys mpv. Safe to call
    /// more than once.
    func shutdown() {
        guard !isShutDown else { return }
        isShutDown = true
        NotificationCenter.default.removeObserver(self)
        controls?.detach(from: self)

        saveResumePosition()

        mpv_set_wakeup_callback(mpv, nil, nil)
        // On `queue`, after any event loop already queued, so the loop never
        // touches a destroyed handle.
        let handle = mpv
        let file = openFile, closed = onClosed, hadControls = controls != nil
        queue.async { [weak self] in
            self?.destroyed = true
            mpv_terminate_destroy(handle)
            // mpv has closed the file; now it's safe to give up access.
            if let file, file.scoped { file.url.stopAccessingSecurityScopedResource() }
            DispatchQueue.main.async {
                // Only now is the sound really off (see playbackEnded).
                if hadControls { SystemMediaControls.playbackEnded() }
                closed?()
            }
        }
    }

    /// Remembers where playback is, or forgets it once the file has been
    /// watched to the end, so a rewatch starts from the top.
    private func saveResumePosition() {
        if isFinished { command("delete-watch-later-config") }
        else { command("write-watch-later-config") }
    }

    // MARK: Background

    // Video can't be drawn in the background (and trying leaves a black
    // screen on return), so the video track is switched off while away.
    // Audio keeps playing: that's what lets music run with the screen locked.
    @objc private func didEnterBackground() {
        setString("vid", "no")
        // iOS can end a background app without warning (memory, or a swipe
        // in the app switcher), so save the resume position now.
        saveResumePosition()
    }
    @objc private func willEnterForeground() { setString("vid", "auto") }
    @objc private func appWillTerminate() { shutdown() }

    // MARK: Events

    private func drainEvents() {
        queue.async { [weak self] in
            guard let self else { return }
            while !self.destroyed {
                guard let event = mpv_wait_event(self.mpv, 0)?.pointee,
                      event.event_id != MPV_EVENT_NONE else { break }
                self.handle(event)
            }
        }
    }

    private func handle(_ event: mpv_event) {
        switch event.event_id {
        case MPV_EVENT_PROPERTY_CHANGE:
            guard let observed = Observed(rawValue: event.reply_userdata),
                  let property = event.data?.assumingMemoryBound(to: mpv_event_property.self).pointee
            else { return }
            // format is NONE when the value doesn't exist yet (no file
            // loaded, unknown duration...). Treat that as zero / false.
            let hasValue = property.format != MPV_FORMAT_NONE && property.data != nil
            let double = hasValue && observed.format == MPV_FORMAT_DOUBLE
                ? property.data.assumingMemoryBound(to: Double.self).pointee : 0
            // mpv flags are C ints, not Swift Bools.
            let flag = hasValue && observed.format == MPV_FORMAT_FLAG
                ? property.data.assumingMemoryBound(to: Int32.self).pointee != 0 : false

            DispatchQueue.main.async { [weak self] in
                guard let self else { return }
                switch observed {
                case .position: self.position = double
                case .duration: self.duration = double
                case .pause: self.isPaused = flag
                case .buffering: self.isBuffering = flag
                case .video: self.hasVideo = flag
                case .end: self.reachedEnd = flag
                }
                // Not on every position tick: the lock screen counts the
                // time on by itself from the last update and the play rate.
                if observed != .position { self.controls?.update(from: self) }
            }

        // After a seek (or the first frame) playback restarts from a new
        // spot; the lock screen needs the new time.
        case MPV_EVENT_PLAYBACK_RESTART:
            DispatchQueue.main.async { [weak self] in
                guard let self else { return }
                self.controls?.update(from: self)
            }

        // mpv stopped playing a file. Only an error matters here: normal
        // ends stay open on the last frame (keep-open), and closing the
        // player is our own doing.
        case MPV_EVENT_END_FILE:
            guard let end = event.data?.assumingMemoryBound(to: mpv_event_end_file.self).pointee,
                  end.reason == MPV_END_FILE_REASON_ERROR else { return }
            let message = Self.describe(error: end.error)
            DispatchQueue.main.async { [weak self] in self?.failure = message }

        case MPV_EVENT_LOG_MESSAGE:
            if let message = event.data?.assumingMemoryBound(to: mpv_event_log_message.self).pointee {
                print("[mpv \(String(cString: message.prefix))] \(String(cString: message.text))", terminator: "")
            }

        default:
            break
        }
    }

    /// mpv's error codes in plain words. The likely causes are named,
    /// because "loading failed" alone doesn't tell anyone what to do.
    static func describe(error: Int32) -> String {
        switch mpv_error(error) {
        case MPV_ERROR_LOADING_FAILED:
            "ReWatch couldn't read the file. If it's on a USB drive or in the cloud, check it's still connected, then try again."
        case MPV_ERROR_UNKNOWN_FORMAT:
            "This doesn't look like a video or audio file ReWatch can play. It may be damaged or only partly downloaded."
        case MPV_ERROR_NOTHING_TO_PLAY:
            "The file has no sound or picture that ReWatch can play."
        default:
            "Playback stopped: \(String(cString: mpv_error_string(error)))."
        }
    }

    // MARK: C API helpers

    private func command(_ args: String...) {
        guard !isShutDown || args.first?.hasSuffix("watch-later-config") == true else { return }
        // mpv wants a NULL-terminated array of C strings.
        var cArgs: [UnsafePointer<CChar>?] = args.map { UnsafePointer(strdup($0)) } + [nil]
        defer { cArgs.forEach { free(UnsafeMutablePointer(mutating: $0)) } }
        check(mpv_command(mpv, &cArgs))
    }

    private func commandString(_ command: String) {
        guard !isShutDown else { return }
        check(mpv_command_string(mpv, command))
    }

    private func setOption(_ name: String, _ value: String) {
        check(mpv_set_option_string(mpv, name, value))
    }

    private func setString(_ name: String, _ value: String) {
        guard !isShutDown else { return }
        check(mpv_set_property_string(mpv, name, value))
    }

    private func setFlag(_ name: String, _ value: Bool) {
        guard !isShutDown else { return }
        var flag: Int32 = value ? 1 : 0
        check(mpv_set_property(mpv, name, MPV_FORMAT_FLAG, &flag))
    }

    private func check(_ status: Int32) {
        if status < 0 { print("mpv error: \(String(cString: mpv_error_string(status)))") }
    }
}
