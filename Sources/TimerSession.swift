import Foundation

enum TimerSession {
    static let workMinutes = [30, 50, 60]
    static let breakMinutes = [2, 5, 10]

    case idle
    case working(until: ContinuousClock.Instant)
    case breakDue
    case resting(until: ContinuousClock.Instant)
    case breakFinished

    init(workMinutes: Int, now: ContinuousClock.Instant = .now) {
        self = .working(until: now.advanced(by: .seconds(workMinutes * 60)))
    }

    init(breakMinutes: Int, now: ContinuousClock.Instant = .now) {
        self = .resting(until: now.advanced(by: .seconds(breakMinutes * 60)))
    }

    mutating func update(now: ContinuousClock.Instant) {
        switch self {
        case .working(let deadline) where now >= deadline:
            self = .breakDue
        case .resting(let deadline) where now >= deadline:
            self = .breakFinished
        default:
            break
        }
    }

    func countdown(now: ContinuousClock.Instant) -> String? {
        let deadline: ContinuousClock.Instant
        switch self {
        case .working(let end), .resting(let end):
            deadline = end
        default:
            return nil
        }

        let remaining = now.duration(to: deadline).components
        let seconds = max(0, remaining.seconds + (remaining.attoseconds > 0 ? 1 : 0))
        return String(format: "%lld:%02lld", seconds / 60, seconds % 60)
    }
}
