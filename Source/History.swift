import Charts
import SwiftUI

struct Summary: View {
  @Environment(Store.self) var store
  let session: Session
  var body: some View {
    let current = store.data.history.first { $0.id == session.id } ?? session
    List {
      Text(current.start, format: .dateTime.day().month(.wide).year().hour().minute())
      Section("\(current.completed) kayıtlı set") {
        ForEach(current.blocks) { block in
          HistoryRow(session: current, block: block)
        }
      }
    }.navigationTitle(current.day)
  }
}

private struct WorkoutHistory: View {
  @Environment(Store.self) var store
  @State private var search = ""
  var body: some View {
    let query = search.trimmingCharacters(in: .whitespacesAndNewlines)
    let days = Dictionary(grouping: store.data.history.reversed()) {
      Calendar.current.startOfDay(for: $0.start)
    }
    List {
      ForEach(days.keys.sorted(by: >), id: \.self) { date in
        let sessions = days[date, default: []]
        let title = date.formatted(
          .dateTime.locale(Locale(identifier: "tr_TR")).day().month(.wide).year().weekday(.wide))
        if query.isEmpty || title.localizedCaseInsensitiveContains(query)
          || sessions.contains(where: { session in
            session.day.localizedCaseInsensitiveContains(query)
              || session.blocks.contains { $0.id.localizedCaseInsensitiveContains(query) }
          })
        {
          NavigationLink {
            List {
              ForEach(sessions) { session in
                Section {
                  ForEach(session.blocks) { block in HistoryRow(session: session, block: block) }
                } header: {
                  HStack {
                    Text(session.day)
                    Text(session.start, style: .time)
                    Spacer()
                    Text("\(session.completed) set")
                  }.textCase(nil)
                }
              }
            }.navigationTitle(title).navigationBarTitleDisplayMode(.inline)
          } label: {
            HStack {
              VStack(alignment: .leading, spacing: 5) {
                Text(title).font(.subheadline.weight(.medium))
                Text(sessions.map(\.day).joined(separator: " · ")).font(.subheadline)
                  .foregroundStyle(.secondary)
              }
              Spacer()
              Text("\(sessions.reduce(0){ $0 + $1.completed }) set").font(.subheadline)
                .foregroundStyle(.secondary)
            }.padding(.vertical, 4)
          }.accessibilityIdentifier("history-day")
        }
      }
    }.navigationTitle("Antrenman geçmişi").navigationBarTitleDisplayMode(.inline)
      .searchable(
        text: $search, placement: .navigationBarDrawer(displayMode: .always),
        prompt: "Hareket, program veya tarih")
  }
}

