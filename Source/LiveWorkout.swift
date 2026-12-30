import ActivityKit
import Foundation
import OSLog

struct LiveWorkout: Equatable {
  let attributes: WorkoutAttributes
  let state: WorkoutAttributes.ContentState

  init(_ session: Session) {
    attributes = WorkoutAttributes(id: session.id, day: session.day, start: session.start)
    state = .init(
      completed: session.completed, planned: session.planned, until: session.until,
      upcoming: session.until == nil ? nil : session.upcoming)
  }

  static func == (lhs: Self, rhs: Self) -> Bool {
    lhs.attributes.id == rhs.attributes.id && lhs.state == rhs.state
  }

  static func sync(_ workout: Self?) async {
    typealias Live = Activity<WorkoutAttributes>
    for activity in Live.activities where activity.attributes.id != workout?.attributes.id {
      await activity.end(nil, dismissalPolicy: .immediate)
    }
    guard let workout, !Task.isCancelled, ActivityAuthorizationInfo().areActivitiesEnabled else {
      return
    }
    let content = ActivityContent(state: workout.state, staleDate: workout.state.until)
    if let existing = Live.activities.first(where: { $0.attributes.id == workout.attributes.id }) {
      await existing.update(content)
    } else {
      do {
        _ = try Live.request(attributes: workout.attributes, content: content, pushType: nil)
      } catch {
        Logger(subsystem: "FORM", category: "Live").error(
          "Canlı etkinlik başlatılamadı: \(error.localizedDescription, privacy: .public)")
      }
    }
  }
}
