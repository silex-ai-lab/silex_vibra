import Foundation

/// Whether a session can still be jumped to. `unknown` is an agent that
/// publishes no session->process link (OpenCode, Hermes): not knowing is not
/// the same as knowing it exited. Ordered so a higher case wins a tie.
public enum JumpLiveness: Int, Comparable, Sendable {
    case exited, unknown, running

    public static func < (a: JumpLiveness, b: JumpLiveness) -> Bool { a.rawValue < b.rawValue }

    /// `runningBundleIDs` are the apps currently running, for sessions that
    /// live inside an editor window instead of a process of their own.
    public static func of(_ session: Session, locator: ProcessLocator,
                          runningBundleIDs: Set<String>) -> JumpLiveness {
        if session.desktopSessionID != nil { return .running }
        if let bundleID = session.editorBundleID {
            return runningBundleIDs.contains(bundleID) ? .running : .exited
        }
        switch session.agent {
        case .claudeCode, .codex:
            return locator.locate(sessionID: session.id, agent: session.agent) != nil ? .running : .exited
        case .openCode, .hermes, .cursor, .vsCode:
            return .unknown
        }
    }
}

/// The session `Vibra --jump <name>` acts on, chosen without touching any
/// process so the rule is testable. Several sessions can share a project name;
/// a finished one must not shadow one that is still running.
public enum JumpTarget: Equatable {
    case chosen(Session, JumpLiveness)
    /// `pathHint` is the folder name to retry with when the argument was a path.
    case noMatch(pathHint: String?)

    public static let recentWindow: TimeInterval = 12 * 3600

    public static func choose(
        _ wanted: String,
        among sessions: [Session],
        now: Date,
        liveness: (Session) -> JumpLiveness
    ) -> JumpTarget {
        let best = sessions
            .filter { now.timeIntervalSince($0.lastActivity) <= recentWindow
                && ($0.projectName == wanted || $0.id == wanted) }
            .map { ($0, liveness($0)) }
            .max { ($0.1, $0.0.lastActivity) < ($1.1, $1.0.lastActivity) }
        if let (session, live) = best { return .chosen(session, live) }
        let hint = wanted.contains("/") ? URL(fileURLWithPath: wanted).lastPathComponent : nil
        return .noMatch(pathHint: hint)
    }
}
