import AppKit
import UserNotifications
import VibraCore

// `VibraApp --probe` runs every adapter once, prints a summary, and exits.
// Diagnostics only: counts, project names and states - never message content.
// `Vibra --test-notification` posts one notification and reports what macOS
// said about it. Run it from the INSTALLED bundle, not a bare binary:
//   /Applications/Vibra.app/Contents/MacOS/Vibra --test-notification
// Notification delivery is not guaranteed for an ad-hoc signed bundle, so this
// exists to answer "does it work on this machine?" without guessing.
/// A boolean two threads can share.
///
/// `--test-notification` waits for callbacks that arrive on a background
/// dispatch queue. The closures that set this are `@Sendable` (see below), and
/// a `@Sendable` closure cannot capture a mutable local `var`, so the flag is a
/// reference type with its own lock instead.
final class CompletionFlag: @unchecked Sendable {
    private let lock = NSLock()
    private var value = false

    func signal() {
        lock.lock()
        value = true
        lock.unlock()
    }

    var isSet: Bool {
        lock.lock()
        defer { lock.unlock() }
        return value
    }
}

if CommandLine.arguments.contains("--test-notification") {
    guard Bundle.main.bundleIdentifier != nil else {
        print("FAIL: no bundle identifier - run this from inside Vibra.app, not the bare binary")
        exit(1)
    }
    print("bundle: \(Bundle.main.bundleIdentifier ?? "?")")
    let center = UNUserNotificationCenter.current()
    let done = CompletionFlag()

    // Both handlers are explicitly `@Sendable`, and that is load-bearing.
    // `Package.swift` is swift-tools-version 6.0, so top-level code in main.swift
    // is `@MainActor`-isolated and a closure written here inherits that isolation.
    // UserNotifications invokes these on a background dispatch queue, so the Swift 6
    // runtime's executor check fired on closure entry and trapped
    // (`dispatch_assert_queue_fail`, SIGTRAP, exit 133) before the first print could
    // even flush. `@Sendable` opts them out of the inherited isolation. Verified on
    // macOS 15.7.3 / Swift 6.1.2; the previous form crashed 100% of the time there.
    center.requestAuthorization(options: [.alert, .sound]) { @Sendable granted, error in
        print("authorization granted: \(granted)")
        if let error { print("authorization error: \(error.localizedDescription)") }
        guard granted else {
            print("RESULT: not authorized. Check System Settings > Notifications > Vibra.")
            done.signal()
            return
        }
        let content = UNMutableNotificationContent()
        content.title = "Vibra"
        content.body = "Test notification - delivery works on this machine."
        // A fixed identifier, for the same reason the real path uses the session
        // id: macOS replaces a delivered notification that reuses one. With a
        // UUID per run every `--test-notification` left another permanent entry
        // in Notification Center, and nothing ever removed them — running the
        // diagnostic a few times while debugging built its own little pile.
        let request = UNNotificationRequest(
            identifier: "vibra.test",
            content: content,
            trigger: nil
        )
        // `.current()` again rather than capturing the outer `center`:
        // UNUserNotificationCenter is not Sendable, and capturing it in a
        // `@Sendable` closure is a warning. It is the same shared instance.
        UNUserNotificationCenter.current().add(request) { @Sendable addError in
            if let addError {
                print("RESULT: delivery FAILED - \(addError.localizedDescription)")
            } else {
                print("RESULT: notification posted. Look for a banner now.")
                print("If no banner appears, macOS accepted it but suppressed display")
                print("(common for ad-hoc signed bundles, or Do Not Disturb).")
            }
            done.signal()
        }
    }
    // Spin briefly so the async callbacks can run before the process exits.
    // A RunLoop spin rather than a semaphore wait: the callback queue is not
    // documented, and blocking the main thread would deadlock if it ever arrived
    // there. The 10s deadline bounds the wait either way.
    let deadline = Date().addingTimeInterval(10)
    while !done.isSet && Date() < deadline {
        RunLoop.current.run(mode: .default, before: Date().addingTimeInterval(0.1))
    }
    exit(0)
}

