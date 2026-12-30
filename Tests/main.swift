import Foundation

var j = Journal.testFixture()
var passed = 0
func verify(_ b: Bool, _ label: String) {
  precondition(b, label)
  passed += 1
  print("✓", label)
}
verify(Journal().history.isEmpty && Journal().next == 0, "Yeni kurulum boş başlar")
verify(j.days.map(\.total) == [17, 18, 18, 18], "Dört gün, 71 set")
verify(j.history.map(\.completed) == [17, 12], "Boş setler hariç")
verify(j.previous("Pec Deck Fly")?.block.logged.first?.kg == 40, "En son onaylı yük")
verify(j.fresh(j.days[0].lifts[1]).sets.first?.kg == 40, "Farklı program gününden son kayıt")
j.begin(j.days[0])
let old = j.active!.id
j.begin(j.days[1])
verify(j.active?.id == old, "Tek oturum")
j.finish()
verify(j.history.count == 2 && j.active?.completed == 0, "Onaylanmayan setler geçmişe girmez")
var run = j.active!
run.blocks[0].sets[0].done = true
run.until = Date().addingTimeInterval(120)
for l in j.days[1].lifts[4...5] { run.blocks.append(j.fresh(l)) }
verify(run.planned == 23 && j.days[0].total == 17, "Geçici kol grubu")
var a = j.history[0].blocks[0]
var b = a
verify(b.comparable(to: a), "Aynı ağırlık ve set")
b.sets[1].kg = 32.5
verify(!b.comparable(to: a), "Karışık yük kıyaslanmaz")
b = a
b.sets[1].done = false
verify(!b.comparable(to: a), "Eksik set kıyaslanmaz")
j.active = run
let file = Archive(
  url: FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString))
defer { try? FileManager.default.removeItem(at: file.url) }
try file.write(j)
j = try file.read()
verify(j.active?.completed == 1 && j.active?.until == run.until, "Oturum ve sayaç kurtarma")
j.finish()
verify(
  j.active == nil && j.next == 1 && j.history.last?.completed == 1,
  "Sadece tamamlanan setler ve döngü")
j.days[0].lifts.removeAll()
verify(j.history.last?.blocks.count == 8, "Geçmiş programdan bağımsız")

verify(a.bulk("8/7/7", kg: 32.5)?.count == 3, "Toplu giriş")
verify(a.bulk("8//7", kg: 30) == nil && a.bulk("8/0/7", kg: 30) == nil, "Boş ve sıfır tekrar reddi")
var plan = Journal.testFixture()
plan.active = run
plan.applyPlan()
verify(
  plan.days[0].total == 23 && plan.days[0].lifts.last?.optional == true,
  "Kalıcı değişiklik ve opsiyonel koruma")

var sample = Journal.testFixture()
let weekEnd = sample.history[1].start.addingTimeInterval(3600)
verify(
  sample.weeklySummary(at: weekEnd) == "Bu hafta 2 gün antrenman yaptın. Toplam 29 set.",
  "Haftalık gerçek setler")
sample.history.append(sample.history[1])
verify(
  sample.weeklySummary(at: weekEnd) == "Bu hafta 2 gün antrenman yaptın. Toplam 41 set.",
  "Aynı gün iki kayıt")
let newMonday = Calendar.current.date(byAdding: .day, value: 4, to: weekEnd)!
verify(
  sample.weeklySummary(at: newMonday).contains("Son antrenmanın Upper B"), "Pazartesi sıfırlama")
sample.begin(sample.days[0])
verify(sample.weeklySummary(at: weekEnd).contains("0 / 17"), "Aktif oturumda kısa bilgi")
var edits = sample.active!.blocks[0]
edits.edit(\.kg, at: 0, to: 60)
edits.edit(\.reps, at: 0, to: 10)
verify(edits.sets.allSatisfy { $0.kg == 60 && $0.reps == 10 && !$0.done }, "Kalan setlere aktarım")
edits.sets[2].done = true
edits.edit(\.kg, at: 1, to: 65)
verify(edits.sets.map(\.kg) == [60, 65, 60], "Önceki ve tamamlanmış seti koru")
edits.edit(\.reps, at: 0, to: 8)
verify(
  edits.sets.map(\.reps) == [8, 8, 10] && edits.sets[1].kg == 65,
  "Tekrar değişikliği ağırlığı korur")
var lower = Journal.testFixture()
lower.begin(lower.days[1])
lower.active!.blocks[0].edit(\.kg, at: 0, to: 70)
lower.active!.blocks[0].edit(\.reps, at: 0, to: 10)
lower.active!.mark("Lying Leg Curl", 0, rest: 0)
lower.finish()
let lowerID = lower.history.last!.id
let hack = lower.history.last!.blocks[0]
verify(lower.days[lower.next].id == "Upper B" && hack.logged.isEmpty, "Lower A sonrası Upper B")
verify(
  !lower.correct(session: lowerID, lift: hack.id, sets: [Entry(kg: -1, reps: 10)]),
  "Geçersiz düzeltme reddi")
verify(
  lower.correct(
    session: lowerID, lift: hack.id,
    sets: hack.sets.map { Entry(kg: $0.kg, reps: $0.reps, done: true) }), "Onaysız setleri güncelle"
)
try file.write(lower)
let restored = try file.read()
verify(
  restored.next == 2 && restored.history.last?.completed == 4
    && restored.previous(hack.id)?.block.logged.first?.kg == 70,
  "Düzeltme kalıcı ve döngü sabit")
