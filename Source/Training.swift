import Foundation

struct Lift: Codable, Identifiable, Equatable {
  let id: String
  let muscle: String
  let family: String
  var count: Int
  var low: Int
  var high: Int
  var optional: Bool
  var restSeconds: Int?
  var increment: Double?
  var weightStep: Double { increment ?? 2.5 }

  func suggestedWeight(after previous: Block) -> Double? {
    guard previous.id == id, previous.lift.count == count, previous.sets.count == count,
      let weight = previous.sets.first?.kg, weight > 0, weightStep > 0,
      weight + weightStep <= 2000,
      previous.sets.allSatisfy({ $0.done && $0.valid && $0.kg == weight && $0.reps >= high })
    else { return nil }
    return weight + weightStep
  }
  init(
    _ name: String, _ muscle: String, _ family: String, _ low: Int = 8, _ high: Int = 12,
    _ count: Int = 3, _ optional: Bool = false
  ) {
    id = name
    self.muscle = muscle
    self.family = family
    self.low = low
    self.high = high
    self.count = count
    self.optional = optional
  }
  var target: String { "\(count) × \(low)–\(high)" }
}
struct Day: Codable, Identifiable {
  let id: String
  var lifts: [Lift]
  var total: Int { lifts.filter { !$0.optional }.reduce(0) { $0 + $1.count } }
  static let cycle = [
    Day(
      id: "Upper A",
      lifts: [
        Lift("Incline Dumbbell Press", "Göğüs", "incline", 6, 10),
        Lift("Pec Deck Fly", "Göğüs", "fly", 10, 12),
        Lift("Chest Supported Row", "Sırt", "row"),
        Lift("Lat Pulldown", "Sırt", "pull"),
        Lift("Smith Shoulder Press", "Omuz", "press", 8, 12, 2),
        Lift("Cable Lateral Raise", "Omuz", "lateral", 10, 15),
        Lift("Reverse Pec Deck", "Omuz", "rear", 12, 15, 2, true),
      ]),
    Day(
      id: "Lower A",
      lifts: [
        Lift("Hack Squat", "Ön bacak", "squat"),
        Lift("Lying Leg Curl", "Arka bacak", "curl", 10, 12),
        Lift("Leg Extension", "Ön bacak", "extension", 10, 12),
        Lift("Standing Calf Raise", "Baldır", "calf", 10, 15),
        Lift("Cable Biceps Curl", "Biceps", "biceps"),
        Lift("Rope Pushdown", "Triceps", "triceps"),
        Lift("Glute Bridge Machine", "Kalça", "bridge", 8, 12, 3, true),
        Lift("Cable Crunch", "Karın", "abs", 10, 15, 3, true),
      ]),
    Day(
      id: "Upper B",
      lifts: [
        Lift("Flat Bench Machine", "Göğüs", "flat", 6, 10),
        Lift("Pec Deck Fly", "Göğüs", "fly", 10, 12),
        Lift("Seated Cable Row", "Sırt", "row"),
        Lift("Close Grip Lat Pulldown", "Sırt", "pull"),
        Lift("Cable Lateral Raise", "Omuz", "lateral", 10, 15),
        Lift("Reverse Pec Deck", "Omuz", "rear", 10, 15),
      ]),
    Day(
      id: "Lower B",
      lifts: [
        Lift("Leg Press", "Ön bacak", "squat"),
        Lift("Romanian Deadlift", "Arka bacak", "hinge"),
        Lift("Lying Leg Curl", "Arka bacak", "curl"),
        Lift("Standing Calf Raise", "Baldır", "calf", 10, 15),
        Lift("Cable Hammer Curl", "Biceps", "biceps"),
        Lift("Overhead Cable Triceps Extension", "Triceps", "triceps"),
        Lift("Bulgarian Split Squat", "Ön bacak", "squat", 8, 12, 3, true),
        Lift("Cable Crunch", "Karın", "abs", 10, 15, 3, true),
      ]),
  ]
  static let library: [Lift] = {
    var seen = Set<String>()
    let extra = [
      Lift("Incline Chest Press", "Göğüs", "incline"),
      Lift("Smith Incline Press", "Göğüs", "incline"),
      Lift("Incline Barbell Press", "Göğüs", "incline"),
      Lift("Machine Row", "Sırt", "row"), Lift("T-Bar Row", "Sırt", "row"),
      Lift("Incline Dumbbell Row", "Sırt", "row"),
      Lift("Incline Dumbbell Curl", "Biceps", "biceps"), Lift("Preacher Curl", "Biceps", "biceps"),
      Lift("Cable Fly", "Göğüs", "fly"), Lift("Flat Bench Press", "Göğüs", "flat"),
      Lift("Seated Leg Curl", "Arka bacak", "curl"), Lift("Seated Calf Raise", "Baldır", "calf"),
      Lift("Dumbbell Lateral Raise", "Omuz", "lateral"),
      Lift("Dumbbell Shoulder Press", "Omuz", "press"),
      Lift("Cable Reverse Fly", "Omuz", "rear"), Lift("Hip Thrust", "Kalça", "bridge"),
    ]
    return (cycle.flatMap(\.lifts) + extra).filter { seen.insert($0.id).inserted }.map {
      var l = $0
      l.optional = false
      return l
    }
  }()
}
struct Entry: Codable, Equatable {
  var kg: Double
  var reps: Int
  var done = false
  var valid: Bool { kg.isFinite && kg >= 0 && kg <= 2000 && (1...999).contains(reps) }
  var label: String { "\(kg.formatted(.number.locale(Locale(identifier:"tr_TR")))) × \(reps)" }
}
struct Block: Codable, Identifiable {
  var lift: Lift
  var sets: [Entry]
  // Keep undo local to the current workout, out of saved history.
  private enum CodingKeys: CodingKey { case lift, sets }
  private(set) var priorWeights: [Int: Double] = [:]
  var id: String { lift.id }
  var logged: [Entry] { sets.filter(\.done) }
  var summary: String { Self.describe(logged) }
  static func describe(_ logged: [Entry]) -> String {
    guard let first = logged.first else { return "Kayıt yok" }
    if logged.allSatisfy({ $0.kg == first.kg }) {
      return first.kg.formatted(.number.locale(Locale(identifier: "tr_TR"))) + " kg  ·  "
        + logged.map { String($0.reps) }.joined(separator: " / ")
    }
    return logged.map(\.label).joined(separator: "  ·  ")
  }
  func comparable(to other: Block) -> Bool {
    guard id == other.id, let load = other.logged.first?.kg, logged.count == other.logged.count,
      logged.count == lift.count, other.logged.count == other.lift.count
    else { return false }
    return (logged + other.logged).allSatisfy { $0.kg == load }
  }
}
struct Session: Codable, Identifiable {
  var id = UUID()
  let day: String
  var start = Date()
  var end: Date?
  var blocks: [Block]
  var until: Date?
  var restingLift: String?
  var completed: Int { blocks.reduce(0) { $0 + $1.logged.count } }
  var planned: Int { blocks.reduce(0) { $0 + $1.sets.count } }
  var plan: Day { Day(id: day, lifts: blocks.map(\.lift)) }

}
struct Journal: Codable {
  var version = 1
  var days = Day.cycle
  var next: Int {
    guard let last = history.last(where: { $0.completed > 0 }),
      let index = days.firstIndex(where: { $0.id == last.day })
    else { return 0 }
    return (index + 1) % days.count
  }
  var active: Session?
  var rest = 120
  var notes = [String: String]()
  var history: [Session] = []
  var measures = [Measure]()
  mutating func correct(session id: UUID, lift: String, sets: [Entry]) -> Bool {
    guard let i = history.firstIndex(where: { $0.id == id }),
      let j = history[i].blocks.firstIndex(where: { $0.id == lift }),
      (1...15).contains(sets.count), sets.allSatisfy({ $0.valid }),
      history[i].completed > history[i].blocks[j].logged.count || sets.contains(where: { $0.done })
    else { return false }
    history[i].blocks[j].sets = sets
    return true
  }
  func previous(_ name: String) -> (date: Date, block: Block)? {
    for session in history.reversed() {
      if let block = session.blocks.first(where: { $0.id == name && !$0.logged.isEmpty }) {
        return (session.start, block)
      }
    }
    return nil
  }
  func fresh(_ lift: Lift) -> Block {
    let old = previous(lift.id)?.block.sets ?? []
    var selected = lift
    selected.optional = false
    return Block(
      lift: selected,
      sets: (0..<lift.count).map { i in
        if old.indices.contains(i), old[i].done { return Entry(kg: old[i].kg, reps: old[i].reps) }
        return Entry(kg: 0, reps: lift.low)
      })
  }
  mutating func begin(_ day: Day) {
    guard active == nil else { return }
    active = Session(
      day: day.id, blocks: day.lifts.filter { !$0.optional }.map { fresh($0) })
  }
  mutating func finish() {
    guard var s = active, s.completed > 0, days.contains(where: { $0.id == s.day })
    else { return }
    s.until = nil
    s.restingLift = nil
    s.end = Date()
    history.append(s)
    active = nil

  }
}
struct Measure: Codable, Identifiable {
  var id = UUID()
  var date = Date()
  let name: String
  let value: Double
}
struct Archive {
  let url: URL
  func read() throws -> Journal {
    guard FileManager.default.fileExists(atPath: url.path) else { return Journal() }
    let model = try JSONDecoder().decode(Journal.self, from: Data(contentsOf: url))
    guard model.version == 1, model.days.indices.contains(model.next) else {
      throw CocoaError(.fileReadCorruptFile)
    }
    return model
  }
  func write(_ data: Journal) throws {
    try FileManager.default.createDirectory(
      at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
    try JSONEncoder().encode(data).write(to: url, options: .atomic)
  }
}

extension Block {
  mutating func applySuggestion(_ weight: Double) {
    guard weight > 0, weight <= 2000 else { return }
    for i in sets.indices where !sets[i].done && sets[i].kg != weight {
      priorWeights[i] = sets[i].kg
      sets[i].kg = weight
    }
  }