// `Vibra --herdr-jump <pid>` focuses the herdr pane running <pid> and the
// terminal window showing it, then reports what it focused. Lets the herdr half
// of jump-back be checked against any process, not only an agent session.
if let i = CommandLine.arguments.firstIndex(of: "--herdr-jump"),
   i + 1 < CommandLine.arguments.count,
   let pid = Int32(CommandLine.arguments[i + 1]) {
    if let app = TerminalJumper.focusHerdr(pid: pid) {
        print("OK: focused in \(app)")
        exit(0)
    }
    print("FAIL: \(pid) is not in a herdr pane, or no terminal shows that herdr session")
    exit(1)
}

// `Vibra --notifications` prints Vibra's notification authorization and every
// notification of its own that macOS still reports as delivered - ids only,
// never bodies. Answers "why is Notification Center still full?" directly.
// Run it from the installed bundle, like --test-notification.
if CommandLine.arguments.contains("--notifications") {
    guard Bundle.main.bundleIdentifier != nil else {
        print("FAIL: no bundle identifier - run this from inside Vibra.app, not the bare binary")
        exit(1)
    }
    let done = CompletionFlag()
    UNUserNotificationCenter.current().getNotificationSettings { @Sendable settings in
        print("authorization: \(settings.authorizationStatus.rawValue) (0 notDetermined, 1 denied, 2 authorized, 3 provisional)")
        print("alert style: \(settings.alertStyle.rawValue) (0 none, 1 banner, 2 alert)")
        UNUserNotificationCenter.current().getDeliveredNotifications { @Sendable delivered in
            print("delivered: \(delivered.count)")
            for n in delivered.sorted(by: { $0.date > $1.date }) {
                print("  \(n.date)  \(n.request.identifier)")
            }
            done.signal()
        }
    }
    let deadline = Date().addingTimeInterval(10)
    while !done.isSet && Date() < deadline {
        RunLoop.current.run(mode: .default, before: Date().addingTimeInterval(0.1))
    }
    exit(0)
}

// `Vibra --bench` measures the Phase 0 acceptance criteria directly: how long
// a cold pass takes, and how many bytes a warm pass reads when nothing has
// changed. The warm number must be 0.
if CommandLine.arguments.contains("--bench") {
    let ingest = SessionIngest(adapters: AdapterRegistry.all())
    // Top-level code in main.swift is MainActor-isolated under Swift 6, so a
    // plain Task{} here inherits the main actor and blocking on a semaphore
    // deadlocks against the very actor the work needs. Detach, and spin the
    // runloop instead of blocking it.
    nonisolated(unsafe) var finished = false
    Task.detached {
        var t0 = Date()
        let cold = await ingest.refresh()
        let coldSeconds = Date().timeIntervalSince(t0)
        let coldBytes = await ingest.lastRefreshBytesRead

        t0 = Date()
        _ = await ingest.refresh()
        let warmSeconds = Date().timeIntervalSince(t0)
        let warmBytes = await ingest.lastRefreshBytesRead

        t0 = Date()
        for _ in 0..<10 { _ = await ingest.refresh() }
        let tenWarm = Date().timeIntervalSince(t0)

        print(String(format: "cold refresh : %6.2fs  %10d bytes  %d sessions",
                     coldSeconds, coldBytes, cold.count))
        print(String(format: "warm refresh : %6.2fs  %10d bytes", warmSeconds, warmBytes))
        print(String(format: "10x warm     : %6.2fs  (%.1f ms each)",
                     tenWarm, tenWarm * 100))
        print(warmBytes == 0
              ? "PASS: an unchanged refresh reads zero bytes"
              : "FAIL: an unchanged refresh still read \(warmBytes) bytes")
        finished = true
    }
    let deadline = Date().addingTimeInterval(300)
    while !finished && Date() < deadline {
        RunLoop.current.run(mode: .default, before: Date().addingTimeInterval(0.05))
    }
    exit(finished ? 0 : 1)
}

