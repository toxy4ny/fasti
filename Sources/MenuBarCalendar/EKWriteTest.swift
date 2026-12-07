import EventKit
import Foundation

/// Самотест пути записи: `./MenuBarCalendar --ek-write-test`
/// Создаёт событие на сегодня, читает обратно, удаляет. Те же вызовы, что в saveNewEvent().
enum EKWriteTest {
    static func run() {
        var lines: [String] = []
        func log(_ s: String) { lines.append(s); print(s) }
        defer {
            let out = lines.joined(separator: "\n") + "\n"
            try? out.write(toFile: "/tmp/mbc_selftest.txt", atomically: true, encoding: .utf8)
        }

        let store = EKEventStore()
        let sem = DispatchSemaphore(value: 0)

        store.requestFullAccessToEvents { granted, _ in
            defer { sem.signal() }
            guard granted else { log("FAIL: no calendar access"); return }
            guard let cal = store.defaultCalendarForNewEvents else {
                log("FAIL: no writable calendar"); return
            }

            let title = "MenuBarCalendar self-test (auto-deleted)"
            let now = Date()
            let event = EKEvent(eventStore: store)
            event.title = title
            event.calendar = cal
            event.startDate = now
            event.endDate = now.addingTimeInterval(3600)

            do {
                try store.save(event, span: .thisEvent, commit: true)
                log("SAVE OK")
            } catch {
                log("FAIL save: \(error.localizedDescription)")
                return
            }

            let dayStart = Calendar.current.startOfDay(for: now)
            let dayEnd = Calendar.current.date(byAdding: .day, value: 1, to: dayStart)!
            let predicate = store.predicateForEvents(withStart: dayStart, end: dayEnd, calendars: nil)
            let found = store.events(matching: predicate).filter { $0.title == title }
            log("READBACK: \(found.count) event(s)")

            for stale in found {
                do {
                    try store.remove(stale, span: .thisEvent, commit: true)
                    log("CLEANUP OK")
                } catch {
                    log("FAIL cleanup: \(error.localizedDescription)")
                }
            }
        }
        _ = sem.wait(timeout: .now() + 15)
    }
}
