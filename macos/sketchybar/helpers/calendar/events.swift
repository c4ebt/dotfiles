// Prints today's calendar events, one per line:
//   start|end|allday(0/1)|title
//
// READ-ONLY by design: this only calls calendars(for:), predicateForEvents
// and events(matching:). It never calls save(), remove() or commit(), so it
// cannot create, modify or delete anything in your calendars.
import EventKit
import Foundation

let store = EKEventStore()

func fail(_ msg: String) -> Never {
  print("ERR|\(msg)")
  exit(1)
}

let status = EKEventStore.authorizationStatus(for: .event)
if status == .notDetermined {
  let sem = DispatchSemaphore(value: 0)
  store.requestFullAccessToEvents { _, _ in sem.signal() }
  _ = sem.wait(timeout: .now() + 60)
}
guard EKEventStore.authorizationStatus(for: .event) == .fullAccess else {
  fail("no calendar access")
}

let cal = Calendar.current
let start = cal.startOfDay(for: Date())
let end = cal.date(byAdding: .day, value: 1, to: start)!
let predicate = store.predicateForEvents(withStart: start, end: end, calendars: nil)

let fmt = DateFormatter()
fmt.dateFormat = "HH:mm"

let events = store.events(matching: predicate)
  .filter { event in
    // Skip events you declined.
    let me = event.attendees?.first { $0.isCurrentUser }
    return me?.participantStatus != .declined
  }
  .sorted { ($0.isAllDay ? 0 : 1, $0.startDate) < ($1.isAllDay ? 0 : 1, $1.startDate) }

for e in events {
  let title = (e.title ?? "(no title)").replacingOccurrences(of: "|", with: "/")
  print("\(fmt.string(from: e.startDate))|\(fmt.string(from: e.endDate))|\(e.isAllDay ? 1 : 0)|\(title)")
}