// `Vibra --locate` resolves each live session to the process and terminal it
// is running in. Diagnostic for terminal jump-back (P1.1).
// `Vibra --jump <projectName>` attempts a terminal jump from the CLI, so the
// mechanism can be verified without clicking a menu.
if let i = CommandLine.arguments.firstIndex(of: "--jump"),
   i + 1 < CommandLine.arguments.count {
    let wanted = CommandLine.arguments[i + 1]
    let now = Date()
    let engine = StateEngine()
    let sessions = AdapterRegistry.all().flatMap { $0.discoverSessionsSafely() }.map { s -> Session in
        var s2 = s
        s2.state = engine.classify(lastEvent: s.lastEvent, lastActivity: s.lastActivity, now: now)
        return s2
    }
    let locator = ProcessLocator()
    let runningBundleIDs = Set(NSWorkspace.shared.runningApplications.compactMap(\.bundleIdentifier))
    let target = JumpTarget.choose(wanted, among: sessions, now: now) {
        JumpLiveness.of($0, locator: locator, runningBundleIDs: runningBundleIDs)
    }
    let session: Session
    switch target {
    case .chosen(let s, .running), .chosen(let s, .unknown):
        session = s
    case .chosen(let s, .exited):
        print("FAIL: found \(s.agent.displayName) session \(s.id) in \(s.cwd), but its process is not running")
        print("      start the agent in that folder, then retry")
        exit(2)
    case .noMatch(let hint):
        print("no session named \(wanted) active in the last 12 hours")
        if let hint {
            print("      --jump takes a project name (the folder's last component) or a session id, not a path")
            print("      try: Vibra --jump \(hint)")
        }
        exit(2)
    }
    print("jumping to \(session.agent.displayName) \(session.projectName) ...")
    switch TerminalJumper.jump(to: session) {
    case .jumped(let app):            print("OK: focused in \(app)")
    case .notLocatable:               print("FAIL: no published session->process link, or process exited")
    case .noControllingTerminal:      print("FAIL: process has no controlling terminal")
    case .sharedCodexServer:          print("HISTORY: shared Codex server; no exact terminal-client mapping")
    case .notPermitted(let app):
        print("FAIL: macOS refused the Apple Event - Vibra has no Automation permission for \(app)")
        print("      System Settings > Privacy & Security > Automation > Vibra > enable \(app)")
    case .noTerminalOwnsTTY(let tty, let owner):
        switch owner {
        case .multiplexer(let name):
            print("FAIL: \(tty) belongs to \(name); its panes are invisible to the emulator")
        case .emulator(let name):
            print("FAIL: \(tty) traces back to \(name), but it reported no tab owning that tty")
        case .unknown:
            print("FAIL: no terminal owns \(tty), and its ancestry names none Vibra can drive")
        }
    }
    // Let asynchronous open requests (an editor window) be delivered before
    // the process exits; the menu bar app outlives them anyway.
    RunLoop.main.run(until: Date().addingTimeInterval(1))
    exit(0)
}

