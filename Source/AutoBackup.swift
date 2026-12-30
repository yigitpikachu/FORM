import SwiftUI
import UniformTypeIdentifiers

struct BackupDestination: Codable, Sendable {
  let name: String
  let folder: Bool
  let bookmark: Data

  init(_ url: URL) throws {
    let scoped = url.startAccessingSecurityScopedResource()
    defer { if scoped { url.stopAccessingSecurityScopedResource() } }
    name = url.lastPathComponent
    folder = try url.resourceValues(forKeys: [.isDirectoryKey]).isDirectory == true
    if !folder { _ = try Backup.load(url) }
    bookmark = try url.bookmarkData(
      options: .minimalBookmark, includingResourceValuesForKeys: nil, relativeTo: nil)
  }

  func write(_ snapshot: URL) async throws -> BackupDestination {
    var stage = "Konum"
    do {
      var stale = false
      let url = try URL(
        resolvingBookmarkData: bookmark, options: [.withoutUI], relativeTo: nil,
        bookmarkDataIsStale: &stale)
      let scoped = url.startAccessingSecurityScopedResource()
      defer { if scoped { url.stopAccessingSecurityScopedResource() } }
      let target = folder ? url.appendingPathComponent("FORM-Guncel.json") : url
      let data = try Data(contentsOf: snapshot)
      _ = try Journal.decodeBackup(data)
      stage = "Dosya erişimi"
      var coordinationError: NSError?
      var result: Result<Void, Error>?
      NSFileCoordinator().coordinate(
        writingItemAt: target, options: .forReplacing, error: &coordinationError
      ) { local in
        result = Result {
          if FileManager.default.fileExists(atPath: local.path) {
            stage = "Okuma"
            let old = try Data(contentsOf: local, options: .mappedIfSafe)
            if old == data { return }
            _ = try Journal.decodeBackup(old)
          }
          stage = "Yazma"
          try data.write(to: local, options: .atomic)
        }
      }
      if let coordinationError { throw coordinationError }
      guard let result else { throw CocoaError(.fileWriteUnknown) }
      try result.get()
      stage = "Doğrulama"
      var verified = false
      for delay in [0, 2, 4] {
        if delay > 0 { try await Task.sleep(for: .seconds(delay)) }
        coordinationError = nil
        NSFileCoordinator().coordinate(
          readingItemAt: target, options: [], error: &coordinationError
        ) { local in
          verified = (try? Data(contentsOf: local)) == data
        }
        if verified { break }
      }
      if let coordinationError { throw coordinationError }
      guard verified else { throw CocoaError(.fileReadCorruptFile) }
      stage = "Bağlantı yenileme"
      return stale || !folder ? try BackupDestination(url) : self
    } catch {
      let cause = error as NSError
      throw NSError(domain: stage + " · " + cause.domain, code: cause.code)
    }
  }
}

@MainActor @Observable final class AutoBackup {
  private let directory: URL
  private let defaults: UserDefaults
  private(set) var destination: BackupDestination?
  private(set) var snapshots: [URL] = []
  private(set) var busy = false
  private(set) var message = ""
  private(set) var pending: [String]
  private(set) var lastCopy: Date?

  init(archive: URL) {
    directory = archive.deletingLastPathComponent().appendingPathComponent(
      archive.lastPathComponent + "-backups", isDirectory: true)
    defaults = UserDefaults(suiteName: "FORM.autobackup." + archive.lastPathComponent) ?? .standard
    pending = defaults.stringArray(forKey: "pending") ?? []
    lastCopy = defaults.object(forKey: "lastCopy") as? Date
    if let saved = defaults.data(forKey: "destination") {
      destination = try? JSONDecoder().decode(BackupDestination.self, from: saved)
    }
    reload()
    if snapshots.count > 1, let newest = snapshots.first,
      (try? Journal.decodeBackup(Data(contentsOf: newest))) != nil
    {
      if !pending.isEmpty && pending.contains(newest.lastPathComponent) {
        pending = [newest.lastPathComponent]
        defaults.set(pending, forKey: "pending")
      }
      trim()
    }
  }

