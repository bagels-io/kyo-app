import Foundation
import Testing
@testable import KyoCore

@Suite struct ButtonHintTests {
    @Test func snoozeSaysWhenItComesBack() {
        #expect(ButtonHint.snooze(seconds: 120) == "Snooze: back in 2 min")
        #expect(ButtonHint.snooze(seconds: 30) == "Snooze: back in 30 sec")
        #expect(ButtonHint.snooze(seconds: 3600) == "Snooze: back in 1 hr")
    }

    @Test func dismissingTheFinalStageEndsTheReminders() {
        for phase in [ReminderPhase.upcoming, .countdown, .started, .overdue] {
            #expect(ButtonHint.dismiss(phase, config: .standard) == "Dismiss: no more reminders for this meeting")
        }
    }

    @Test func dismissingAnEarlyNudgeSaysWhenTheNextOneComes() {
        let config = ReminderConfig.standard(leadMinutes: 10)
        #expect(ButtonHint.dismiss(.headsUp, config: config) == "Dismiss: hide until 15 min before")
        #expect(ButtonHint.dismiss(.approaching, config: config) == "Dismiss: hide until 10 min before")
    }
}