// `Vibra --report [--json]` prints the rolling-window usage report, as text
// or as the `ReportJSON` object. `VIBRA_NOW` (ISO 8601) pins the window's
// clock so a run over a fixture tree is reproducible.
if CommandLine.arguments.contains("--report") {
    let asJSON = CommandLine.arguments.contains("--json")
    let now: Date
    if let pinned = ProcessInfo.processInfo.environment["VIBRA_NOW"], !pinned.isEmpty {
        let fractional = ISO8601DateFormatter()
        fractional.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        guard let date = fractional.date(from: pinned) ?? ISO8601DateFormatter().date(from: pinned) else {
            FileHandle.standardError.write(Data("VIBRA_NOW must be an ISO 8601 date-time, got \(pinned)\n".utf8))
            exit(2)
        }
        now = date
    } else {
        now = Date()
    }
    let ingest = ReportIngest(adapters: AdapterRegistry.all())
    let thresholds = PerfThresholds.load(from: PreferencesStore())
    nonisolated(unsafe) var done = false
    Task.detached {
        let t0 = Date()
        let window = ReportWindow(now: now, days: 7, calendar: .current)
        let input = await ingest.collect(window: window)
        let report = ReportBuilder().build(samplesByAgent: input.samplesByAgent, window: window)
        let perf = PerfAnalyzer.report(
            claudeSources: input.sources[.claudeCode] ?? [], window: window, thresholds: thresholds)

        if asJSON {
            do {
                FileHandle.standardOutput.write(
                    try ReportJSON.encode(usage: report, window: window, read: input.read, perf: perf))
                print("")
            } catch {
                FileHandle.standardError.write(Data("could not encode the report: \(error)\n".utf8))
                exit(1)
            }
        } else {
            print(ReportText.render(usage: report, perf: perf, read: input.read,
                                    seconds: Date().timeIntervalSince(t0)), terminator: "")
        }
        done = true
    }
    let deadline = Date().addingTimeInterval(120)
    while !done && Date() < deadline {
        RunLoop.current.run(mode: .default, before: Date().addingTimeInterval(0.05))
    }
    exit(done ? 0 : 1)
}

// `Vibra --agents` shows which agents were detected on this machine and why.
if CommandLine.arguments.contains("--agents") {
    let df = DateFormatter(); df.dateFormat = "yyyy-MM-dd HH:mm"
    print("Detected agents (by state on disk, not by binary on PATH):")
    for d in AdapterRegistry.detections() {
        let mark = d.isPresent ? "yes" : "no "
        let last = d.lastActivity.map { df.string(from: $0) } ?? "never"
        let active = d.isActive(within: 12 * 3600) ? "  [active]" : ""
        print(String(format: "  %-14@ present=%@  sources=%-4d  last=%@%@",
                     d.kind.displayName as NSString, mark as NSString,
                     d.sourceCount, last as NSString, active as NSString))
    }
    exit(0)
}

if CommandLine.arguments.contains("--locate") {
    let locator = ProcessLocator()
    let engine = StateEngine()
    let now = Date()
    for adapter in AdapterRegistry.all() {
        for s in adapter.discoverSessionsSafely()
            .filter({ now.timeIntervalSince($0.lastActivity) <= 12 * 3600 }) {
            let found = locator.locate(sessionID: s.id, agent: s.agent)
            let state = engine.classify(lastEvent: s.lastEvent, lastActivity: s.lastActivity, now: now)
            if let found {
                print("\(s.agent.displayName) \(s.projectName) [\(state.rawValue)]")
                print("   pid=\(found.pid) tty=\(found.tty ?? "none") cwd=\(found.cwd ?? "?")")
                if found.isSharedCodexServer {
                    print("   navigation: shared Codex server; opens exact Codex thread, with history fallback")
                }
                // Who holds the tty, from the process ancestry. This is the
                // question a failed jump turns on, so printing it here means it
                // can be answered without clicking anything.
                let owner: String
                switch ProcessInspector.ttyOwner(of: found.pid) {
                case .emulator(let name):    owner = "emulator \(name) - jumpable"
                case .multiplexer("herdr"):  owner = "multiplexer herdr - jumpable via herdr's CLI"
                case .multiplexer("Orca"):   owner = "multiplexer Orca - jumpable via Orca's CLI"
                case .multiplexer(let name): owner = "multiplexer \(name) - not jumpable"
                case .unknown:               owner = "unknown"
                }
                print("   tty owner: \(owner)")
            } else {
                print("\(s.agent.displayName) \(s.projectName) [\(state.rawValue)]")
                print("   not locatable (no published pid link, or process exited)")
            }
        }
    }
    exit(0)
}

