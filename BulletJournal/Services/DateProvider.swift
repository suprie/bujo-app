import Foundation

/// Injectable date source so carry-over, stats, and boundary logic can be tested deterministically.
protocol DateProvider: Sendable {
    var now: Date { get }
    var calendar: Calendar { get }
}

struct SystemDateProvider: DateProvider {
    var now: Date { .now }
    var calendar: Calendar { .current }
}

struct FixedDateProvider: DateProvider {
    let now: Date
    let calendar: Calendar

    init(now: Date, calendar: Calendar = .current) {
        self.now = now
        self.calendar = calendar
    }
}
