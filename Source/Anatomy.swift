import SwiftUI

// Coordinates in a 286 × 300 artboard. Each contour is mirrored about the spine.
// The same paths drive coloring and hit testing.
private struct Anatomy {
  struct Layer {
    let shape: Path
    let group: String?
    let kind: Style
  }
  enum Style { case body, detail, shorts, muscle }
  static let layers: [Layer] = {
    var layers = [Layer]()
    for back in [false, true] {
      for sign: CGFloat in [-1, 1] {
        func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
          CGPoint(x: (back ? 215 : 71) + sign * x, y: y + 2)
        }
        var path = Path()
        func m(_ x: CGFloat, _ y: CGFloat) { path.move(to: point(x, y)) }
        func l(_ x: CGFloat, _ y: CGFloat) { path.addLine(to: point(x, y)) }
        func c(_ x: CGFloat, _ y: CGFloat, _ i: CGFloat, _ j: CGFloat, _ u: CGFloat, _ v: CGFloat) {
          path.addCurve(to: point(u, v), control1: point(x, y), control2: point(i, j))
        }
        func save(_ style: Style, _ muscle: String? = nil) {
          layers.append(Layer(shape: path, group: muscle, kind: style))
          path = Path()
        }
        // One continuous exterior line, including neck, forearm, hand, ankle and foot.
        m(0, 1)
        c(7, 1, 11, 5, 10.6, 15)
        c(14, 12, 12, 22, 10, 23)
        c(9, 26, 8.6, 31, 10, 34)
        c(16, 39, 23, 40, 30, 43)
        c(42, 44, 46, 53, 44, 66)
        c(48, 72, 48, 81, 49, 87)
        c(56, 96, 55, 106, 57, 118)
        l(59, 132)
        c(61, 138, 63, 142, 59, 150)
        c(57, 153, 55, 158, 52, 158)
        c(50, 157, 56, 148, 54, 144)
        c(53, 142, 51, 151, 49, 149)
        c(48, 146, 49, 140, 51, 136)
        c(53, 133, 47, 125, 43, 117)
        c(39, 109, 38, 105, 38, 101)
        c(32, 95, 30, 84, 28, 75)
        c(26, 85, 20, 92, 22, 102)
        c(22, 114, 30, 128, 32, 151)
        c(34, 166, 33, 181, 29, 196)
        c(28, 204, 32, 213, 33, 223)
        c(34, 238, 31, 245, 32, 260)
        c(32, 267, 35, 269, 34, 276)
        c(36, 282, 43, 284, 45, 288)
        c(46, 291, 42, 293, 39, 292)
        c(37, 295, 34, 293, 32, 294)
        c(30, 296, 27, 293, 25, 291)
        c(20, 292, 23, 287, 23, 282)
        c(25, 273, 21, 267, 22, 260)
        c(21, 252, 18, 245, 15, 236)
        c(12, 226, 17, 216, 13, 207)
        c(10, 200, 10, 194, 8, 188)
        c(5, 175, 3, 162, 0, 155)
        save(.body)
        // Joint landmarks and short contour strokes.
        m(0, back ? 24 : 34)
        if back { c(5, 22, 7, 25, 9, 26) } else { c(4, 34, 8, 30, 10, 23) }
        m(9, 34)
        c(6, 39, 7, 44, 4, 47)
        m(28, 75)
        c(29, 71, 29, 66, 30, 63)
        m(39, 102)
        c(40, 99, 41, 95, 43, 92)
        m(49, 89)
        c(47, 93, 47, 99, 47, 104)
        m(51, 136)
        c(53, 133, 57, 135, 59, 132)
        m(54, 155)
        c(56, 150, 58, 148, 57, 145)
        m(22, 260)
        c(24, 265, 24, 270, 24, 273)
        if !back {
          m(25, 291)
          c(25, 288, 27, 286, 29, 288)
          m(32, 294)
          l(32, 290)
          m(36, 293)
          l(36, 290)
          m(40, 292)
          l(39, 289)
          m(14, 195)
          c(18, 204, 24, 205, 26, 196)
          m(16, 209)
          c(21, 215, 20, 230, 22, 240)
          m(22, 198)
          c(23, 188, 30, 176, 30, 161)
          m(0, 49)
          c(5, 50, 13, 47, 22, 46)
        } else {
          m(0, 37)
          c(1, 52, 0, 97, 0, 122)
          m(11, 51)
          c(6, 54, 8, 66, 2, 74)
          m(12, 42)
          c(18, 47, 21, 50, 25, 58)
          m(8, 119)
          c(10, 104, 21, 102, 22, 92)
          m(12, 196)
          c(15, 200, 17, 208, 18, 213)
          m(29, 194)
          c(26, 201, 23, 205, 22, 213)
          m(26, 260)
          c(25, 265, 28, 274, 28, 277)
        }
        save(.detail)
        if back {
          m(33, 68)
          c(25, 74, 6, 80, 2, 92)
          c(1, 99, 6, 108, 10, 115)
          c(16, 103, 28, 92, 33, 68)
          save(.muscle, "Sırt")
          m(30, 68)
          c(36, 70, 40, 73, 45, 78)
          c(49, 83, 47, 96, 45, 102)
          c(43, 98, 42, 96, 39, 94)
          l(38, 100)
          c(33, 90, 30, 80, 30, 68)
          save(.muscle, "Triceps")
          m(2, 153)
          c(10, 158, 26, 155, 32, 153)
          c(34, 169, 32, 188, 29, 196)
          l(25, 191)
          c(21, 194, 18, 197, 15, 202)
          c(10, 194, 8, 173, 2, 153)
          save(.muscle, "Arka bacak")
          m(17, 212)
          c(19, 216, 20, 218, 22, 221)
          c(23, 217, 24, 212, 28, 209)
          c(36, 221, 32, 242, 31, 259)
          c(29, 248, 26, 244, 24, 241)
          c(18, 244, 18, 238, 16, 235)
          c(12, 226, 16, 216, 17, 212)
          save(.muscle, "Baldır")
        } else {
          m(2, 54)
          c(6, 50, 18, 50, 24, 51)
          c(28, 53, 31, 57, 32, 63)
          c(29, 76, 23, 80, 12, 79)
          c(6, 79, 2, 79, 1.5, 74)
          c(1, 68, 1, 59, 2, 54)
          save(.muscle, "Göğüs")
          m(42, 69)
          c(48, 75, 46, 89, 44, 94)
          c(42, 97, 39, 101, 37, 102)
          c(30, 94, 28, 85, 30, 78)
          c(32, 72, 39, 70, 42, 69)
          save(.muscle, "Biceps")
          m(1, 83)
          c(6, 83, 13, 86, 13, 91)
          c(12, 104, 10, 118, 2, 123)
          l(1, 83)
          save(.muscle, "Karın")
          m(12, 88)
          c(13, 91, 18, 83, 23, 78)
          m(1, 96)
          c(6, 96, 9, 98, 13, 96)
          m(1, 106)
          c(6, 106, 10, 108, 11, 106)
          m(1, 111)
          l(1, 119)
          m(21, 88)
          c(17, 91, 15, 98, 15, 103)
          m(22, 117)
          c(17, 119, 12, 122, 9, 127)
          save(.detail)
          m(2, 152)
          c(6, 157, 22, 156, 32, 153)
          c(34, 166, 32, 186, 28, 195)
          l(25, 190)
          c(21, 191, 19, 202, 14, 202)
          c(10, 200, 8, 192, 7, 185)
          c(4, 174, 3, 158, 2, 152)
          save(.muscle, "Ön bacak")
          m(12, 157)
          c(12, 174, 14, 186, 17, 191)
          m(25, 157)
          c(25, 173, 24, 178, 20, 187)
          save(.detail)
        }
        m(20, 44)
        c(37, 39, 47, 50, 44, 74)
        if back {
          c(39, 69, 29, 71, 26, 64)
          c(23, 58, 27, 53, 31, 51)
          c(28, 47, 24, 45, 20, 44)
        } else {
          c(40, 68, 34, 66, 29, 56)
          c(26, 51, 22, 51, 20, 44)
        }
        save(.muscle, "Omuz")
        m(0, 129)
        c(9, 129, 17, 127, 23, 124)
        c(28, 135, 32, 150, 32, 164)
        c(25, 167, 14, 169, 3, 168)
        l(0, 155)
        save(.shorts, back ? "Kalça" : nil)
        m(0, 125)
        c(10, 125, 16, 124, 23, 121)
        if back {
          m(0, 142)
          c(2, 150, 14, 159, 30, 153)
        }
        save(.detail)
      }
    }
    return layers
  }()
  static func transform(_ size: CGSize) -> CGAffineTransform {
    let s = min(size.width / 286, size.height / 300)
    return CGAffineTransform(
      translationX: (size.width - 286 * s) / 2, y: (size.height - 300 * s) / 2
    ).scaledBy(x: s, y: s)
  }
}