// `Vibra --dump-sessions [--all]` runs one refresh of the menu's own
// `SessionStore` and prints each session it would show: agent, id, project,
// state, last event, last activity, entrypoint. Never titles or message
// content. `--all` lifts the activity window and ingest horizon, to check an
// adapter against real data older than the window.
if CommandLine.arguments.contains("--dump-sessions") {
    let all = CommandLine.arguments.contains("--all")
    let store = all
        ? SessionStore(adapters: AdapterRegistry.all(),
                       overrides: .init(activityWindow: .infinity, horizon: nil))
        : SessionStore(adapters: AdapterRegistry.all())
    nonisolated(unsafe) var finished = false
    Task { @MainActor in
        await store.requestRefresh()
        let iso = ISO8601DateFormatter()
        for s in store.sessions {
            print([
                s.agent.rawValue, s.id, s.projectName, s.state.rawValue, s.lastEvent.rawValue,
                iso.string(from: s.lastActivity), s.entrypoint ?? "-", s.isUnattended ? "unattended" : "attended",
            ].joined(separator: "\t"))
        }
        print("total: \(store.sessions.count)")
        finished = true
    }
    let deadline = Date().addingTimeInterval(300)
    while !finished && Date() < deadline {
        RunLoop.main.run(mode: .default, before: Date().addingTimeInterval(0.05))
    }
    exit(finished ? 0 : 1)
}

if CommandLine.arguments.contains("--probe") {
    var total = 0
    let aggregator = UsageAggregator()
    let engine = StateEngine()
    let now = Date()
    let window: TimeInterval = 12 * 3600
    let editorLaunch = TerminalJumper.editorLaunchTimes()
    for adapter in AdapterRegistry.all() {
        let classified = adapter.discoverSessionsSafely()
            .filter { now.timeIntervalSince($0.lastActivity) <= window }
            .map { s -> Session in
                var s = s
                s.state = engine.classify(lastEvent: s.lastEvent, lastActivity: s.lastActivity, now: now)
                return s
            }
            .sorted { $0.lastActivity > $1.lastActivity }
        let sessions = Session.settlingOrphaned(classified, editorLaunch: editorLaunch)
        total += sessions.count
        print("\(adapter.kind.displayName): available=\(adapter.isAvailable) sessions=\(sessions.count)")
        for s in sessions.prefix(5) {
            let cost = aggregator.cost(for: s)
            let costText = cost.map { String(format: "$%.4f", $0) } ?? "n/a"
            print("  - \(s.projectName) [\(s.state.rawValue)] ev=\(s.lastEvent.rawValue) \(s.usage.total) tok \(costText) model=\(s.model ?? "?")\(s.scheduledTask.map { " task=\($0)" } ?? "")\(s.entrypoint.map { " via=\($0)" } ?? "")\(s.isUnattended ? " unattended" : "")")
        }
    }
    print("total sessions: \(total)")
    exit(total > 0 ? 0 : 2)
}

/// The value after `flag` on the command line, if any.
func argument(after flag: String) -> String? {
    CommandLine.arguments.firstIndex(of: flag).flatMap { i in
        i + 1 < CommandLine.arguments.count ? CommandLine.arguments[i + 1] : nil
    }
}

// `Vibra --query [--attention] [--agent <kind>]` prints the menu's live
// sessions as JSON, for scripts and agents. Same pipeline and settings as the
// menu. Never titles or message content.
if CommandLine.arguments.contains("--query") {
    let agentFilter = argument(after: "--agent")
    if let agentFilter, AgentKind(rawValue: agentFilter) == nil {
        FileHandle.standardError.write(Data(
            "unknown agent \(agentFilter); one of: \(AgentKind.allCases.map(\.rawValue).joined(separator: ", "))\n".utf8))
        exit(1)
    }
    let store = SessionStore(adapters: AdapterRegistry.all())
    nonisolated(unsafe) var status: Int32? = nil
    Task { @MainActor in
        await store.requestRefresh()
        let output = QueryOutput(
            sessions: store.sessions,
            settings: store.settings,
            now: Date(),
            attentionOnly: CommandLine.arguments.contains("--attention"),
            agent: agentFilter.flatMap(AgentKind.init(rawValue:))
        )
        if let data = try? output.json() {
            FileHandle.standardOutput.write(data)
            FileHandle.standardOutput.write(Data("\n".utf8))
            status = 0
        } else {
            status = 1
        }
    }
    let deadline = Date().addingTimeInterval(300)
    while status == nil && Date() < deadline {
        RunLoop.main.run(mode: .default, before: Date().addingTimeInterval(0.05))
    }
    exit(status ?? 1)
}

