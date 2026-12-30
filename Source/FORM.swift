import Charts
import SwiftUI
import WidgetKit

@MainActor @Observable final class Store {
  private let file: Archive
  let backup: AutoBackup
  private var locked = true
  var finished: Session?
  var error: String?
  var data = Journal() {
    didSet {
      guard !locked else { return }
      do {
        try file.write(data)
        if data.history.count > oldValue.history.count { backup.capture(data) }
      } catch {
        self.error = "Kayıt yapılamadı. " + error.localizedDescription
      }
    }
  }
  init() {
    var testing = false
    var url = URL.applicationSupportDirectory.appending(path: "FORM/journal-v1.json")
    #if DEBUG
      if let id = ProcessInfo.processInfo.environment["FORM_TEST_ID"], UUID(uuidString: id) != nil {
        testing = true
        url = URL.temporaryDirectory.appending(path: id + ".json")
      }
    #endif
    file = Archive(url: url)
    backup = AutoBackup(archive: url)
    do {
      #if DEBUG
        if testing && !FileManager.default.fileExists(atPath: url.path) {
          try file.write(.testFixture())
        }
      #endif
      data = try file.read()
      locked = false
    } catch {
      locked = true
      self.error = "Kayıt okunamadı. Dosyanın üzerine yazılmadı. " + error.localizedDescription
    }
  }
  func restore(_ journal: Journal) throws {
    guard !locked, data.active == nil else { throw CocoaError(.fileWriteUnknown) }
    try file.write(journal)
    locked = true
    data = journal
    locked = false
    error = nil
  }
  var blocked: Bool { locked }
}
@main struct FormApp: App {
  @State private var store = Store()
  var body: some Scene {
    WindowGroup {
      Group {
        if store.blocked {
          Text(store.error ?? "Dosya okunamadı")
        } else {
          RootView().environment(store)
        }
      }.environment(\.locale, Locale(identifier: "tr_TR")).tint(.red).preferredColorScheme(.light)
    }
  }
}
struct RootView: View {
  @Environment(Store.self) var store
  @State private var training = false
  @AppStorage("restAlerts") private var alerts = false
  @Environment(\.scenePhase) private var phase
  var body: some View {
    @Bindable var s = store
    let live = store.data.active.map(LiveWorkout.init)
    Group {
      if training, let snapshot = store.data.active {
        Workout(
          dismiss: { training = false },
          session: Binding(
            get: { store.data.active ?? snapshot },
            set: { value in
              if store.data.active?.id == value.id { store.data.active = value }
            })
        ).background(Color(uiColor: .systemBackground).ignoresSafeArea())
      } else {
        TabView {
          NavigationStack { Home(training: $training) }.tabItem {
            Label("Bugün", systemImage: "calendar")
          }
          NavigationStack {
            List($s.data.days) { $day in
              NavigationLink {
                Editor(day: $day)
              } label: {
                LabeledContent(day.id, value: "\(day.total) set")
              }
            }.navigationTitle("Program")
          }.tabItem { Label("Program", systemImage: "square.3.layers.3d") }
          NavigationStack { ProgressPage() }.tabItem {
            Label("Gelişim", systemImage: "chart.line.uptrend.xyaxis")
          }
          NavigationStack { Measures() }.tabItem { Label("Vücut", systemImage: "person") }
        }
      }
    }
    .sheet(item: $s.finished) { WorkoutReport(session: $0) }
    .onChange(of: alerts ? store.data.active?.until : nil, initial: true) { _, end in
      RestAlert.schedule(end)
    }
    .task { store.backup.retry() }
    .task(id: live) { await LiveWorkout.sync(live) }
    .onChange(of: phase) {
      if phase == .active {
        store.backup.retry()
        Task { await LiveWorkout.sync(live) }
      }
    }
    .onContinueUserActivity(NSUserActivityTypeLiveActivity) { _ in
      training = store.data.active != nil
    }
    .overlay(alignment: .top) {
      if let error = store.error { Text(error).padding().background(.thickMaterial) }
    }

  }
}
extension View {
  func actionPill() -> some View {
    self.font(.body).foregroundStyle(.white).frame(maxWidth: .infinity, minHeight: 50).background(
      Color(red: 0.91, green: 0.185, blue: 0.14), in: Capsule())
  }
}
struct Home: View {
  @Environment(Store.self) var store
  @Binding var training: Bool
  @State private var preview: Int?
  @State private var showMap = false
  @State private var settings = false
  @AppStorage("greetingName") private var name =
    Bundle.main.object(forInfoDictionaryKey: "FORMGreeting") as? String ?? ""
  @AppStorage("showGreeting") private var showGreeting = true
  var body: some View {
    @Bindable var s = store
    let data = s.data
    let selected = preview.flatMap { data.days.indices.contains($0) ? $0 : nil } ?? data.next
    let day = data.active?.plan ?? data.days[selected]
    ScrollView {
      VStack(alignment: .leading, spacing: showGreeting ? 14 : 19) {
        HStack {
          HStack(spacing: 1) {
            Text("FORM").fontDesign(.rounded).tracking(2)
            Text("/").foregroundStyle(.red)
          }.font(.title2).fontWidth(.expanded)
          Spacer()
          Button {
            settings = true
          } label: {
            Image(systemName: "gearshape").frame(width: 44, height: 44)
          }.accessibilityLabel("Ayarlar").foregroundStyle(.primary)
        }
        if showGreeting && data.active == nil {
          VStack(alignment: .leading, spacing: 4) {
            let displayName = name.trimmingCharacters(in: .whitespacesAndNewlines)
            Text(displayName.isEmpty ? "Hoş geldin" : "Hoş geldin, " + displayName)
              .font(.title3.weight(.medium))
            TimelineView(.everyMinute) { _ in
              Text(data.weeklySummary()).font(.subheadline).foregroundStyle(.secondary)
            }
          }
        }
        HStack {
          if let active = data.active {
            Text("Devam ediyor · \(active.day)").fontWeight(.medium)
            Spacer()
            Text("\(active.completed) / \(active.planned) set").foregroundStyle(.secondary)
          } else {
            Text("Sıradaki antrenman · \(data.days[data.next].id)").fontWeight(.medium)
              .accessibilityIdentifier("next-workout")
            Spacer()
          }
        }.font(.subheadline)
        HStack(spacing: 10) {
          ForEach(data.days.indices, id: \.self) { i in
            Button {
              preview = i
            } label: {
              VStack {
                Capsule().fill(data.days[i].id == day.id ? Color.red : Color.gray.opacity(0.23))
                  .frame(height: 5)
                Text(data.days[i].id).font(.subheadline)
                  .fontWeight(data.days[i].id == day.id ? .semibold : .regular)
                  .foregroundStyle(data.days[i].id == day.id ? Color.primary : Color.secondary)
              }.frame(minHeight: 44).contentShape(Rectangle())
            }.buttonStyle(.plain).disabled(data.active != nil)
              .accessibilityAddTraits(data.days[i].id == day.id ? .isSelected : [])
          }
        }
        Button {
          showMap = true
        } label: {
          MuscleMap(day: day)
        }.buttonStyle(.plain).accessibilityIdentifier("muscle-map")
        Button {
          store.data.begin(day)
          training = true
        } label: {
          Text(
            data.active != nil
              ? "Devam et" : (selected == data.next ? "Antrenmana başla" : "\(day.id) ile başla")
          )
          .multilineTextAlignment(.center)
          .padding(.horizontal, 52)
          .padding(.vertical, 12)
          .actionPill()
          .overlay(alignment: .trailing) {
            Image(systemName: "arrow.right")
              .foregroundStyle(.white).padding(.trailing, 20).accessibilityHidden(true)
          }
        }.disabled(day.total == 0)
        if data.active == nil {
          NavigationLink {
            Editor(day: $s.data.days[selected])
          } label: {
            HStack {
              Text(selected == data.next ? "Bugünkü hareketler" : day.id)
              Spacer()
              Text("\(day.lifts.filter { !$0.optional }.count) hareket · \(day.total) set")
                .font(.subheadline).foregroundStyle(.secondary)
              Image(systemName: "chevron.right")
            }
          }
        }
        Divider()
        if let last = data.history.last {
          NavigationLink {
            Summary(session: last)
          } label: {
            VStack(alignment: .leading) {
              Text("Son antrenman").font(.subheadline).foregroundStyle(.secondary)
              Text("\(last.day)  ·  \(last.start.formatted(date:.abbreviated,time:.omitted))")
            }
          }
        }
      }.foregroundStyle(.primary).padding(.horizontal, 24).padding(.vertical, 12)
    }
    .sheet(isPresented: $showMap) { NavigationStack { Distribution(day: day) } }
    .sheet(isPresented: $settings) {
      NavigationStack {
        Form {
          Section("Ana ekran") {
            Toggle("Haftalık karşılama", isOn: $showGreeting)
            if showGreeting { TextField("Adın", text: $name) }
          }
          Stepper("Dinlenme · \(s.data.rest) sn", value: $s.data.rest, in: 0...600, step: 15)
          AlertOption()
          Text("Kilit ekranındaki uyarılar iPhone’un bildirim ve titreşim ayarlarına bağlıdır.")
            .font(.footnote).foregroundStyle(.secondary)
          BackupOptions()
        }.navigationTitle("Ayarlar").toolbar { Button("Bitti") { settings = false } }
      }
    }
  }
}