struct MuscleMap: View {
  let day: Day
  var selection: Binding<String?>? = nil
  var groups: [String] {
    day.lifts.filter { !$0.optional }.reduce(into: [String]()) {
      if !$0.contains($1.muscle) { $0.append($1.muscle) }
    }
  }
  var body: some View {
    let selected = selection?.wrappedValue
    let active = Set(groups)
    VStack(spacing: 10) {
      GeometryReader { proxy in
        Canvas { ctx, size in
          ctx.concatenate(Anatomy.transform(size))
          for layer in Anatomy.layers {
            let shape = layer.shape
            let colored = layer.group.map(active.contains) ?? false
            let highlighted = colored && layer.group == selected
            if colored {
              let colors: [Color] =
                highlighted
                ? [
                  Color(red: 1, green: 0.42, blue: 0.34), Color(red: 0.92, green: 0.16, blue: 0.09),
                ]
                : [Color(red: 1, green: 0.78, blue: 0.72), Color(red: 1, green: 0.60, blue: 0.51)]
              let b = shape.boundingRect
              ctx.fill(
                shape,
                with: .linearGradient(
                  Gradient(colors: colors), startPoint: CGPoint(x: b.midX, y: b.minY),
                  endPoint: CGPoint(x: b.midX, y: b.maxY)))
            } else if layer.kind == .shorts || layer.kind == .body {
              ctx.fill(shape, with: .color(Color(white: layer.kind == .shorts ? 0.92 : 0.982)))
            }
            let ink =
              colored
              ? Color(red: 0.79, green: 0.26, blue: 0.17)
              : Color(white: layer.kind == .detail || layer.kind == .muscle ? 0.66 : 0.31)
            ctx.stroke(
              shape, with: .color(ink),
              style: StrokeStyle(
                lineWidth: layer.kind == .body ? 1.05 : 0.7, lineCap: .round, lineJoin: .round))
          }
        }
        .overlay {
          if let selection {
            Color.clear.contentShape(Rectangle()).onTapGesture { pointInMap in
              let point = pointInMap.applying(Anatomy.transform(proxy.size).inverted())
              if let layer = Anatomy.layers.reversed().first(where: {
                $0.group.map(active.contains) == true && $0.shape.contains(point)
              }) {
                withAnimation(.snappy) { selection.wrappedValue = layer.group }
              }
            }
          }
        }
      }.frame(height: selection == nil ? 234 : 310)
      if selection == nil {
        let captions = groups.map { ["Biceps", "Triceps"].contains($0) ? "Kol" : $0 }
        Text(
          ["Göğüs", "Sırt", "Omuz", "Ön bacak", "Arka bacak", "Kalça", "Baldır", "Kol", "Karın"]
            .filter(captions.contains).joined(separator: "  ·  ")
        ).font(.subheadline).multilineTextAlignment(.center)
      }
    }.contentShape(Rectangle()).accessibilityLabel(
      "Kas haritası, " + groups.joined(separator: ", "))
  }
}
struct Distribution: View {
  let day: Day
  @State private var selected: String?
  @Environment(\.dismiss) var dismiss
  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 10) {
        HStack {
          Text("Kas haritası").font(.title2)
          Spacer()
          Button("Kapat", systemImage: "xmark.circle.fill") { dismiss() }.labelStyle(.iconOnly)
            .font(.title2).foregroundStyle(.secondary).frame(width: 44, height: 44)
        }
        Text("\(day.id)  ·  \(day.lifts.filter{!$0.optional}.count) hareket  ·  \(day.total) set")
          .foregroundStyle(.secondary)
        let map = MuscleMap(day: day, selection: $selected)
        map.padding(.vertical, 8)
        Text("Planlanan setler").font(.subheadline).foregroundStyle(.secondary)
        ForEach(map.groups, id: \.self) { group in
          let items = day.lifts.filter { !$0.optional && $0.muscle == group }
          Divider()
          DisclosureGroup(
            isExpanded: Binding(get: { selected == group }, set: { selected = $0 ? group : nil })
          ) {
            ForEach(items) { l in
              LabeledContent(l.id, value: l.target).font(.subheadline).padding(.vertical, 6)
            }
          } label: {
            HStack {
              Text(group).foregroundStyle(selected == group ? Color.red : .primary)
              Spacer()
              Text("\(items.reduce(0){$0+$1.count}) set")
            }.frame(minHeight: 36)
          }
        }
      }.padding(24)
    }.presentationDragIndicator(.visible)
  }
}