// `Vibra --dump-menu` prints the menu's structure for the sessions on disk.
// Keys, states and codes only - never a title, path or branch.
if CommandLine.arguments.contains("--dump-menu") {
    let store = SessionStore(adapters: AdapterRegistry.all())
    nonisolated(unsafe) var done = false
    Task { @MainActor in
        await store.requestRefresh()
        let now = Date()
        let model = SessionMenuModel.build(store.snapshot, now: now)
        for line in model.diagnosticLines(store.snapshot, now: now) { print(line) }
        done = true
    }
    let deadline = Date().addingTimeInterval(300)
    while !done && Date() < deadline {
        RunLoop.main.run(mode: .default, before: Date().addingTimeInterval(0.05))
    }
    exit(done ? 0 : 1)
}

// `Vibra --setup-close-check` closes the setup window and reports whether that
// finished setup. Use with VIBRA_PREFS_DOMAIN so it writes no real preference.
if CommandLine.arguments.contains("--setup-close-check") {
    _ = NSApplication.shared
    NSApp.setActivationPolicy(.accessory)
    let complete = SetupWindowController().runCloseCheck()
    print("setup complete after close: \(complete)")
    exit(complete ? 0 : 1)
}

// `Vibra --menu-check` builds the real menu, then invokes its first Session
// Details item, and reports the window that opened. Never session content.
if CommandLine.arguments.contains("--menu-check") {
    _ = NSApplication.shared
    NSApp.setActivationPolicy(.accessory)
    let store = SessionStore(adapters: AdapterRegistry.all())
    let controller = MenuBarController(store: store)
    nonisolated(unsafe) var status: Int32? = nil
    Task { @MainActor in
        await store.requestRefresh()
        status = controller.runMenuCheck() ? 0 : 1
    }
    let deadline = Date().addingTimeInterval(300)
    while status == nil && Date() < deadline {
        RunLoop.main.run(mode: .default, before: Date().addingTimeInterval(0.05))
    }
    exit(status ?? 1)
}

// `Vibra --history-stats [--days N]` counts the questions the History window
// would show, per day and agent. Counts only - never question text.
if CommandLine.arguments.contains("--history-stats") {
    let days = HistoryIndex.clampDays(argument(after: "--days").flatMap(Int.init) ?? 7)
    let ingest = HistoryIngest(adapters: AdapterRegistry.all())
    nonisolated(unsafe) var finished = false
    Task.detached {
        let records = await ingest.collect(windowDays: days)
        let bytes = await ingest.lastBytesRead
        let index = HistoryIndex.build(records, windowDays: days, now: Date())
        print(HistoryStats.format(index, windowDays: days, bytesRead: bytes), terminator: "")
        finished = true
    }
    let deadline = Date().addingTimeInterval(300)
    while !finished && Date() < deadline {
        RunLoop.current.run(mode: .default, before: Date().addingTimeInterval(0.05))
    }
    exit(finished ? 0 : 1)
}