  var canUndoSuggestion: Bool {
    sets.indices.contains { !sets[$0].done && priorWeights[$0] != nil }
  }

  mutating func undoSuggestion() {
    for (i, weight) in priorWeights where sets.indices.contains(i) && !sets[i].done {
      sets[i].kg = weight
    }
    priorWeights.removeAll()
  }

  mutating func edit<T>(_ field: WritableKeyPath<Entry, T>, at row: Int, to value: T) {
    guard sets.indices.contains(row), !sets[row].done else { return }
    for i in row..<sets.count where !sets[i].done {
      if field == \Entry.kg { priorWeights[i] = nil }
      sets[i][keyPath: field] = value
    }
  }
  func bulk(_ input: String, kg: Double) -> [Entry]? {
    let tokens = input.split(separator: "/", omittingEmptySubsequences: false)
    guard tokens.count == sets.count else { return nil }
    let result = tokens.map {
      Entry(kg: kg, reps: Int($0.trimmingCharacters(in: .whitespaces)) ?? 0, done: true)
    }
    return result.allSatisfy(\.valid) ? result : nil
  }
}
extension Journal {
  mutating func applyPlan() {
    guard let active, let i = days.firstIndex(where: { $0.id == active.day }) else { return }
    let extras = days[i].lifts.filter { lift in
      lift.optional && !active.blocks.contains { $0.id == lift.id }
    }
    days[i].lifts = active.plan.lifts + extras
  }
}

extension Journal {
  // Count local calendar days, not sessions. An optional date keeps week boundaries testable.
  func weeklySummary(at now: Date = Date(), calendar: Calendar = .current) -> String {
    var week = calendar
    week.firstWeekday = 2
    guard let monday = week.dateInterval(of: .weekOfYear, for: now)?.start else { return "" }
    let sessions = history.filter { $0.start >= monday && $0.start <= now && $0.completed > 0 }
    let days = Set(sessions.map { week.startOfDay(for: $0.start) }).count
    if let active {
      return "\(active.day) devam ediyor. \(active.completed) / \(active.planned) set tamamlandı."
    }
    if days > 0 {
      return
        "Bu hafta \(days) gün antrenman yaptın. Toplam \(sessions.reduce(0){$0 + $1.completed}) set."
    }
    if let last = history.last(where: { $0.start <= now && $0.completed > 0 }) {
      return "Son antrenmanın \(last.day) idi."
    }
    return "İlk antrenmanın için hazırsın."
  }
}

extension Session {
  mutating func mark(_ id: String, _ row: Int, rest: Int) {
    guard let i = blocks.firstIndex(where: { $0.id == id }), blocks[i].sets.indices.contains(row),
      blocks[i].sets[row].valid
    else { return }
    blocks[i].sets[row].done.toggle()
    let duration = blocks[i].lift.restSeconds ?? rest
    restingLift = blocks[i].sets[row].done ? id : nil
    until = restingLift != nil && duration > 0 ? Date().addingTimeInterval(Double(duration)) : nil
  }
}

extension Block {
  func repTarget(after old: Block) -> String? {
    guard old.id == id, old.sets.count == lift.count, old.lift.count == lift.count,
      let load = old.sets.first?.kg, load > 0,
      old.sets.allSatisfy({ $0.done && $0.kg == load && $0.valid }),
      let weakest = old.sets.map(\.reps).min(), weakest < lift.high,
      let index = old.sets.lastIndex(where: { $0.reps == weakest }),
      sets.indices.contains(index), !sets[index].done, sets[index].kg == load
    else { return nil }
    return "\(index + 1). set → \(weakest + 1)"
  }

