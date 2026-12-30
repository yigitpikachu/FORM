import SwiftUI

struct HistoryEditor: View {
  private enum Field: Identifiable {
    case weight(Int)
    case reps(Int)
    case count
    var id: String { String(describing: self) }
  }
  @State private var field: Field?
  @State private var count: Int
  @State private var confirmReduction = false
  @Environment(Store.self) private var store
  @Environment(\.dismiss) private var dismiss
  let session: Session
  let block: Block
  @State private var rows: [Entry]
  @State private var failed = false
  init(session: Session, block: Block) {
    self.session = session
    self.block = block
    _rows = State(initialValue: block.sets)
    _count = State(initialValue: block.sets.count)
  }
  var body: some View {
    let sets = Array(rows.prefix(count))
    let empty = session.completed == block.logged.count && !sets.contains(where: { $0.done })
    NavigationStack {
      Form {
        Section {
          Text(block.id).font(.headline)
          Text(session.start, format: .dateTime.day().month(.wide).year().hour().minute())
          Button {
            field = .count
          } label: {
            LabeledContent("Set sayısı", value: "\(count)").contentShape(Rectangle())
          }.buttonStyle(.plain).accessibilityIdentifier("history-count")
        }
        Section {
          ForEach(sets.indices, id: \.self) { i in
            HStack {
              Text("\(i+1)").frame(width: 36)
              Button {
                field = .weight(i)
              } label: {
                Text(rows[i].kg.formatted(.number.locale(Locale(identifier: "tr_TR")))).frame(
                  maxWidth: .infinity, minHeight: 44, alignment: .leading
                ).contentShape(Rectangle())
              }.buttonStyle(.plain).accessibilityLabel("Set \(i+1) kg")
              Button {
                field = .reps(i)
              } label: {
                Text("\(rows[i].reps)").frame(
                  maxWidth: .infinity, minHeight: 44, alignment: .leading
                ).contentShape(Rectangle())
              }.buttonStyle(.plain).accessibilityLabel("Set \(i+1) tekrar")
              Button {
                rows[i].done.toggle()
              } label: {
                Image(systemName: rows[i].done ? "checkmark.circle.fill" : "circle")
                  .foregroundStyle(rows[i].done ? Color.red : Color.secondary).font(.title2)
                  .frame(width: 44, height: 44)
              }.buttonStyle(.plain).accessibilityLabel("Set \(i+1) tamamlandı").accessibilityValue(
                rows[i].done ? "Evet" : "Hayır")
            }.monospacedDigit()
          }
        } header: {
          HStack {
            Text("Set").frame(width: 36)
            Text("kg").frame(maxWidth: .infinity, alignment: .leading)
            Text("Tekrar").frame(maxWidth: .infinity, alignment: .leading)
            Text("Onay").frame(width: 44)
          }.textCase(nil).lineLimit(1).minimumScaleFactor(0.8)
        } footer: {
          if empty {
            Text("Antrenmanda en az bir set onaylı kalmalı.")
          } else {
            Text(
              "Yalnızca yaptığın setleri işaretle. İşaretsiz değerler öneri olabilir ve toplama dahil edilmez."
            )
          }
        }
        NavigationLink("Hareket geçmişi") { LiftHistory(name: block.id) }
      }
      .sheet(item: $field) { selection in
        switch selection {
        case .weight(let i):
          SetPicker(
            kind: .weight,
            title: "\(i+1). set · " + (block.id.contains("Dumbbell") ? "Tek dambıl" : "Ağırlık"),
            initial: rows[i].kg
          ) { rows[i].kg = $0 }
        case .reps(let i):
          SetPicker(kind: .reps, title: "\(i+1). set · Tekrar", initial: Double(rows[i].reps)) {
            rows[i].reps = Int($0)
          }
        case .count:
          SetPicker(kind: .count, title: "Set sayısı", initial: Double(max(1, count))) { value in
            count = Int(value)
            while rows.count < count {
              rows.append(Entry(kg: rows.last?.kg ?? 0, reps: rows.last?.reps ?? block.lift.low))
            }
          }
        }
      }
      .confirmationDialog(
        "Son \(block.sets.count - count) set kayıttan çıkarılsın mı?",
        isPresented: $confirmReduction, titleVisibility: .visible
      ) {
        Button("Çıkar ve kaydet", role: .destructive) { save(sets) }
      }
      .navigationTitle(session.day).navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .cancellationAction) { Button("Vazgeç") { dismiss() } }
        ToolbarItem(placement: .confirmationAction) {
          Button("Kaydet") {
            if count < block.sets.count { confirmReduction = true } else { save(sets) }
          }.disabled(empty || sets.isEmpty || sets == block.sets)
        }
      }.alert("Kayıt güncellenemedi", isPresented: $failed) { Button("Tamam") {} }
    }
  }
  private func save(_ sets: [Entry]) {
    if store.data.correct(session: session.id, lift: block.id, sets: sets) {
      dismiss()
    } else {
      failed = true
    }
  }
}
