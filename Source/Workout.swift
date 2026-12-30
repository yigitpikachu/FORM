import SwiftUI

struct Library: View {
  @Environment(\.dismiss) var dismiss
  let excluded: [String]
  var original: Lift? = nil
  let select: (Lift) -> Void
  @State private var query = ""
  var body: some View {
    NavigationStack {
      List(
        Day.library.filter { item in
          !excluded.contains(item.id) && (original == nil || original?.family == item.family)
            && (query.isEmpty
              || (item.id + " " + item.muscle + (item.id == "Pec Deck Fly" ? " kelebek" : ""))
                .localizedCaseInsensitiveContains(query))
        }
      ) { item in
        Button {
          select(item)
          dismiss()
        } label: {
          VStack(alignment: .leading) {
            Text(item.id).foregroundStyle(.primary)
            Text(item.muscle).foregroundStyle(.secondary).font(.caption)
          }
        }
      }.searchable(text: $query, prompt: "Hareket veya kas grubu")
        .navigationTitle(original == nil ? "Hareket ekle" : "Alternatif bul")
        .toolbar { Button("Kapat") { dismiss() } }
    }
  }
}
struct Editor: View {
  @Binding var day: Day
  @State private var adding = false
  var body: some View {
    List {
      Section("Kalıcı program · \(day.total) ana set") {
        ForEach($day.lifts) { $lift in
          DisclosureGroup {
            Stepper("\(lift.count) set", value: $lift.count, in: 1...15)
            Stepper("Alt sınır · \(lift.low)", value: $lift.low, in: 1...lift.high)
            Stepper("Üst sınır · \(lift.high)", value: $lift.high, in: lift.low...100)
            Picker(
              "Artış adımı",
              selection: Binding(get: { lift.weightStep }, set: { lift.increment = $0 })
            ) {
              ForEach([0.5, 1, 1.25, 2, 2.5, 5, 10], id: \.self) { step in
                Text(step.formatted(.number.locale(Locale(identifier: "tr_TR"))) + " kg").tag(step)
              }
            }
            Picker("Dinlenme", selection: $lift.restSeconds) {
              Text("Varsayılan").tag(nil as Int?)
              Text("Kapalı").tag(Optional(0))
              ForEach(Array(stride(from: 15, through: 600, by: 15)), id: \.self) { seconds in
                Text("\(seconds) sn").tag(Optional(seconds))
              }
            }
            Toggle("Opsiyonel", isOn: $lift.optional)
          } label: {
            VStack(alignment: .leading) {
              Text(lift.id)
              Text(lift.target + (lift.optional ? " · Opsiyonel" : "")).font(.caption)
                .foregroundStyle(.secondary)
            }
          }
        }.onMove { day.lifts.move(fromOffsets: $0, toOffset: $1) }.onDelete {
          day.lifts.remove(atOffsets: $0)
        }
      }
      Button("+ Hareket ekle") { adding = true }
    }.navigationTitle(day.id)
      .toolbar {
        #if os(iOS)
          EditButton()
        #endif
      }.sheet(isPresented: $adding) {
        Library(excluded: day.lifts.map(\.id)) { day.lifts.append($0) }
      }
  }
}
struct Workout: View {
  @Environment(Store.self) var store
  let dismiss: () -> Void
  @Binding var session: Session
  @State private var adding = false
  @State private var finish = false
  @State private var focus: String?
  @State private var map = false
  @State private var cancel = false
  @State private var reorder = false
  @State private var apply = false
  @AppStorage("listMode") private var listMode = false
  private var current: Int {
    session.blocks.firstIndex { $0.id == focus } ?? session.blocks.firstIndex {
      $0.logged.count < $0.sets.count
    } ?? 0
  }
  private var header: some View {
    VStack(spacing: 10) {
      HStack(spacing: 10) {
        Button("Küçült", systemImage: "chevron.down") { dismiss() }.labelStyle(.iconOnly).frame(
          width: 36, height: 44)
        Text(session.day)
        Spacer()
        Text(session.start, style: .timer).monospacedDigit().fixedSize()
        if reorder {
          Button("Bitti") { reorder = false }
        } else {
          Button(listMode ? "Odak" : "Liste", systemImage: listMode ? "viewfinder" : "list.bullet")
          { listMode.toggle() }.labelStyle(.iconOnly).frame(width: 40, height: 44)
          Menu("Oturum", systemImage: "ellipsis.circle") {
            Button("Hareket ekle") { adding = true }
            Button("Sırala") {
              listMode = true
              reorder = true
            }
            Button("Kas haritası") { map = true }
            Button("Antrenmanı bitir") { finish = true }.disabled(session.completed == 0)
            Button("Kaydı sil", role: .destructive) { cancel = true }
          }.labelStyle(.iconOnly).frame(width: 34, height: 44)
        }
      }.font(.title3).foregroundStyle(.primary)
      if listMode { total.frame(maxWidth: .infinity, alignment: .leading) }
      ProgressView(value: Double(session.completed), total: Double(max(1, session.planned)))
    }.padding(.horizontal, 20).padding(.bottom, 8)
  }
  var total: some View {
    Text("\(session.completed) / \(session.planned) set").font(.subheadline).foregroundStyle(
      .secondary)
  }
  @ViewBuilder private var focused: some View {
    if session.blocks.indices.contains(current) {
      let index = current
      let block = session.blocks[index]
      ScrollView {
        VStack(alignment: .leading, spacing: 14) {
          HStack {
            Text(String(format: "%02d / %02d", index + 1, session.blocks.count)).foregroundStyle(
              .red)
            Spacer()
            total
          }.font(.subheadline)
          HStack(alignment: .bottom) {
            Text(block.id).font(.largeTitle.weight(.light)).fixedSize(
              horizontal: false, vertical: true)
            Spacer(minLength: 4)
            NavigationLink {
              LiftDetail(lift: block.lift)
            } label: {
              Image(systemName: "info.circle").font(.title3).frame(width: 44, height: 44)
            }.foregroundStyle(.primary).accessibilityLabel("Hareket detayı")
          }
          LiftPanel(block: $session.blocks[index], session: $session)
        }.padding(.horizontal, 24).padding(.vertical, 26)
      }.id(block.id)
      restTimer
      Group {
        if let i = block.sets.firstIndex(where: { !$0.done }) {
          Button {
            session.mark(block.id, i, rest: store.data.rest)
          } label: {
            Text("Seti tamamla").actionPill()
          }.accessibilityIdentifier("confirm-next")
        } else if let other = session.blocks.first(where: { $0.logged.count < $0.sets.count }) {
          Button {
            focus = other.id
          } label: {
            Text("Sıradaki · " + other.id).actionPill()
          }
        } else {
          Button {
            finish = true
          } label: {
            Text("Antrenmanı bitir").actionPill()
          }
        }
      }.padding(.horizontal, 24)
    }
  }
  var body: some View {
    NavigationStack {
      VStack(spacing: 0) {
        header
        if listMode {
          movementList
          restTimer
        } else {
          focused
        }
      }.padding(.bottom, 12)
        .toolbar(.hidden, for: .navigationBar)
        .sensoryFeedback(.success, trigger: session.completed)
        .confirmationDialog(
          "\(session.completed) set kaydedilecek", isPresented: $finish, titleVisibility: .visible
        ) {
          Button("Bitir ve kaydet") {
            dismiss()
            store.data.finish()
            store.finished = store.data.history.last
          }
        } message: {
          if session.planned > session.completed {
            Text(
              "\(session.planned - session.completed) set işaretlenmedi. Bunları geçmişten onaylayabilirsin."
            )
          }
        }
        .confirmationDialog(
          "Devam eden kayıt silinsin mi?", isPresented: $cancel, titleVisibility: .visible
        ) {
          Button("Oturumu sil", role: .destructive) {
            dismiss()
            store.data.active = nil
          }
        }
        .sheet(isPresented: $map) { NavigationStack { Distribution(day: session.plan) } }
        .sheet(isPresented: $adding) { Library(excluded: session.blocks.map(\.id)) { add($0) } }
        .onAppear {
          if focus == nil {
            focus = session.blocks.first(where: { $0.logged.count < $0.sets.count })?.id
          }
        }
    }
  }
  private var movementList: some View {
    List {
      ForEach($session.blocks) { $block in
        DisclosureGroup(
          isExpanded: Binding(
            get: { focus == block.id && !reorder }, set: { focus = $0 ? block.id : nil })
        ) {
          LiftPanel(block: $block, session: $session, compact: true).buttonStyle(.borderless)
        } label: {
          HStack {
            Image(
              systemName: block.logged.count == block.sets.count
                ? "checkmark.circle.fill" : (focus == block.id ? "circle.fill" : "circle")
            ).font(.subheadline).foregroundStyle(focus == block.id ? Color.red : .secondary)
            Text(block.id).font(.body)
            Spacer()
            Text("\(block.logged.count)/\(block.sets.count)").font(.caption).foregroundStyle(
              .secondary)
          }
        }
      }.onMove { session.blocks.move(fromOffsets: $0, toOffset: $1) }
      if !reorder {
        if let plan = store.data.days.first(where: { $0.id == session.day }) {
          ForEach(
            plan.lifts.filter { lift in
              lift.optional && !session.blocks.contains { $0.id == lift.id }
            }
          ) { l in
            Button("+ " + l.id + " · Opsiyonel") { add(l) }
          }
        }
        Button("+ Hareket ekle") { adding = true }
        Button("Kas haritası") { map = true }
        let arms = Day.library.filter { lift in
          ["Cable Biceps Curl", "Rope Pushdown"].contains(lift.id)
            && !session.blocks.contains { $0.id == lift.id }
        }
        if !arms.isEmpty {
          Button("+ Kol · \(arms.count * 3) set") { for lift in arms { add(lift) } }
        }
        Button("Programı güncelle") { apply = true }
          .confirmationDialog(
            "Bugünkü hareketler, set sayıları ve sıralama \(session.day) programına kalıcı olarak uygulansın mı?",
            isPresented: $apply, titleVisibility: .visible
          ) {
            Button("Programa uygula") { store.data.applyPlan() }
          }
      }
    }
    .listStyle(.plain)
    #if os(iOS)
      .environment(\.editMode, .constant(reorder ? .active : .inactive))
    #endif
  }
  @ViewBuilder private var restTimer: some View {
    if let end = session.until {
      if let next = session.upcoming {
        Text("Sırada · " + next).font(.caption).foregroundStyle(.secondary)
          .lineLimit(1).minimumScaleFactor(0.8).padding(.horizontal, 18).padding(.vertical, 5)
      }
      TimelineView(.periodic(from: .now, by: 1)) { time in
        let left = max(0, Int(ceil(end.timeIntervalSince(time.date))))
        HStack {
          Button("−15") { session.until = end.addingTimeInterval(-15) }.frame(
            minWidth: 44, minHeight: 44)
          Spacer()
          Image(systemName: "stopwatch").foregroundStyle(.red).font(.title2)
          Text(left == 0 ? "Süre doldu" : String(format: "%02d:%02d", left / 60, left % 60))
            .font(.title.weight(.regular)).minimumScaleFactor(0.65).lineLimit(1).monospacedDigit()
          Spacer()
          Button("+15") { session.until = max(end, Date()).addingTimeInterval(15) }.frame(
            minWidth: 44, minHeight: 44)
          Button("Kapat", systemImage: "xmark.circle.fill") { session.until = nil }.labelStyle(
            .iconOnly
          ).foregroundStyle(.secondary).frame(minWidth: 44, minHeight: 44)
        }.sensoryFeedback(.impact(weight: .light), trigger: left) { before, after in
          before > 0 && after == 0
        }
        .padding(.horizontal, 14).frame(minHeight: 66).glassEffect(.regular, in: Capsule())
        .foregroundStyle(.primary)
        .padding(.horizontal, 24).padding(.bottom, 12)
      }
    }
  }
  func add(_ l: Lift) {
    session.blocks.append(store.data.fresh(l))
    focus = l.id
  }
}
struct LiftPanel: View {
  @Environment(Store.self) var store
  @Binding var block: Block
  @Binding var session: Session
  var compact = false
  @State private var changing = false
  @State private var bulk = false
  @ViewBuilder private func suggestion(_ weight: Double?) -> some View {
    if let weight, block.sets.contains(where: { !$0.done }) {
      let label = weight.formatted(.number.locale(Locale(identifier: "tr_TR"))) + " kg"
      let undo = block.canUndoSuggestion
      let enabled = undo || block.sets.contains { !$0.done && $0.kg != weight }
      Button {
        if undo { block.undoSuggestion() } else { block.applySuggestion(weight) }
      } label: {
        Text(undo ? "↶ Geri al" : "↑ " + label)
          .font(.caption.weight(.semibold)).foregroundStyle(.red).fixedSize()
          .frame(minWidth: 60, minHeight: 44).contentShape(Rectangle())
      }
      .buttonStyle(.plain).disabled(!enabled)
      .padding(.vertical, -12)
      .accessibilityLabel(undo ? "Ağırlık önerisini geri al" : "Önerilen ağırlık " + label)
      .accessibilityHint(
        undo ? "Kalan setlerin önceki ağırlıklarını geri getirir" : "Kalan setlere uygular"
      )
      .accessibilityIdentifier("suggestion")
      .sensoryFeedback(.selection, trigger: undo)
    }
  }
  var body: some View {
    let record = store.data.previous(block.id)
    let old = record?.block
    let nextWeight = old.flatMap { block.lift.suggestedWeight(after: $0) }
    let date = record?.date.formatted(
      .dateTime.locale(Locale(identifier: "tr_TR")).day().month(.abbreviated))
    let seconds = block.lift.restSeconds ?? store.data.rest
    let recordSet = block.record(in: store.data.history)
    let target = old.flatMap { block.repTarget(after: $0) }
    VStack(alignment: .leading, spacing: 0) {
      if compact, let date, let old {
        HStack(spacing: 6) {
          Text(date + " · " + old.summary.replacingOccurrences(of: " / ", with: "/"))
            .font(.caption).foregroundStyle(.secondary).lineLimit(1).minimumScaleFactor(0.85)
            .accessibilityIdentifier("last-performance")
          if recordSet != nil {
            Image(systemName: "trophy.fill").foregroundStyle(.orange).font(.caption)
              .accessibilityLabel("Kişisel rekor")
          }
          if let target {
            Text(target).font(.caption.weight(.medium)).foregroundStyle(.red).fixedSize()
          }
          suggestion(nextWeight)
        }.padding(.bottom, 6)
      }
      if !compact {
        HStack {
          Text(
            block.lift.target + "    ·    "
              + (seconds % 60 == 0 ? "\(seconds/60) dk" : "\(seconds) sn")
          )
          Spacer()
          if let date { Text(date).font(.caption) }
          if recordSet != nil {
            Image(systemName: "trophy.fill").foregroundStyle(.orange).font(.caption)
              .accessibilityLabel("Kişisel rekor")
          }
          if let target {
            Text(target).font(.caption.weight(.medium)).foregroundStyle(.red).fixedSize()
          }
          suggestion(nextWeight)
        }.foregroundStyle(.secondary).padding(.bottom, 20)
        HStack(spacing: 0) {
          Text("Set").frame(width: 32)
          Text("Önceki").frame(maxWidth: .infinity)
          Text("kg").frame(maxWidth: .infinity)
          Text("Tekrar").frame(maxWidth: .infinity)
          Spacer().frame(width: 44)
        }.font(.subheadline).foregroundStyle(.secondary).padding(.bottom, 12)
      }
      ForEach(block.sets.indices, id: \.self) { i in
        let before = old.flatMap {
          $0.sets.indices.contains(i) && $0.sets[i].done ? $0.sets[i] : nil
        }
        Divider().opacity(0.45)
        RowInput(
          number: i + 1, entry: block.sets[i],
          kg: Binding(get: { block.sets[i].kg }, set: { block.edit(\.kg, at: i, to: $0) }),
          repetitions: Binding(
            get: { block.sets[i].reps }, set: { block.edit(\.reps, at: i, to: $0) }),
          previous: before,
          dumbbell: block.id.contains("Dumbbell"), compact: compact
        ) {
          session.mark(block.id, i, rest: seconds)
        }.background(
          block.sets.firstIndex(where: { !$0.done }) == i && !compact
            ? Color.gray.opacity(0.09) : .clear, in: RoundedRectangle(cornerRadius: 12))
      }
      HStack {
        Button("+  Set ekle") {
          var entry = block.sets.last ?? Entry(kg: 0, reps: 8)
          entry.done = false
          block.sets.append(entry)
          block.lift.count = block.sets.count
        }.disabled(block.sets.count >= 15)
        Spacer()
        Menu("Hareket seçenekleri", systemImage: "ellipsis") {
          if block.logged.isEmpty { Button("Toplu giriş") { bulk = true } }
          if block.logged.count < block.sets.count { Button("Alternatif bul") { changing = true } }
        }.labelStyle(.iconOnly).frame(width: 44, height: 44)
      }.font(.subheadline).foregroundStyle(.secondary).padding(.top, 6)
    }.sensoryFeedback(.impact(weight: .light), trigger: recordSet) { _, new in new != nil }
      .sheet(isPresented: $bulk) { BulkEntry(block: $block) }
      .sheet(isPresented: $changing) {
        Library(excluded: session.blocks.map(\.id), original: block.lift) { replacement in
          var l = replacement
          l.count = block.sets.count - block.logged.count
          let new = store.data.fresh(l)
          if block.logged.isEmpty {
            block = new
          } else {
            block.sets = block.logged
            block.lift.count = block.sets.count
            session.blocks.append(new)
          }
        }
      }
  }
}
struct RowInput: View {
  let number: Int
  let entry: Entry
  @Binding var kg: Double
  @Binding var repetitions: Int
  let previous: Entry?
  let dumbbell: Bool
  let compact: Bool
  let confirm: () -> Void
  @State private var edit = false
  @State private var reps = false
  var body: some View {
    HStack(spacing: 0) {
      Text("\(number)").frame(width: 32)
      if !compact {
        Text(previous?.label ?? "—").font(.subheadline).foregroundStyle(.secondary).frame(
          maxWidth: .infinity)
      }
      Button {
        edit = true
      } label: {
        Text(
          entry.kg.formatted(.number.locale(Locale(identifier: "tr_TR"))) + (compact ? " kg" : "")
        ).frame(maxWidth: .infinity, minHeight: 44)
      }.accessibilityLabel("Ağırlık, set \(number)").accessibilityValue(
        entry.kg.formatted(.number.locale(Locale(identifier: "tr_TR"))) + " kg"
      ).disabled(entry.done)
      Button {
        reps = true
      } label: {
        Text("\(entry.reps)").frame(maxWidth: .infinity, minHeight: 44)
      }.accessibilityLabel("Tekrar, set \(number)").disabled(entry.done)
      Button(action: confirm) {
        Image(systemName: entry.done ? "checkmark.circle.fill" : "circle").foregroundStyle(
          entry.done ? Color.red : .secondary
        ).font(.title3).frame(width: 44, height: 44)
      }.accessibilityLabel(entry.done ? "Geri al" : "Seti tamamla")
    }.frame(minHeight: compact ? 44 : 52).monospacedDigit().buttonStyle(.plain)
      .sheet(isPresented: $edit) {
        SetPicker(
          kind: .weight, title: "\(number). set · " + (dumbbell ? "Tek dambıl" : "Ağırlık"),
          initial: kg, previous: previous?.kg
        ) { kg = $0 }
      }
      .sheet(isPresented: $reps) {
        SetPicker(
          kind: .reps, title: "\(number). set · Tekrar", initial: Double(repetitions),
          previous: previous.map { Double($0.reps) }
        ) { repetitions = Int($0) }
      }
  }
}
struct SetPicker: View {
  enum Kind {
    case weight, reps, count
    var limits: ClosedRange<Double> {
      switch self {
      case .weight: 0...2000
      case .reps: 1...999
      case .count: 1...15
      }
    }
    var unit: String {
      switch self {
      case .weight: " kg"
      case .reps: " tekrar"
      case .count: " set"
      }
    }
  }
  @Environment(\.dismiss) var dismiss
  let kind: Kind
  let title: String
  let initial: Double
  var previous: Double? = nil
  let apply: (Double) -> Void
  @State private var input = ""