  var heaviest: Entry? {
    sets.filter { $0.done && $0.valid && $0.kg > 0 }.max { ($0.kg, $0.reps) < ($1.kg, $1.reps) }
  }

  func record(in history: [Session]) -> Entry? {
    guard let best = heaviest else {
      return nil
    }
    var baseline = false
    for session in history {
      guard let prior = session.blocks.first(where: { $0.id == id }) else { continue }
      for set in prior.sets where set.done && set.kg > 0 {
        baseline = true
        if (set.kg, set.reps) >= (best.kg, best.reps) { return nil }
      }
    }
    return baseline ? best : nil
  }
  func gain(in history: [Session]) -> Int? {
    for session in history.reversed() {
      guard let previous = session.blocks.first(where: { $0.id == id && !$0.logged.isEmpty }) else {
        continue
      }
      guard comparable(to: previous) else { return nil }
      let delta = logged.reduce(0) { $0 + $1.reps } - previous.logged.reduce(0) { $0 + $1.reps }
      return delta > 0 ? delta : nil
    }
    return nil
  }
}

extension Session {
  var upcoming: String? {
    guard let startIndex = blocks.firstIndex(where: { $0.id == restingLift }) else { return nil }
    for offset in blocks.indices {
      let block = blocks[(startIndex + offset) % blocks.count]
      if let i = block.sets.firstIndex(where: { !$0.done }) {
        let kg = block.sets[i].kg
        let load =
          kg > 0 ? " · " + kg.formatted(.number.locale(Locale(identifier: "tr_TR"))) + " kg" : ""
        return "\(block.id) · \(i+1). set" + load
      }
    }
    return nil
  }
}

extension Journal {
  static func decodeBackup(_ data: Data) throws -> Journal {
    let bad = CocoaError(.fileReadCorruptFile)
    guard data.count <= 32 * 1024 * 1024 else { throw bad }
    let journal = try JSONDecoder().decode(Self.self, from: data)
    func valid(_ lift: Lift) -> Bool {
      !lift.id.isEmpty && (1...15).contains(lift.count) && lift.low >= 1 && lift.low <= lift.high
        && lift.high <= 100 && (0...600).contains(lift.restSeconds ?? 0) && lift.weightStep > 0
        && lift.weightStep <= 100
    }
    let sessions = journal.history + (journal.active.map { [$0] } ?? [])
    let dayIDs = Set(journal.days.map(\.id))
    guard journal.version == 1, !dayIDs.isEmpty, dayIDs.count == journal.days.count,
      (0...600).contains(journal.rest),
      journal.days.allSatisfy({ day in
        !day.id.isEmpty && day.lifts.allSatisfy(valid)
          && Set(day.lifts.map(\.id)).count == day.lifts.count
      }),
      Set(journal.measures.map(\.id)).count == journal.measures.count,
      journal.measures.allSatisfy({ (0.01...1000).contains($0.value) }),
      Set(sessions.map(\.id)).count == sessions.count
    else { throw bad }
    for session in sessions {
      guard dayIDs.contains(session.day),
        Set(session.blocks.map(\.id)).count == session.blocks.count,
        session.blocks.allSatisfy({
          valid($0.lift) && $0.sets.count <= 15 && $0.sets.allSatisfy(\.valid)
        }),
        session.start >= Date.distantPast, session.start < Date.distantFuture,
        (session.until ?? session.start) <= Date.distantFuture,
        (session.until ?? session.start) >= Date.distantPast,
        (session.end ?? session.start) <= Date.distantFuture,
        (session.end ?? session.start) >= Date.distantPast
      else { throw bad }
    }
    return journal
  }
}

struct PersonalBest: Identifiable {
  let id: String
  let date: Date
  let entry: Entry
}

extension Journal {
  var personalBests: [PersonalBest] {
    var best: [String: PersonalBest] = [:]
    for session in history {
      for block in session.blocks {
        guard let entry = block.heaviest else { continue }
        if let old = best[block.id], (old.entry.kg, old.entry.reps) >= (entry.kg, entry.reps) {
          continue
        }
        best[block.id] = PersonalBest(id: block.id, date: session.start, entry: entry)
      }
    }
    return best.values.sorted { $0.date == $1.date ? $0.id < $1.id : $0.date > $1.date }
  }
}

#if DEBUG || os(macOS)
  extension Journal {
    // Synthetic sessions for deterministic model and UI tests only.
    static func testFixture() -> Journal {
      var journal = Journal()
      for index in [0, 2] {
        let day = journal.days[index]
        let date = Calendar(identifier: .gregorian).date(
          from: DateComponents(year: 2024, month: 1, day: index == 0 ? 1 : 4, hour: 12))!
        let blocks = day.lifts.filter { !$0.optional }.enumerated().map { i, lift in
          let skipped = index == 2 && [2, 5].contains(i)
          let kg = i == 1 ? (index == 0 ? 45.0 : 40.0) : Double(20 + 5 * i)
          let reps = i == 0 ? 7 : lift.high
          return Block(
            lift: lift,
            sets: Array(
              repeating: Entry(kg: kg, reps: reps, done: true), count: skipped ? 0 : lift.count))
        }
        journal.history.append(Session(day: day.id, start: date, blocks: blocks))
      }
      return journal
    }
  }
#endif