  private func reload() {
    snapshots =
      ((try? FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil))
      ?? [])
      .filter { $0.lastPathComponent.hasPrefix("FORM-") && $0.pathExtension == "json" }
      .sorted { $0.lastPathComponent > $1.lastPathComponent }
  }

  func capture(_ journal: Journal) {
    do {
      let file = directory.appendingPathComponent(
        "FORM-\(Int(Date().timeIntervalSince1970 * 1000))-\(UUID().uuidString.prefix(8)).json")
      let data = try JSONEncoder().encode(journal)
      _ = try Journal.decodeBackup(data)
      try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
      try data.write(to: file, options: .atomic)
      guard try Data(contentsOf: file) == data else { throw CocoaError(.fileReadCorruptFile) }
      reload()
      message = "iPhone’a yedeklendi."
      if destination != nil {
        pending = [file.lastPathComponent]
        defaults.set(pending, forKey: "pending")
        retry()
      }
      if !busy { trim() }
    } catch { message = "Yerel yedek oluşturulamadı. Antrenman kaydın korundu." }
  }

  private func trim() {
    guard let newest = snapshots.first, (try? Journal.decodeBackup(Data(contentsOf: newest))) != nil
    else { return }
    for file in snapshots.dropFirst() where !pending.contains(file.lastPathComponent) {
      try? FileManager.default.removeItem(at: file)
    }
    reload()
  }

  func configure(_ target: BackupDestination?, journal: Journal) {
    guard !busy else { return }
    destination = target
    defaults.set(target.flatMap { try? JSONEncoder().encode($0) }, forKey: "destination")
    lastCopy = nil
    defaults.removeObject(forKey: "lastCopy")
    pending = []
    defaults.removeObject(forKey: "pending")
    message = ""
    if target != nil { capture(journal) }
  }

  func retry() {
    guard !busy, destination != nil, !pending.isEmpty else { return }
    busy = true
    message = "Yedek kopyalanıyor…"
    Task {
      defer {
        busy = false
        trim()
      }
      while let name = pending.first, let target = destination {
        guard let snapshot = snapshots.first(where: { $0.lastPathComponent == name }) else {
          message = "Yerel yedek bulunamadı. Konumu yeniden seç."
          return
        }
        do {
          let refreshed = try await Task.detached(priority: .utility) {
            try await target.write(snapshot)
          }
          .value
          destination = refreshed
          defaults.set(try JSONEncoder().encode(refreshed), forKey: "destination")
          defaults.removeObject(forKey: "copyIssue")
          if pending.first == name { pending.removeFirst() }
          defaults.set(pending, forKey: "pending")
          lastCopy = Date()
          defaults.set(lastCopy, forKey: "lastCopy")
        } catch {
          if pending.first != name { continue }
          let issue = (error as NSError).domain + " " + String((error as NSError).code)
          defaults.set(issue, forKey: "copyIssue")
          message = "iPhone’a kaydedildi. Dış kopya bekliyor. " + issue
          return
        }
      }
      message = "Yedek seçilen konumdan okunarak doğrulandı."
    }
  }
}

struct AutomaticBackupView: View {
  @Environment(Store.self) private var store
  @State private var choosing = false
  @State private var candidate: BackupDestination?
  @State private var confirming = false
  @State private var problem = ""
  var body: some View {
    let backup = store.backup
    Form {
      Section("Her antrenmandan sonra") {
        LabeledContent("iPhone", value: "Açık")
        if let target = backup.destination {
          LabeledContent(target.folder ? "Klasör" : "Dosya", value: target.name)
          if let last = backup.lastCopy {
            LabeledContent("Son kopya") {
              Text(last, format: .dateTime.day().month().hour().minute())
            }
          }
          if !backup.pending.isEmpty {
            Button("Bekleyenleri yeniden dene (\(backup.pending.count))") { backup.retry() }
              .disabled(backup.busy)
          }
        }
        if !backup.message.isEmpty {
          Text(backup.message).font(.footnote).foregroundStyle(.secondary)
        }
      }
      Section {
        Button("Klasör veya yedek dosyası seç") { choosing = true }.disabled(backup.busy)
        if backup.destination != nil {
          Button("Dış yedeklemeyi kapat", role: .destructive) {
            backup.configure(nil, journal: store.data)
          }.disabled(backup.busy)
        }
        if !problem.isEmpty { Text(problem).font(.footnote) }
      } footer: {
        Text(
          "Dosyalar’da özel bir Google Drive klasörü seç. Klasör seçilemiyorsa önce Yedek oluştur ile Drive’a kaydet, ardından o JSON dosyasını seç. Dosyalar şifresizdir. Buluta yüklemeyi Drive yönetir."
        )
      }
      Section {
        if backup.snapshots.isEmpty {
          Text("İlk yedeğin antrenmanı kaydettiğinde oluşacak.").foregroundStyle(.secondary).font(
            .subheadline)
        }
        ForEach(backup.snapshots.prefix(1), id: \.self) { url in
          ShareLink(item: url) {
            Label(
              (try? url.resourceValues(forKeys: [.contentModificationDateKey])
                .contentModificationDate?.formatted(date: .abbreviated, time: .shortened))
                ?? url.lastPathComponent, systemImage: "square.and.arrow.up")
          }
        }
      } header: {
        Text("Son yerel yedek")
      } footer: {
        Text(
          "Uygulamayı silersen yerel yedek silinir. Yedeği Dosyalar’a kaydedip Yedekten geri yükle ile açabilirsin."
        )
      }
    }.navigationTitle("Otomatik yedekleme").navigationBarTitleDisplayMode(.inline)
      .fileImporter(isPresented: $choosing, allowedContentTypes: [.folder, .json]) { result in
        Task {
          do {
            let url = try result.get()
            candidate = try await Task.detached { try BackupDestination(url) }.value
            problem = ""
            confirming = true
          } catch { problem = "Konum açılamadı. Bir klasör veya geçerli FORM yedeği seç." }
        }
      }
      .alert("Otomatik yedekleme açılsın mı?", isPresented: $confirming, presenting: candidate) {
        target in
        Button("İptal", role: .cancel) {}
        Button("Aç ve yedekle") { backup.configure(target, journal: store.data) }
      } message: { target in
        Text(
          target.folder
            ? "Şimdi ve her antrenmandan sonra \(target.name) klasöründeki FORM-Guncel.json oluşturulacak veya güncellenecek."
            : "Şimdi ve her antrenmandan sonra \(target.name) dosyasının üzerine yazılacak.")
      }
  }
}
