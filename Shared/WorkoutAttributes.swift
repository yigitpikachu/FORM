import ActivityKit
import Foundation

struct WorkoutAttributes: ActivityAttributes {
  let id: UUID
  let day: String
  let start: Date
  struct ContentState: Codable, Hashable {
    let completed: Int
    let planned: Int
    let until: Date?
    let upcoming: String?
  }
}
