import Foundation
import SwiftUI
import UniformTypeIdentifiers

struct Backup: FileDocument {
  static let readableContentTypes: [UTType] = [.json]
  let journal: Journal
  init(_ journal: Journal) { self.journal = journal }
  init(configuration: ReadConfiguration) throws {
    guard let data = configuration.file.regularFileContents else {
      throw CocoaError(.fileReadCorruptFile)
    }
    journal = try Journal.decodeBackup(data)
  }
  func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
    FileWrapper(regularFileWithContents: try JSONEncoder().encode(journal))
  }
  static func load(_ url: URL) throws -> Journal {
    let granted = url.startAccessingSecurityScopedResource()
    defer { if granted { url.stopAccessingSecurityScopedResource() } }
    var error: NSError?
    var result: Result<Journal, Error>?
    NSFileCoordinator().coordinate(readingItemAt: url, options: [], error: &error) { local in
      result = Result {
        let size = try local.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0
        guard size <= 32 * 1024 * 1024 else { throw CocoaError(.fileReadTooLarge) }
        return try Journal.decodeBackup(Data(contentsOf: local))
      }
    }
    if let error { throw error }
    guard let result else { throw CocoaError(.fileReadUnknown) }
    return try result.get()
  }
}

struct BackupOptions: View {
  @Environment(Store.self) private var store
  @State private var exporting = false
  @State private var importing = false
  @State private var pending: Journal?
  @State private var confirm = false
  @State private var status = ""
  @State private var busy = false
  var body: some View {
    Section {
      NavigationLink("Otomatik yedekleme") { AutomaticBackupView() }
      Button("Yedek oluştur", systemImage: "square.and.arrow.up") { exporting = true }
      Button("Yedekten geri yükle", systemImage: "arrow.down.doc") { importing = true }
        .disabled(store.data.active != nil || busy)
      if !status.isEmpty { Text(status).font(.footnote) }
    } header: {
      Text("Yedekleme")
    } footer: {
      Text(
        store.data.active == nil
          ? "Dosyalar’da Google Drive’ı seçebilirsin. JSON dosyası program, antrenman, ölçüm ve notlarını içerir. Şifresizdir, özel bir klasörde sakla."
          : "Geri yüklemek için önce antrenmanı bitir.")
    }
    .fileExporter(
      isPresented: $exporting, document: Backup(store.data), contentType: .json,
      defaultFilename: "FORM-\(Int(Date().timeIntervalSince1970))"
    ) { result in
      switch result {
      case .success: status = "Yedek dosyası kaydedildi."
      case .failure(let error): status = error.localizedDescription
      }
    }
    .fileImporter(isPresented: $importing, allowedContentTypes: [.json]) { result in
      Task { @MainActor in
        busy = true
        defer { busy = false }
        do {
          let url = try result.get()
          pending = try await Task.detached { try Backup.load(url) }.value
          confirm = true
        } catch { status = "Yedek okunamadı. Mevcut veriler korundu." }
      }
    }
    .alert("Yedek geri yüklensin mi?", isPresented: $confirm, presenting: pending) { journal in
      Button("Vazgeç", role: .cancel) { pending = nil }
      Button("Geri yükle", role: .destructive) {
        do {
          try store.restore(journal)
          status = "Yedek geri yüklendi."
        } catch { status = "Geri yükleme başarısız." }
        pending = nil
      }
    } message: { journal in
      Text(
        "\(journal.history.count) antrenman, \(journal.days.count) program günü ve \(journal.measures.count) ölçüm mevcut kayıtlarının yerini alacak. Önce güncel bir yedek oluşturman önerilir."
      )
    }
  }
}
