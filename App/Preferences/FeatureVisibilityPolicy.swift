enum FeatureVisibilityEffect: Equatable {
    case refreshCalendar
    case clearCalendar
    case refreshCamera
    case stopCameraMirror
}

enum FeatureVisibilityPolicy {
    static func effects(
        calendarTodayEnabled: Bool,
        cameraMirrorEnabled: Bool
    ) -> [FeatureVisibilityEffect] {
        [
            calendarTodayEnabled ? .refreshCalendar : .clearCalendar,
            cameraMirrorEnabled ? .refreshCamera : .stopCameraMirror
        ]
    }
}