private struct HistoryRow: View {
  let session: Session
  let block: Block
  @State private var editing = false
  var body: some View {
    Button {
      editing = true
    } label: {
      HStack {
        VStack(alignment: .leading, spacing: 5) {
          Text(block.id).foregroundStyle(.primary)
          if !block.logged.isEmpty || block.sets.isEmpty {
            Text(block.summary).foregroundStyle(.secondary)
          }
          let pending = block.sets.filter { !$0.done }
          if !pending.isEmpty {
            Text("Onaylanmadı · " + Block.describe(pending))
              .foregroundStyle(.secondary)
          }
        }.font(.subheadline)
        Spacer()
        Image(systemName: "pencil").foregroundStyle(.secondary)
      }.contentShape(Rectangle())
    }.buttonStyle(.plain).accessibilityIdentifier("edit-" + block.id)
      .sheet(isPresented: $editing) { HistoryEditor(session: session, block: block) }
  }
}
struct ProgressPage: View {
  @Environment(Store.self) var store
  var body: some View {
    let sessions = store.data.history.reversed()
    let cutoff = Calendar.current.date(
      byAdding: .day, value: -6, to: Calendar.current.startOfDay(for: Date()))!
    let recent = sessions.filter { $0.start >= cutoff && $0.start <= Date() }
    let groups = Dictionary(
      grouping: recent.flatMap(\.blocks).filter { !$0.logged.isEmpty }, by: { $0.lift.muscle })
    List {
      NavigationLink("Antrenman geçmişi") { WorkoutHistory() }
      NavigationLink {
        PersonalRecords()
      } label: {
        Label("Kişisel rekorlar", systemImage: "trophy")
      }
      Section("Son 7 gün · \(recent.reduce(0){$0+$1.completed}) tamamlanan set") {
        ForEach(groups.keys.sorted(), id: \.self) { group in
          LabeledContent(
            group, value: String(groups[group, default: []].reduce(0) { $0 + $1.logged.count }))
        }
      }
      Section("Hareket geçmişi") {
        ForEach(Array(Set(sessions.flatMap(\.blocks).map(\.id))).sorted(), id: \.self) { name in
          NavigationLink(name) { LiftHistory(name: name) }
        }
      }
    }.navigationTitle("Gelişim")
  }
}
struct LiftHistory: View {
  let name: String
  @Environment(Store.self) var store
  @State private var months = 0
  var body: some View {
    let cut = Calendar.current.date(byAdding: .month, value: -months, to: Date()) ?? Date()
    let records = store.data.history.filter { session in
      (months == 0 || session.start >= cut)
        && session.blocks.contains { $0.id == name }
    }
    let sessions = records.filter { $0.blocks.contains { $0.id == name && !$0.logged.isEmpty } }
    let latest = sessions.last?.blocks.first { $0.id == name }
    List {
      Text(name).font(.title3)
      Picker("Dönem", selection: $months) {
        Text("1 Ay").tag(1)
        Text("3 Ay").tag(3)
        Text("1 Yıl").tag(12)
        Text("Tümü").tag(0)
      }.pickerStyle(.segmented)
      if let latest {
        let points = sessions.filter { $0.blocks.contains { $0.comparable(to: latest) } }
        if points.count >= 2, let load = latest.logged.first?.kg {
          Section("Toplam tekrar · \(load.formatted()) kg · \(latest.logged.count) set") {
            Chart(points) { session in
              if let b = session.blocks.first(where: { $0.id == name }) {
                LineMark(
                  x: .value("Tarih", session.start),
                  y: .value("Tekrar", b.logged.reduce(0) { $0 + $1.reps })
                ).symbol(.circle).foregroundStyle(.red)
              }
            }.frame(height: 155)
          }
        } else {
          Text("Grafik için aynı ağırlık ve set sayısında iki tam kayıt gerekli.").font(.footnote)
            .foregroundStyle(.secondary)
        }
      }
      if records.isEmpty { Text("Bu dönemde kayıt yok.") }
      ForEach(records.reversed()) { session in
        if let block = session.blocks.first(where: { $0.id == name }) {
          Section(
            session.day + " · "
              + session.start.formatted(
                .dateTime.locale(Locale(identifier: "tr_TR")).day().month().year())
          ) {
            HistoryRow(session: session, block: block)
          }
        }
      }
      TextField(
        "Not ekle",
        text: Binding(get: { store.data.notes[name] ?? "" }, set: { store.data.notes[name] = $0 }))
    }.navigationTitle("Tüm geçmiş")
  }
}
struct Measures: View {
  @Environment(Store.self) var store
  @State private var name = "Kilo"
  @State private var input = ""
  @State private var date = Date()
  var body: some View {
    let rows = store.data.measures.filter { $0.name == name }.sorted { $0.date < $1.date }
    let unit = name == "Kilo" ? "kg" : "cm"
    let value = Double(input.replacingOccurrences(of: ",", with: "."))
    List {
      Picker("Ölçüm", selection: $name) {
        ForEach(
          ["Kilo", "Göğüs", "Bel", "Kalça", "Omuz", "Kol", "Üst bacak", "Baldır"], id: \.self
        ) { Text($0) }
      }.onChange(of: name) { input = "" }
      if rows.count > 1 {
        Chart(rows) { m in
          LineMark(x: .value("Tarih", m.date), y: .value(unit, m.value)).symbol(.circle)
            .foregroundStyle(.red)
        }.frame(height: 170)
      }
      Section("Yeni ölçüm") {
        DatePicker("Tarih", selection: $date, in: ...Date(), displayedComponents: .date)
        TextField("Değer (\(unit))", text: $input)
        Button("Kaydet") {
          if let value {
            store.data.measures.append(Measure(date: date, name: name, value: value))
            input = ""
          }
        }.disabled(!(0.01...1000).contains(value ?? 0))
      }
      ForEach(rows.reversed()) { m in
        HStack {
          Text(m.date, style: .date)
          Spacer()
          Text("\(m.value.formatted()) \(unit)")
        }
      }
    }.navigationTitle("Vücut")
  }
}

