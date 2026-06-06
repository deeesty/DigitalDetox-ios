import Foundation
import EventKit

class CalendarManager {
    
    private let eventStore = EKEventStore()

    func requestAccess(completion: @escaping (Bool) -> Void) {
        eventStore.requestFullAccessToEvents { granted, error in
            DispatchQueue.main.async {
                if let error = error {
                    print("Calendar error: \(error.localizedDescription)")
                }
                completion(granted)
            }
        }
    }
    
    func hasCurrentEvent() -> Bool {
        let now = Date()
        let calendar = Calendar.current
        let startOfDay = calendar.startOfDay(for: now)
        let endOfDay = calendar.date(byAdding: .day, value: 1, to: startOfDay)!
        
        let predicate = eventStore.predicateForEvents(withStart: startOfDay, end: endOfDay, calendars: nil)
        let events = eventStore.events(matching: predicate)
        
        return events.contains { event in
            guard let startDate = event.startDate, let endDate = event.endDate else { return false }
            return now >= startDate && now <= endDate
        }
    }
    
    func getUpcomingEvents(hours: Int = 2) -> [EKEvent] {
        let now = Date()
        guard let endDate = Calendar.current.date(byAdding: .hour, value: hours, to: now) else { return [] }
        
        let predicate = eventStore.predicateForEvents(withStart: now, end: endDate, calendars: nil)
        return eventStore.events(matching: predicate)
    }
}