// `Vibra --evidence-stats [--days N]` counts what Session Details would show
// for each Claude Code and Codex session in the window. Counts only - never a
// command, a path or output.
if CommandLine.arguments.contains("--evidence-stats") {
    let days = max(1, argument(after: "--days").flatMap(Int.init) ?? 14)
    let adapters = AdapterRegistry.all()
    nonisolated(unsafe) var finished = false
    Task.detached {
        let sessions = await SessionIngest(adapters: adapters, horizon: Double(days) * 86_400).refresh()
        let ingest = EvidenceIngest(adapters: adapters)
        var rows: [(agent: AgentKind, fold: EvidenceFold)] = []
        for session in sessions where EvidenceCoverage.agents.contains(session.agent) {
            if let fold = await ingest.collect(for: session) { rows.append((session.agent, fold)) }
        }
        print(EvidenceStats.format(rows), terminator: "")
        finished = true
    }
    let deadline = Date().addingTimeInterval(300)
    while !finished && Date() < deadline {
        RunLoop.current.run(mode: .default, before: Date().addingTimeInterval(0.05))
    }
    exit(finished ? 0 : 1)
}

// `Vibra --wait-stats [--days N | --from YYYY-MM-DD --to YYYY-MM-DD]` counts
// how long Claude Code and Codex sessions waited on the human. Counts and
// durations only - never an id, a path or text. `VIBRA_NOW` pins `--days`.
if CommandLine.arguments.contains("--wait-stats") {
    func flag(_ name: String) -> String?? {
        CommandLine.arguments.contains(name) ? .some(argument(after: name)) : nil
    }
    var nowMs = EpochMs((Date().timeIntervalSince1970 * 1000).rounded())
    if let pinned = ProcessInfo.processInfo.environment["VIBRA_NOW"], !pinned.isEmpty {
        guard let ms = epochMs(fromTimestamp: pinned) else {
            FileHandle.standardError.write(Data("VIBRA_NOW must be an ISO 8601 date-time, got \(pinned)\n".utf8))
            exit(2)
        }
        nowMs = ms
    }
    let window: WaitWindow
    switch WaitWindow.parse(
        days: flag("--days"), from: flag("--from"), to: flag("--to"), now: nowMs, timeZone: .current
    ) {
    case .success(let parsed): window = parsed
    case .failure(.usage(let message)):
        FileHandle.standardError.write(Data(
            "usage: Vibra --wait-stats [--days N | --from YYYY-MM-DD --to YYYY-MM-DD]: \(message)\n".utf8))
        exit(2)
    }
    let ingest = WaitIngest(adapters: AdapterRegistry.all())
    nonisolated(unsafe) var finished = false
    Task.detached {
        let started = Date()
        let rows = await ingest.collect(since: window.lo)
        print(WaitStats.format(rows, window: window), terminator: "")
        let bytes = await ingest.lastBytesRead
        let seconds = String(format: "%.2f", Date().timeIntervalSince(started))
        FileHandle.standardError.write(Data("read \(bytes) bytes in \(seconds) s\n".utf8))
        finished = true
    }
    let deadline = Date().addingTimeInterval(600)
    while !finished && Date() < deadline {
        RunLoop.current.run(mode: .default, before: Date().addingTimeInterval(0.05))
    }
    if !finished { FileHandle.standardError.write(Data("wait-stats: gave up after 600 s\n".utf8)) }
    exit(finished ? 0 : 1)
}

// `Vibra --incidents [--days N] [--json]` prints what the incident monitor
// finds: enums, dates, counts and hashed ids, never a command, a path or a key.
// It reads the user's answers and never writes, so it cannot silence an alert.
if CommandLine.arguments.contains("--incidents") {
    let days = max(1, argument(after: "--days").flatMap(Int.init) ?? 7)
    let asJSON = CommandLine.arguments.contains("--json")
    let adapters = AdapterRegistry.all()
    nonisolated(unsafe) var finished = false
    Task.detached {
        let store = IncidentStore(readOnly: true)
        let monitor = IncidentMonitor(adapters: adapters, store: store, notifies: false, deliver: { _ in })
        let started = Date()
        let stats = await monitor.poll()
        let cutoff = started.addingTimeInterval(-Double(days) * 86_400)
        let rows = await monitor.rows().filter { $0.incident.completedAt >= cutoff }
        if asJSON {
            if let data = try? IncidentJSON.encode(rows) {
                FileHandle.standardOutput.write(data)
                print()
            }
        } else {
            print(IncidentText.render(rows), terminator: "")
        }
        let seconds = String(format: "%.2f", Date().timeIntervalSince(started))
        FileHandle.standardError.write(Data("read \(stats.bytesRead) bytes in \(seconds) s\n".utf8))
        finished = true
    }
    let deadline = Date().addingTimeInterval(600)
    while !finished && Date() < deadline {
        RunLoop.current.run(mode: .default, before: Date().addingTimeInterval(0.05))
    }
    exit(finished ? 0 : 1)
}

