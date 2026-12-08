import Foundation
import Testing
@testable import VibraCore

/// `Vibra --jump <name>` once took the first same-named session it discovered,
/// so a finished session hid a running one and the jump failed.
struct JumpTargetTests {
    private let now = Date(timeIntervalSince1970: 1_790_000_000)

    private func session(_ id: String, agent: AgentKind = .claudeCode,
                         cwd: String = "/Users/me/workplace/silex_vibra",
                         minutesAgo: Double = 1) -> Session {
        Session(id: id, agent: agent, cwd: cwd,
                startedAt: now.addingTimeInterval(-86_400),
                lastActivity: now.addingTimeInterval(-minutesAgo * 60))
    }

    // MARK: - Choosing among same-named sessions

    @Test func runningSessionWinsOverANewerFinishedOneWithTheSameName() {
        let finished = session("finished", minutesAgo: 1)
        let live = session("live", minutesAgo: 30)
        let target = JumpTarget.choose("silex_vibra", among: [finished, live], now: now) {
            $0.id == "live" ? .running : .exited
        }
        #expect(target == .chosen(live, .running))
    }

    @Test func runningSessionWinsOverANewerUnverifiableOne() {
        let unverifiable = session("opencode", agent: .openCode, minutesAgo: 1)
        let live = session("live", minutesAgo: 30)
        let target = JumpTarget.choose("silex_vibra", among: [unverifiable, live], now: now) {
            $0.id == "live" ? .running : .unknown
        }
        #expect(target == .chosen(live, .running))
    }

    @Test func onlyFinishedSessionsChooseTheMostRecent() {
        let older = session("older", minutesAgo: 90)
        let newer = session("newer", minutesAgo: 5)
        let target = JumpTarget.choose("silex_vibra", among: [older, newer], now: now) { _ in .exited }
        #expect(target == .chosen(newer, .exited))
    }

    @Test func aPathArgumentSuggestsItsFolderName() {
        let target = JumpTarget.choose("/Users/me/workplace/silex_vibra",
                                       among: [session("a")], now: now) { _ in .running }
        #expect(target == .noMatch(pathHint: "silex_vibra"))
    }

    @Test func aSessionOutsideTheRecentWindowDoesNotMatch() {
        let stale = session("stale", minutesAgo: 13 * 60)
        let target = JumpTarget.choose("silex_vibra", among: [stale], now: now) { _ in .running }
        #expect(target == .noMatch(pathHint: nil))
    }

    @Test func aSessionIDMatchesRegardlessOfProjectName() {
        let other = session("abc-123", cwd: "/elsewhere/other")
        let target = JumpTarget.choose("abc-123", among: [other], now: now) { _ in .running }
        #expect(target == .chosen(other, .running))
    }

    // MARK: - Liveness per agent

    private func locator(livePID: Int32? = nil, sessionID: String = "live") throws -> ProcessLocator {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("JumpTargetTests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        if let livePID {
            let record = #"{"pid":\#(livePID),"sessionId":"\#(sessionID)","cwd":"/x"}"#
            try Data(record.utf8).write(to: dir.appendingPathComponent("\(livePID).json"))
        }
        return ProcessLocator(claudeSessionsDir: dir, codexLocksDir: dir)
    }

    @Test func claudeSessionIsRunningOnlyWithALivePidRecord() throws {
        let withRecord = try locator(livePID: getpid())
        #expect(JumpLiveness.of(session("live"), locator: withRecord, runningBundleIDs: []) == .running)
        #expect(JumpLiveness.of(session("live"), locator: try locator(), runningBundleIDs: []) == .exited)
    }

    @Test func editorChatFollowsWhetherItsEditorIsRunning() throws {
        let chat = session("chat", agent: .vsCode)
        let bundle = try #require(chat.editorBundleID)
        #expect(JumpLiveness.of(chat, locator: try locator(), runningBundleIDs: [bundle]) == .running)
        #expect(JumpLiveness.of(chat, locator: try locator(), runningBundleIDs: []) == .exited)
    }

    @Test func agentsWithoutAProcessLinkAreUnknownNotExited() throws {
        for agent in [AgentKind.openCode, .hermes] {
            #expect(JumpLiveness.of(session("x", agent: agent), locator: try locator(), runningBundleIDs: []) == .unknown)
        }
    }
}
