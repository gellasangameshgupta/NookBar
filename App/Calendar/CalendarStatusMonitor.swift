import Combine
import EventKit
import Foundation

struct CalendarEvent: Identifiable, Equatable {
    let id: String
    let title: String
    let startDate: Date
}

enum CalendarAccessState: Equatable {
    case notDetermined
    case authorized
    case denied
}

protocol CalendarEventProviding {
    func accessState() -> CalendarAccessState
    func requestAccess(completion: @escaping (CalendarAccessState) -> Void)
    func eventsToday() -> [CalendarEvent]
}

final class CalendarStatusMonitor: ObservableObject {
    @Published private(set) var accessState: CalendarAccessState
    @Published private(set) var events: [CalendarEvent] = []

    private let provider: CalendarEventProviding
    private var isEnabled = true

    init(provider: CalendarEventProviding = SystemCalendarEventProvider()) {
        self.provider = provider
        accessState = provider.accessState()
    }

    func refresh() {
        accessState = provider.accessState()
        events = isEnabled && accessState == .authorized ? provider.eventsToday() : []
    }

    func requestAccess() {
        provider.requestAccess { [weak self] state in
            DispatchQueue.main.async {
                self?.accessState = state
                self?.events = self?.isEnabled == true && state == .authorized ? self?.provider.eventsToday() ?? [] : []
            }
        }
    }

    func setEnabled(_ enabled: Bool) {
        isEnabled = enabled
        if !enabled {
            events = []
        }
    }
}

private final class SystemCalendarEventProvider: CalendarEventProviding {
    private let store = EKEventStore()

    func accessState() -> CalendarAccessState {
        switch EKEventStore.authorizationStatus(for: .event) {
        case .fullAccess, .authorized:
            .authorized
        case .notDetermined:
            .notDetermined
        default:
            .denied
        }
    }

    func requestAccess(completion: @escaping (CalendarAccessState) -> Void) {
        store.requestFullAccessToEvents { [weak self] granted, _ in
            completion(granted ? .authorized : self?.accessState() ?? .denied)
        }
    }

    func eventsToday() -> [CalendarEvent] {
        let calendar = Calendar.current
        let start = calendar.startOfDay(for: Date())
        let end = calendar.date(byAdding: .day, value: 1, to: start) ?? start
        let predicate = store.predicateForEvents(withStart: start, end: end, calendars: nil)
        return store.events(matching: predicate)
            .filter { !$0.isAllDay }
            .sorted { $0.startDate < $1.startDate }
            .map { CalendarEvent(id: $0.eventIdentifier, title: $0.title ?? "Untitled event", startDate: $0.startDate) }
    }
}
