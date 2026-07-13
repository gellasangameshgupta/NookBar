import XCTest
@testable import NookBar

final class CalendarStatusMonitorTests: XCTestCase {
    func testDeniedAccessDoesNotExposeEvents() {
        let monitor = CalendarStatusMonitor(provider: TestCalendarProvider(state: .denied, events: [event("Private")]))
        monitor.refresh()
        XCTAssertEqual(monitor.accessState, .denied)
        XCTAssertTrue(monitor.events.isEmpty)
    }

    func testAuthorizedAccessShowsSortedTodayEvents() {
        let later = event("Later", offset: 3600)
        let earlier = event("Earlier", offset: 600)
        let monitor = CalendarStatusMonitor(provider: TestCalendarProvider(state: .authorized, events: [later, earlier]))
        monitor.refresh()
        XCTAssertEqual(monitor.events.map(\.title), ["Later", "Earlier"])
    }

    func testDisabledCalendarClearsAndDoesNotRefreshEvents() {
        let provider = TestCalendarProvider(state: .authorized, events: [event("Private")])
        let monitor = CalendarStatusMonitor(provider: provider)

        monitor.refresh()
        monitor.setEnabled(false)
        monitor.refresh()

        XCTAssertTrue(monitor.events.isEmpty)
        XCTAssertEqual(provider.eventsTodayCallCount, 1)
    }

    private func event(_ title: String, offset: TimeInterval = 0) -> CalendarEvent {
        CalendarEvent(id: UUID().uuidString, title: title, startDate: Date().addingTimeInterval(offset))
    }
}

private final class TestCalendarProvider: CalendarEventProviding {
    let state: CalendarAccessState
    let events: [CalendarEvent]
    private(set) var eventsTodayCallCount = 0
    init(state: CalendarAccessState, events: [CalendarEvent]) { self.state = state; self.events = events }
    func accessState() -> CalendarAccessState { state }
    func requestAccess(completion: @escaping (CalendarAccessState) -> Void) { completion(state) }
    func eventsToday() -> [CalendarEvent] {
        eventsTodayCallCount += 1
        return events
    }
}