// `Vibra --show-report | --show-history | --show-settings [--snapshot <path>]`
// launches the GUI, opens that window, optionally writes the window's own
// rendered pixels to a PNG, and reports what it rendered. Used to confirm the
// window actually draws.
/// A detail window for `--show-detail <session id>`, built from the sessions on
/// disk. With `--vanished` the session is left out of the snapshot, the state
/// the window keeps after a session exits. An unknown id exits with status 1.
@MainActor
func detailDiagnostic(sessionID: String?) -> any RenderableWindow {
    let store = SessionStore(adapters: AdapterRegistry.all())
    nonisolated(unsafe) var done = false
    Task { @MainActor in
        await store.requestRefresh()
        done = true
    }
    while !done { RunLoop.main.run(mode: .default, before: Date().addingTimeInterval(0.05)) }
    guard let session = store.sessions.first(where: { $0.id == sessionID }) else {
        print("no session with that id")
        exit(1)
    }
    var snapshot = store.snapshot
    if CommandLine.arguments.contains("--vanished") {
        snapshot.sessions.removeAll { $0.key == session.key }
    }
    let ingest = EvidenceIngest(adapters: AdapterRegistry.all())
    let controller = SessionDetailWindowController(
        onReturn: { _ in }, onHistory: { _ in }, evidence: { await ingest.evidence(for: $0) })
    controller.prepare(session: session, snapshot: snapshot)
    let deadline = Date().addingTimeInterval(120)
    while !controller.evidenceSettled && Date() < deadline {
        RunLoop.main.run(mode: .default, before: Date().addingTimeInterval(0.05))
    }
    return controller
}

/// The window over a one-shot read that notifies nothing and writes nothing.
@MainActor
func incidentsDiagnostic() -> any RenderableWindow {
    let store = IncidentStore(readOnly: true)
    let monitor = IncidentMonitor(adapters: AdapterRegistry.all(), store: store, notifies: false, deliver: { _ in })
    nonisolated(unsafe) var done = false
    Task.detached {
        await monitor.poll()
        done = true
    }
    while !done { RunLoop.main.run(mode: .default, before: Date().addingTimeInterval(0.05)) }
    return IncidentsWindowController(monitor: monitor, store: store, onJump: { _ in })
}

let showWindow = ["--show-report", "--show-history", "--show-settings", "--show-setup", "--show-detail", "--show-incidents"]
    .first { CommandLine.arguments.contains($0) }
if let showWindow {
    let snapshotPath = argument(after: "--snapshot")
    let app = NSApplication.shared
    let controller: any RenderableWindow
    switch showWindow {
    case "--show-history": controller = HistoryWindowController(adapters: AdapterRegistry.all())
    case "--show-settings": controller = SettingsWindowController()
    case "--show-setup": controller = SetupWindowController()
    case "--show-detail": controller = detailDiagnostic(sessionID: argument(after: "--show-detail"))
    case "--show-incidents": controller = incidentsDiagnostic()
    default: controller = ReportWindowController(adapters: AdapterRegistry.all())
    }
    let delegate = ReportOnlyDelegate(controller: controller, snapshotPath: snapshotPath)
    app.delegate = delegate
    app.setActivationPolicy(.regular)
    app.run()
}

// LSUIElement in the bundle Info.plist keeps this out of the Dock and the app
// switcher; the status item is the app's entire presence.
let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