struct LiftDetail: View {
  @Environment(Store.self) var store
  let lift: Lift
  var body: some View {
    let past = store.data.previous(lift.id)?.block
    ScrollView {
      VStack(alignment: .leading, spacing: 22) {
        VStack(alignment: .leading) {
          Text(lift.id).font(.title2)
          Text(lift.muscle + (lift.id.contains("Dumbbell") ? " · Tek dambıl" : "")).foregroundStyle(
            .secondary)
        }
        if let past {
          VStack(alignment: .leading, spacing: 8) {
            Text("Önceki performans").foregroundStyle(.secondary).font(.subheadline)
            Text(past.summary)
          }
        }
        NavigationLink("Tüm geçmiş ›") { LiftHistory(name: lift.id) }
        LabeledContent("Hedef", value: lift.target)
        Divider()
        LabeledContent("Dinlenme", value: "\(lift.restSeconds ?? store.data.rest) sn")
        TextField(
          "Not ekle",
          text: Binding(
            get: { store.data.notes[lift.id] ?? "" }, set: { store.data.notes[lift.id] = $0 }))
      }.frame(maxWidth: .infinity, alignment: .leading).padding(24)
    }
  }
}

private struct PersonalRecords: View {
  @Environment(Store.self) private var store
  @State private var query = ""
  var body: some View {
    let rows = store.data.personalBests.filter {
      query.isEmpty || $0.id.localizedCaseInsensitiveContains(query)
    }
    List {
      Section {
        ForEach(rows) { record in
          NavigationLink {
            LiftHistory(name: record.id)
          } label: {
            HStack(spacing: 10) {
              VStack(alignment: .leading, spacing: 5) {
                Text(record.id).font(.subheadline.weight(.medium))
                HStack(spacing: 4) {
                  Text(record.date, format: .dateTime.day().month(.abbreviated).year())
                  if record.id.contains("Dumbbell") { Text("· Tek dambıl") }
                }.font(.caption).foregroundStyle(.secondary)
              }
              Spacer(minLength: 0)
              Text(
                record.entry.kg.formatted(.number.locale(Locale(identifier: "tr_TR")))
                  + " kg × \(record.entry.reps)"
              )
              .font(.subheadline.weight(.semibold)).monospacedDigit().fixedSize(
                horizontal: true, vertical: false
              )
              .accessibilityIdentifier("best-" + record.id)
            }.padding(.vertical, 4)
          }
        }
      } header: {
        Text("En yüksek ağırlık").textCase(nil)
      } footer: {
        Text(
          "Her hareket için en ağır onaylı set gösterilir. Ağırlık eşitse en yüksek tekrar sayısı esas alınır."
        )
      }
    }
    .overlay {
      if rows.isEmpty {
        if query.isEmpty {
          ContentUnavailableView("Henüz kayıt yok", systemImage: "trophy")
        } else {
          ContentUnavailableView.search(text: query)
        }
      }
    }
    .navigationTitle("Kişisel rekorlar").navigationBarTitleDisplayMode(.inline)
    .searchable(
      text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: "Hareket ara")
  }
}
