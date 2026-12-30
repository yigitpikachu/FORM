import SwiftUI
import UserNotifications

struct WorkoutReport: View {
  @Environment(Store.self) private var store
  @Environment(\.dismiss) private var dismiss
  let session: Session
  var body: some View {
    let prior = Array(store.data.history.prefix { $0.id != session.id })
    let records = session.blocks.compactMap { block in
      block.record(in: prior).map { (block.id, $0) }
    }
    let gains = session.blocks.compactMap { block in block.gain(in: prior).map { (block.id, $0) } }
    let duration = max(0, Int((session.end ?? session.start).timeIntervalSince(session.start)))
    NavigationStack {
      List {
        Section {
          Text(session.day).font(.title2)
          LabeledContent("Süre", value: String(format: "%d:%02d", duration / 60, duration % 60))
          LabeledContent("Tamamlanan set", value: String(session.completed))
        }
        if !records.isEmpty {
          Section("Kişisel rekorlar") {
            ForEach(records, id: \.0) { item in
              LabeledContent {
                Text(item.1.kg.formatted() + " kg × " + String(item.1.reps))
              } label: {
                Label(item.0, systemImage: "trophy.fill")
              }
            }
          }
        }
        if !gains.isEmpty {
          Section("Aynı kiloda gelişim") {
            ForEach(gains, id: \.0) { item in LabeledContent(item.0, value: "+\(item.1) tekrar") }
          }
        }
        if records.isEmpty && gains.isEmpty {
          Text("Bu antrenmanda yeni rekor veya aynı kiloda tekrar artışı yok.").font(.subheadline)
            .foregroundStyle(.secondary)
        }
        if !store.backup.message.isEmpty {
          Text(store.backup.message).font(.footnote).foregroundStyle(.secondary)
            .accessibilityIdentifier("backup-status")
        }
        NavigationLink("Tüm setler") { Summary(session: session) }
      }.navigationTitle("Antrenman özeti").navigationBarTitleDisplayMode(.inline)
        .toolbar { Button("Bitti") { dismiss() }.accessibilityIdentifier("close-report") }
    }
  }
}

enum RestAlert {
  static let id = "form.rest"
  @MainActor static func schedule(_ end: Date?) {
    let center = UNUserNotificationCenter.current()
    center.removePendingNotificationRequests(withIdentifiers: [id])
    center.removeDeliveredNotifications(withIdentifiers: [id])
    guard let end, end.timeIntervalSinceNow > 0 else { return }
    let content = UNMutableNotificationContent()
    content.title = "Dinlenme bitti"
    content.body = "Antrenmanına devam edebilirsin."
    content.sound = .default
    let trigger = UNTimeIntervalNotificationTrigger(
      timeInterval: max(1, end.timeIntervalSinceNow), repeats: false)
    center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger)) { error in
      if let error { print("Dinlenme bildirimi: \(error.localizedDescription)") }
    }
  }
}

struct AlertOption: View {
  @AppStorage("restAlerts") private var enabled = false
  @State private var denied = false
  var body: some View {
    Toggle(
      "Dinlenme bitiş uyarısı",
      isOn: Binding(
        get: { enabled },
        set: { value in
          if !value {
            enabled = false
            return
          }
          Task {
            enabled =
              (try? await UNUserNotificationCenter.current().requestAuthorization(options: [
                .sound, .alert,
              ])) == true
            denied = !enabled
          }
        })
    ).alert("Bildirim izni gerekiyor", isPresented: $denied) {
      Button("Ayarlar") {
        if let url = URL(string: UIApplication.openSettingsURLString) {
          UIApplication.shared.open(url)
        }
      }
      Button("Vazgeç", role: .cancel) {}
    }
  }
}
