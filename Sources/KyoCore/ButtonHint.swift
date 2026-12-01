import Foundation

/// What the panel's small round buttons do, shown when the pointer rests on them.
/// Snooze always comes back; dismiss does not, at least not for this stage.
public enum ButtonHint {
    public static func snooze(seconds: Int) -> String {
        "Snooze: back in \(duration(TimeInterval(seconds)))"
    }

    public static func dismiss(_ phase: ReminderPhase, config: ReminderConfig) -> String {
        switch phase.stage {
        case .headsUp: "Dismiss: hide until \(duration(config.approachLead)) before"
        case .approaching: "Dismiss: hide until \(duration(config.stayLead)) before"
        case .main: "Dismiss: no more reminders for this meeting"
        }
    }

    /// "30 sec", "2 min", "1 hr".
    static func duration(_ seconds: TimeInterval) -> String {
        let whole = Int(seconds.rounded())
        if whole < 60 { return "\(whole) sec" }
        if whole % 3600 == 0 { return "\(whole / 3600) hr" }
        return "\(whole / 60) min"
    }
}
