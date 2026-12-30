import ActivityKit
import SwiftUI
import WidgetKit

@main struct WorkoutLive: Widget {
  typealias Context = ActivityViewContext<WorkoutAttributes>
  func clock(_ context: Context) -> some View {
    Group {
      if let end = context.state.until, end > context.attributes.start, !context.isStale {
        Text(timerInterval: context.attributes.start...end, countsDown: true)
          .foregroundStyle(.orange)
      } else {
        Text(context.attributes.start, style: .timer)
      }
    }.monospacedDigit().lineLimit(1).minimumScaleFactor(0.7).multilineTextAlignment(.trailing)
  }
  func panel(_ context: Context) -> some View {
    HStack {
      VStack(alignment: .leading, spacing: 4) {
        Text("FORM /").font(.caption.bold()).foregroundStyle(.red)
        Text(context.attributes.day).font(.headline)
        if let next = context.state.upcoming { Text(next).font(.caption).lineLimit(2) }
        Text("\(context.state.completed) / \(context.state.planned) set").font(.subheadline)
      }
      Spacer()
      VStack(alignment: .trailing) {
        Text(context.state.until != nil && !context.isStale ? "Dinlenme" : "Antrenman").font(
          .caption)
        clock(context).font(.title2).frame(width: 116)
      }
    }
  }
  var body: some WidgetConfiguration {
    ActivityConfiguration(for: WorkoutAttributes.self) { context in
      panel(context).padding()
    } dynamicIsland: { context in
      DynamicIsland {
        DynamicIslandExpandedRegion(.bottom) { panel(context).padding(.horizontal, 8) }
      } compactLeading: {
        Text("\(context.state.completed)/\(context.state.planned)").font(.caption.bold())
          .foregroundStyle(.red)
      } compactTrailing: {
        clock(context).frame(width: 58)
      } minimal: {
        Image(systemName: "dumbbell.fill").foregroundStyle(.red)
      }
    }
  }
}