  @State private var manual = false
  @FocusState private var editing: Bool
  var value: Double? { Double(input.replacingOccurrences(of: ",", with: ".")) }
  var step: Double { kind == .weight ? 2.5 : 1 }
  func label(_ kg: Double) -> String {
    kg.formatted(.number.locale(Locale(identifier: "tr_TR")).grouping(.never))
  }
  func adjust(_ offset: Double) {
    input = label(min(kind.limits.upperBound, max(kind.limits.lowerBound, (value ?? 0) + offset)))
  }
  var body: some View {
    VStack(spacing: 20) {
      Text(title).foregroundStyle(
        .secondary)
      HStack {
        Button("Azalt", systemImage: "minus") { adjust(-step) }.accessibilityIdentifier("kg-minus")
        Spacer()
        if manual {
          TextField(kind.unit, text: $input).keyboardType(
            kind == .weight ? .decimalPad : .numberPad
          ).focused($editing).onAppear {
            editing = true
          }
          .multilineTextAlignment(.center).font(.largeTitle)
        } else {
          Button(input + kind.unit) { manual = true }.font(.largeTitle.weight(.light))
            .monospacedDigit().accessibilityIdentifier("weight-value").accessibilityHint(
              "Sayı girmen için klavyeyi açar")
        }
        Spacer()
        Button("Artır", systemImage: "plus") { adjust(step) }.accessibilityIdentifier("kg-plus")
      }.labelStyle(.iconOnly).buttonStyle(.plain).font(.title2)
        .padding(.horizontal, 16)
      if !manual {
        SetScale(input: $input, label: label, step: step, limits: kind.limits).frame(height: 64)
        if let previous {
          Text("Önceki: " + label(previous) + kind.unit).font(.subheadline).foregroundStyle(
            .secondary)
        }
      }
      HStack {
        if manual {
          Button("Cetvel", systemImage: "ruler") { manual = false }
            .frame(maxWidth: .infinity, minHeight: 46).background(.thinMaterial, in: Capsule())
        }
        Button {
          if let value {
            apply(value)
            dismiss()
          }
        } label: {
          Text("Uygula").actionPill()
        }
        .disabled(
          !kind.limits.contains(value ?? -1) || (kind != .weight && value?.rounded() != value))
      }
    }.foregroundStyle(.primary).padding(22).presentationDragIndicator(.visible).presentationDetents(
      [.height(340)]).presentationBackground(Color(uiColor: .systemBackground))
      .onAppear { input = label(initial) }
  }
}
private struct SetScale: View {
  @Binding var input: String
  let label: (Double) -> String
  let step: Double
  let limits: ClosedRange<Double>
  @State private var position: Int?
  @State private var origin = 0.0
  @State private var scrolling = false
  private func align() {
    let value = min(
      limits.upperBound,
      max(limits.lowerBound, Double(input.replacingOccurrences(of: ",", with: ".")) ?? 0))
    origin = value.truncatingRemainder(dividingBy: step)
    position = Int(value / step)
  }
  var body: some View {
    GeometryReader { proxy in
      let width = proxy.size.width / 5
      ScrollView(.horizontal) {
        LazyHStack(spacing: 0) {
          ForEach(Int(limits.lowerBound)...Int((limits.upperBound - origin) / step), id: \.self) {
            index in
            VStack(spacing: 10) {
              HStack(spacing: 0) {
                ForEach(-2...2, id: \.self) { tick in
                  Rectangle().fill(Color.secondary.opacity(0.45))
                    .frame(width: tick == 0 ? 1.6 : 0.7, height: tick == 0 ? 28 : 13)
                    .frame(maxWidth: .infinity)
                }
              }
              Text(label(origin + Double(index) * step)).font(.footnote).monospacedDigit()
                .lineLimit(1).minimumScaleFactor(0.65)
            }.frame(width: width).id(index)
          }
        }.scrollTargetLayout()
      }.contentMargins(.horizontal, width * 2, for: .scrollContent)
        .scrollIndicators(.hidden)
        .scrollTargetBehavior(.viewAligned(limitBehavior: .never, anchor: .center))
        .scrollPosition(id: $position, anchor: .center)
        .overlay(alignment: .top) {
          Rectangle().fill(.red).frame(width: 2, height: 31).allowsHitTesting(false)
        }
        .onAppear { align() }
        .onChange(of: input) { if !scrolling { align() } }
        .onScrollPhaseChange { _, phase in scrolling = phase != .idle }
        .onChange(of: position) { _, index in
          if scrolling, let index { input = label(origin + Double(index) * step) }
        }
        .accessibilityIdentifier("weight-scale")
    }
  }
}
struct BulkEntry: View {
  @Environment(\.dismiss) var dismiss
  @Binding var block: Block
  @State private var kg = ""
  @State private var reps = ""
  var body: some View {
    let entries = block.bulk(reps, kg: Double(kg.replacingOccurrences(of: ",", with: ".")) ?? -1)
    NavigationStack {
      Form {
        Text(block.id)
        TextField("Ortak ağırlık (kg)", text: $kg)
        TextField("Tekrarlar · 7/7/7", text: $reps)
        Button("\(block.sets.count) seti kaydet") {
          if let entries {
            block.sets = entries
            dismiss()
          }
        }.disabled(entries == nil)
      }.navigationTitle("Toplu giriş").toolbar { Button("Vazgeç") { dismiss() } }
    }.onAppear { kg = String(block.sets[0].kg).replacingOccurrences(of: ".", with: ",") }
  }
}
