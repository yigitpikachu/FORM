import XCTest

final class WorkoutTests: XCTestCase {
  @MainActor func testWeightSuggestion() {
    continueAfterFailure = false
    let app = XCUIApplication()
    app.launchEnvironment["FORM_TEST_ID"] = UUID().uuidString
    app.launch()
    app.buttons["Upper A"].tap()
    app.buttons["Upper A ile başla"].tap()
    if app.buttons["Odak"].exists { app.buttons["Odak"].tap() }
    XCTAssertFalse(app.buttons["suggestion"].exists)
    app.buttons["Tekrar, set 1"].tap()
    for _ in 0..<3 { app.buttons["kg-plus"].tap() }
    app.buttons["Uygula"].tap()
    for _ in 0..<3 { app.buttons["confirm-next"].tap() }
    app.buttons["Oturum"].tap()
    app.buttons["Antrenmanı bitir"].tap()
    app.buttons["Bitir ve kaydet"].tap()
    XCTAssertTrue(app.buttons["close-report"].waitForExistence(timeout: 5))
    XCTAssertTrue(app.staticTexts["backup-status"].waitForExistence(timeout: 3))
    capture("Ozet")
    app.buttons["close-report"].tap()
    app.buttons["Upper A"].tap()
    app.buttons["Upper A ile başla"].tap()
    let tip = app.buttons["suggestion"]
    XCTAssertTrue(tip.waitForExistence(timeout: 5))
    XCTAssertEqual(tip.label, "Önerilen ağırlık 22,5 kg")
    capture("Oneri")
    app.buttons["confirm-next"].tap()
    tip.tap()
    XCTAssertEqual(app.buttons["Ağırlık, set 1"].value as? String, "20 kg")
    XCTAssertEqual(app.buttons["Ağırlık, set 2"].value as? String, "22,5 kg")
    XCTAssertEqual(app.buttons["Ağırlık, set 3"].value as? String, "22,5 kg")
    capture("Uygulandi")
    app.buttons["Liste"].tap()
    XCTAssertTrue(tip.waitForExistence(timeout: 5))
    tip.tap()
    XCTAssertEqual(app.buttons["Ağırlık, set 2"].value as? String, "20 kg")
    capture("OneriListe")
    tip.tap()
    XCTAssertEqual(app.buttons["Ağırlık, set 3"].value as? String, "22,5 kg")
    app.buttons["Odak"].tap()
    app.buttons["Oturum"].tap()
    app.buttons["Kaydı sil"].tap()
    app.buttons["Oturumu sil"].tap()
  }
  @MainActor func testResumeWorkout() {
    continueAfterFailure = false
    let app = XCUIApplication()
    app.launchEnvironment["FORM_TEST_ID"] = UUID().uuidString
    app.launch()
    let upper = app.buttons["Upper A"]
    XCTAssertTrue(upper.waitForExistence(timeout: 10))
    XCTAssertEqual(app.staticTexts["next-workout"].label, "Sıradaki antrenman · Lower B")
    upper.tap()
    XCTAssertEqual(app.staticTexts["next-workout"].label, "Sıradaki antrenman · Lower B")
    XCTAssertFalse(app.buttons["Antrenman seç"].exists)
    XCTAssertTrue(upper.isSelected)
    capture("Upper A")
    app.buttons["muscle-map"].tap()
    XCTAssertTrue(app.buttons["Kapat"].waitForExistence(timeout: 4))
    capture("Harita")
    app.buttons["Kapat"].tap()
    app.buttons["Upper A ile başla"].tap()
    if app.buttons["Odak"].exists { app.buttons["Odak"].tap() }
    let done = app.buttons["confirm-next"]
    XCTAssertTrue(done.waitForExistence(timeout: 5))
    done.tap()
    XCTAssertTrue(app.staticTexts["1 / 17 set"].waitForExistence(timeout: 5))
    XCTAssertTrue(app.buttons["+15"].exists)
    capture("Set")
    app.buttons["Ağırlık, set 2"].tap()
    app.buttons["kg-plus"].tap()
    capture("Agirlik")
    let scale = app.scrollViews["weight-scale"]
    XCTAssertTrue(scale.waitForExistence(timeout: 3))
    scale.swipeLeft(velocity: .slow)
    XCTAssertNotEqual(app.buttons["weight-value"].label, "22,5 kg")
    capture("Kaydir")
    XCTAssertFalse(app.buttons["Elle gir"].exists)
    app.buttons["weight-value"].tap()
    XCTAssertTrue(app.textFields.firstMatch.waitForExistence(timeout: 4))
    app.buttons["Cetvel"].tap()
    app.buttons["Uygula"].tap()
    app.buttons["Liste"].tap()
    XCTAssertTrue(app.buttons["Odak"].waitForExistence(timeout: 4))
    XCTAssertTrue(app.buttons["Geri al"].firstMatch.waitForExistence(timeout: 4))
    XCTAssertTrue(app.buttons["+15"].exists)
    XCTAssertFalse(app.tabBars.firstMatch.exists)
    XCTAssertFalse(app.staticTexts["Hoş geldin"].exists)
    XCTAssertTrue(app.staticTexts["last-performance"].exists)
    capture("Liste")
    app.swipeUp()
    capture("ListeAlt")
    app.swipeDown()
    app.buttons["Odak"].tap()
    XCTAssertTrue(app.buttons["confirm-next"].waitForExistence(timeout: 4))
    app.terminate()
    app.launch()
    XCTAssertTrue(app.buttons["Devam et"].waitForExistence(timeout: 6))
    XCTAssertFalse(app.staticTexts["Hoş geldin"].exists)
    capture("Devam")
    app.buttons["Devam et"].tap()
    XCTAssertTrue(app.staticTexts["1 / 17 set"].waitForExistence(timeout: 5))
    XCTAssertTrue(app.buttons["+15"].exists)
    app.buttons["Oturum"].tap()
    app.buttons["Antrenmanı bitir"].tap()
    app.buttons["Bitir ve kaydet"].tap()
    XCTAssertTrue(app.buttons["close-report"].waitForExistence(timeout: 5))
    XCTAssertTrue(app.staticTexts["backup-status"].waitForExistence(timeout: 3))
    capture("Ozet")
    app.buttons["close-report"].tap()
    XCTAssertTrue(app.buttons["Antrenmana başla"].waitForExistence(timeout: 5))
    XCTAssertTrue(app.buttons["Lower A"].isSelected)
    XCTAssertEqual(app.staticTexts["next-workout"].label, "Sıradaki antrenman · Lower A")
    XCTAssertTrue(
      app.staticTexts["Bu hafta 1 gün antrenman yaptın. Toplam 1 set."].waitForExistence(timeout: 3)
    )
    capture("Lower A")
    app.tabBars.buttons["Gelişim"].tap()
    app.buttons["Antrenman geçmişi"].tap()
    let day = app.buttons["history-day"].firstMatch
    XCTAssertTrue(day.waitForExistence(timeout: 5))
    capture("Gunler")
    day.tap()
    let fly = app.buttons["edit-Pec Deck Fly"].firstMatch
    XCTAssertTrue(fly.waitForExistence(timeout: 5))
    capture("Gecmis")
    fly.tap()
    app.buttons["Set 1 kg"].tap()
    app.buttons["kg-plus"].tap()
    app.buttons["Uygula"].tap()
    app.buttons["Set 1 tekrar"].tap()
    app.buttons["kg-plus"].tap()
    capture("Tekrar")
    app.buttons["Uygula"].tap()
    app.buttons["history-count"].tap()
    app.buttons["kg-plus"].tap()
    app.buttons["Uygula"].tap()
    XCTAssertTrue(app.buttons["Set 4 kg"].exists)
    app.buttons["Set 1 tamamlandı"].tap()
    capture("Duzelt")
    app.buttons["Kaydet"].tap()
    app.tabBars.buttons["Bugün"].tap()
    XCTAssertTrue(
      app.staticTexts["Bu hafta 1 gün antrenman yaptın. Toplam 2 set."].waitForExistence(timeout: 5)
    )
    XCTAssertTrue(app.buttons["Lower A"].isSelected)
  }
  @MainActor func testRecords() {
    let app = XCUIApplication()
    app.launchEnvironment["FORM_TEST_ID"] = UUID().uuidString
    app.launch()
    app.tabBars.buttons["Gelişim"].tap()
    app.buttons["Kişisel rekorlar"].tap()
    let fly = app.buttons.containing(NSPredicate(format: "label CONTAINS %@", "Pec Deck Fly"))
      .firstMatch
    XCTAssertTrue(fly.waitForExistence(timeout: 5))
    capture("Rekorlar")
    fly.tap()
    XCTAssertTrue(app.navigationBars["Tüm geçmiş"].waitForExistence(timeout: 5))
  }
  @MainActor func testSettings() {
    let app = XCUIApplication()
    app.launchEnvironment["FORM_TEST_ID"] = UUID().uuidString
    app.launch()
    app.buttons["Ayarlar"].tap()
    XCTAssertTrue(app.buttons["Yedek oluştur"].waitForExistence(timeout: 5))
    XCTAssertTrue(app.buttons["Yedekten geri yükle"].exists)
    capture("Ayarlar")
    app.buttons["Otomatik yedekleme"].tap()
    XCTAssertTrue(app.buttons["Klasör veya yedek dosyası seç"].waitForExistence(timeout: 4))
    capture("Yedek")
  }
  @MainActor func testDiscardWorkout() {
    continueAfterFailure = false
    let app = XCUIApplication()
    app.launchEnvironment["FORM_TEST_ID"] = UUID().uuidString
    app.launch()
    let start = app.buttons["Antrenmana başla"]
    XCTAssertTrue(start.waitForExistence(timeout: 8))
    start.tap()
    XCTAssertTrue(app.buttons["Oturum"].waitForExistence(timeout: 5))
    app.buttons["Oturum"].tap()
    app.buttons["Kaydı sil"].tap()
    app.buttons["Oturumu sil"].tap()
    XCTAssertTrue(start.waitForExistence(timeout: 5))
    XCTAssertTrue(app.buttons["Lower B"].isSelected)
    XCTAssertFalse(app.buttons["Devam et"].exists)
  }

  @MainActor private func capture(_ name: String) {
    let image = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
    image.name = name
    image.lifetime = .keepAlways
    add(image)
  }
}
