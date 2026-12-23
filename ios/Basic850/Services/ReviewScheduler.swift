import Foundation

enum ReviewScheduler {
    static func apply(_ grade: ReviewGrade, to progress: WordProgress, now: Date = Date()) -> WordProgress {
        var next = progress
        next.lastReviewedAt = now
        next.reps += 1

        switch grade {
        case .again:
            next.lapses += 1
            next.ease = max(1.3, next.ease - 0.2)
            next.intervalDays = 0
            next.dueAt = now.addingTimeInterval(10 * 60)
            next.masteryState = 1
            next.wrongCount += 1
        case .hard:
            next.ease = max(1.3, next.ease - 0.05)
            next.intervalDays = max(1, next.intervalDays * 1.2)
            next.dueAt = Calendar.current.date(byAdding: .day, value: Int(next.intervalDays.rounded()), to: now)
            next.masteryState = 1
            next.correctCount += 1
        case .good:
            if progress.reps == 0 {
                next.intervalDays = 1
            } else if progress.reps == 1 {
                next.intervalDays = 3
            } else {
                next.intervalDays = max(1, next.intervalDays * next.ease)
            }
            next.dueAt = Calendar.current.date(byAdding: .day, value: Int(next.intervalDays.rounded()), to: now)
            next.correctCount += 1
            next.masteryState = next.intervalDays >= 7 && next.reps >= 3 ? 2 : 1
        case .easy:
            next.ease = min(2.8, next.ease + 0.1)
            if progress.reps == 0 {
                next.intervalDays = 3
            } else {
                next.intervalDays = max(3, next.intervalDays * next.ease * 1.3)
            }
            next.dueAt = Calendar.current.date(byAdding: .day, value: Int(next.intervalDays.rounded()), to: now)
            next.correctCount += 1
            next.masteryState = next.intervalDays >= 7 ? 2 : 1
        }

        return next
    }

    static func isDue(_ progress: WordProgress, now: Date = Date()) -> Bool {
        guard progress.masteryState > 0 || progress.reps > 0 || progress.wrongCount > 0 else { return false }
        guard let dueAt = progress.dueAt else { return true }
        return dueAt <= now
    }
}