var recent = Journal.testFixture()
recent.begin(recent.days[0])
recent.active!.mark("Incline Dumbbell Press", 0, rest: 0)
recent.finish()
verify(
  recent.previous("Pec Deck Fly")?.date == recent.history[1].start,
  "İşaretsiz hareket son performansı değiştirmez")
verify(
  recent.fresh(recent.days[0].lifts[1]).sets.allSatisfy { !$0.done },
  "Önceki değerler yeni sette onaysız")
var fly = Day.cycle[0].lifts[1]
var lastFly = Block(
  lift: fly, sets: Array(repeating: Entry(kg: 50, reps: 12, done: true), count: 3))
verify(fly.suggestedWeight(after: lastFly) == 52.5, "Üst sınırda ağırlık önerisi")
fly.increment = 5
verify(fly.suggestedWeight(after: lastFly) == 55, "Ekipmana özel adım")
lastFly.sets[2].reps = 11
verify(fly.suggestedWeight(after: lastFly) == nil, "Tekrar eksikse önerme")
lastFly.sets[2] = Entry(kg: 50, reps: 12)
verify(fly.suggestedWeight(after: lastFly) == nil, "Onaysız seti sayma")
lastFly.sets[2] = Entry(kg: 45, reps: 12, done: true)
verify(fly.suggestedWeight(after: lastFly) == nil, "Karma ağırlıkta önerme")
lastFly.sets.removeLast()
verify(fly.suggestedWeight(after: lastFly) == nil, "Eksik sette önerme")
var suggested = Block(
  lift: fly,
  sets: [Entry(kg: 45, reps: 10, done: true), Entry(kg: 50, reps: 11), Entry(kg: 47.5, reps: 9)])
let beforeSuggestion = suggested.sets
suggested.applySuggestion(52.5)
verify(
  suggested.sets.map(\.kg) == [45, 52.5, 52.5] && suggested.sets.map(\.reps) == [10, 11, 9],
  "Öneri yalnız kalan kiloları değiştirir")
suggested.undoSuggestion()
verify(suggested.sets == beforeSuggestion, "Farklı ağırlıkları geri yükle")
suggested.applySuggestion(52.5)
suggested.sets[1].done = true
suggested.undoSuggestion()
verify(suggested.sets.map(\.kg) == [45, 52.5, 47.5], "Geri al tamamlanan sete dokunmaz")
suggested.sets[1].done = false
suggested.applySuggestion(55)
suggested.edit(\.kg, at: 2, to: 42.5)
suggested.undoSuggestion()
verify(suggested.sets.map(\.kg) == [45, 52.5, 42.5], "Geri al elle değişen kiloyu korur")
var extra = Journal.testFixture()
extra.days[0].lifts[0].restSeconds = 180
extra.begin(extra.days[0])
var current = extra.active!
var past = current.blocks[1]
past.sets = [12, 10, 8].map { Entry(kg: 40, reps: $0, done: true) }
verify(current.blocks[1].repTarget(after: past) == "3. set → 9", "12/10/8 için tek tekrar hedefi")
current.blocks[0].edit(\.reps, at: 0, to: 8)
current.mark(current.blocks[0].id, 0, rest: 120)
verify(abs(current.until!.timeIntervalSinceNow - 180) < 2, "Hareket süresi öncelikli")
verify(current.upcoming?.contains("2. set · 20 kg") == true, "Sıradaki set")
verify(current.blocks[0].record(in: extra.history)?.reps == 8, "Aynı kiloda tekrar rekoru")
verify(current.blocks[0].record(in: []) == nil, "İlk set rekor sayılmaz")
for i in 1...2 { current.mark(current.blocks[0].id, i, rest: 120) }
verify(current.blocks[0].gain(in: extra.history) == 3, "Özet toplam tekrar artışı")
verify(current.upcoming?.contains("Pec Deck Fly · 1. set · 40 kg") == true, "Sıradaki hareket")
current.mark(current.blocks[1].id, 0, rest: 90)
verify(abs(current.until!.timeIntervalSinceNow - 90) < 2, "Varsayılan dinlenme")
extra.active = current
let backup = try JSONEncoder().encode(extra)
let imported = try Journal.decodeBackup(backup)
verify(
  imported.active?.completed == 4 && imported.days[0].lifts[0].restSeconds == 180
    && imported.history.count == 2, "Yedek geri yükleme")
extra.days = []
let invalid = try JSONEncoder().encode(extra)
verify(
  (try? Journal.decodeBackup(invalid)) == nil && (try? Journal.decodeBackup(Data())) == nil,
  "Geçersiz yedeği reddet")
var book = Journal.testFixture()
let bestFly = book.personalBests.first { $0.id == "Pec Deck Fly" }
verify(bestFly?.entry.kg == 45 && bestFly?.entry.reps == 12, "En ağır sette en iyi tekrar")
verify(!book.personalBests.contains { $0.id == "Seated Cable Row" }, "Kayıtsız hareketi atla")
book.history[1].blocks[1].sets[0] = Entry(kg: 90, reps: 1)
verify(
  book.personalBests.first { $0.id == "Pec Deck Fly" }?.entry.kg == 45, "Onaysız kilo rekor değil")
book.history[1].blocks[1].sets[0] = Entry(kg: 45, reps: 13, done: true)
verify(
  book.personalBests.first { $0.id == "Pec Deck Fly" }?.date == book.history[1].start,
  "Düzeltilen set rekoru günceller")
print("Toplam", passed)
