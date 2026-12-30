# FORM

FORM, iPhone için SwiftUI ile geliştirilmiş Türkçe bir kuvvet antrenmanı günlüğüdür. Upper A, Lower A, Upper B ve Lower B döngüsünde haftanın günlerine bağlı kalmadan antrenman yapabilirsin. Hareket adları İngilizcedir.

- Odak ve liste görünümü, kaydırmalı ağırlık ve tekrar girişi
- Hareket bazında dinlenme süreleri, kilit ekranı ve Dynamic Island için Canlı Etkinlik
- Program düzenleme, kas haritası, kişisel rekorlar ve ölçüm geçmişi
- Yerel kayıt ve Dosyalar üzerinden isteğe bağlı yedekleme

<p align="center">
  <img src="Docs/UpperA.png" width="31%" alt="Upper A antrenman seçimi">
  <img src="Docs/Set.png" width="31%" alt="Set girişi ve dinlenme sayacı">
  <img src="Docs/Harita.png" width="31%" alt="Kas haritası ve planlanan setler">
</p>

Görüntüler simülatörde örnek verilerle oluşturuldu.

## Kurulum

iOS 26 veya üzeri bir iPhone ya da simülatör ve iOS 26 SDK’sını veya daha yenisini içeren Xcode gerekir. Harici paket bağımlılığı yoktur.

1. `FORM.xcodeproj` dosyasını Xcode’da aç.
2. `FORM` şemasını ve bir iPhone simülatörünü seç.
3. ⌘R ile çalıştır.

Fiziksel cihazda çalıştırmak için proje klasöründe `Base.xcconfig` yanında `Local.xcconfig` oluştur. Aşağıdaki örnekteki uygulama kimliğini sana özgü bir değerle değiştir.

```xcconfig
FORM_APP_ID = com.example.myform
FORM_GREETING =
```

İstersen `FORM_GREETING` alanına karşılama adını yaz. Adını uygulama ayarlarından da değiştirebilirsin.

Xcode’da FORM ve FormLive hedeflerinde aynı geliştirici takımını seç. Canlı Etkinlik uzantısı uygulama kimliğine `.live` ekler. `Local.xcconfig` Git’e dahil edilmez. Mevcut bir kurulumu güncellerken aynı uygulama kimliğini ve takımı koru.

## İlk antrenman

1. İlk kurulumda geçmiş boştur. Upper A seçili gelir. Farklı bir günle başlamak için döngüde o güne dokun.
2. Antrenmana başla. Odak görünümünde kg değerine dokunup cetveli kaydır veya hassas giriş için cetvelin üstündeki sayıya dokun. Cetvel ve artı/eksi 2,5 kg adımlarla çalışır. Dambıl ağırlığını tek dambıl için gir. Tekrarı değiştirmek için sayıya dokunup cetveli kaydır. Liste görünümünde son onaylı performans hareketin altında tek satırda görünür. Odak görünümünde tarih hedefin yanında, setler Önceki sütunundadır. Değiştirdiğin değer aynı hareketin sonraki tamamlanmamış setlerine de uygulanır. Seti tamamla ile sıradaki seti kaydet. Sağdaki daire ile bir seti işaretle veya geri al. Sağ üstteki liste simgesiyle tüm hareketleri aç.
3. Aşağı okla antrenmanı küçült. Devam et ile geri dön. Dinlenme süresi bitiş zamanına göre hesaplanır. Canlı Etkinlik açıkken kilit ekranı ve Dynamic Island set ilerlemesini ve süreyi gösterir. Programda hareketi açıp Dinlenme seçeneğini değiştirebilirsin. Kilit ekranında bitiş uyarısı için Ayarlar’dan Dinlenme bitiş uyarısı’nı aç ve bildirimlere izin ver. Ses ve titreşim iPhone ayarlarına bağlıdır.
4. Oturum menüsünde Antrenmanı bitir ve ardından Bitir ve kaydet ile onayla. Yalnızca onayladığın setler sayılır. Kaydı sil devam eden oturumu iptal eder.
5. Program sekmesi şablonu düzenler. Açık antrenmandaki değişiklikler Programı güncelle seçilmedikçe geçicidir.

## Ağırlık önerisi

Son onaylı antrenmanda aynı hareketin tüm planlı setlerinde aynı pozitif ağırlıkla güncel tekrar üst sınırına ulaştığında, set sayısı da eşleşiyorsa önceki performansın yanında ↑ ile yeni ağırlık görünür. Kırmızı öneriye dokununca sadece o hareketin henüz bitmemiş setlerinin ağırlığı değişir. Aynı yerdeki Geri al, bu oturumda tamamlanmamış ve sonradan elle değiştirilmemiş setlerin önceki kilolarını geri getirir. Uygulama yeniden başlatılırsa ağırlıklar korunur, geri alma seçeneği sıfırlanır. Program sekmesinde günü ve hareketi açıp Artış adımı seçeneğinden varsayılan 2,5 kg değerini değiştirebilirsin. Dambıl için değer tek dambıl başınadır.

## Geçmişi düzeltme

Gelişim → Kişisel rekorlar her hareket için en yüksek onaylı kiloyu, o kilodaki en fazla tekrarı ve ilk başarı tarihini gösterir. Satıra dokunarak hareketin geçmişine ulaşabilirsin.

Gelişim → Antrenman geçmişi içinde hareket adı, program veya tarihle ara. Güne ve ardından harekete dokun. Set sayısını, ağırlığı veya tekrarı cetvelden seç. Geçmişteki bir seti düzenlemek diğer setleri değiştirmez. Yaptığın setlerin işaretli olduğunu kontrol et. Kaydet ile o günün kaydı güncellenir. Onaysız değerler öneri olabilir. Sadece onaylı setler istatistiklere katılır.

Döngü, kaydettiğin son antrenmandan devam eder. Başka bir günü önizlemek veya eski bir seti düzeltmek sırayı değiştirmez.

## Kayıtlar

Simülatör ve telefon ayrı yerel dosyalar kullanır. Uygulamayı silersen o cihazdaki kayıtlar kaybolabilir. Ayarlar → Yedek oluştur menüsünden Dosyalar’da Google Drive klasörünü seç. Bu işlem antrenmanları, programı, dinlenme sürelerini, ölçümleri ve notları şifresiz JSON olarak kaydeder. Cihaza özel görünüm ve bildirim tercihleri dahil değildir. Konum görünmüyorsa Google Drive uygulamasında giriş yap, Dosyalar → Göz At → … → Düzenle ile Drive’ı etkinleştir. Yüklemenin tamamlandığını Drive’da kontrol et. Her yeni antrenmanı bitirip kaydettiğinde FORM yalnızca son doğrulanmış yedeği uygulama içinde tutar. İptal edilen antrenman ve tek tek setler yeni kopya oluşturmaz.

Ayarlar → Otomatik yedekleme → Klasör veya yedek dosyası seç yolundan özel bir klasör seç. Drive klasör seçimine izin vermiyorsa önce Yedek oluştur ile Drive’a bir kopya yaz ve otomatik yedekleme için o dosyayı seç. Onaydan sonra ilk kopya hemen yazılır. Klasör seçildiğinde FORM-Guncel.json, dosya seçildiğinde o dosya güncellenir. Konumu değiştirmek eski hedefe bekleyen aktarımları durdurur. Yazma başarısız olursa FORM en son bekleyen yedeği saklar, yeniden açıldığında dener. Seçili konuma yazılmış olması Drive sunucusuna yüklendiğini doğrulamaz.

Ayarlar → Yedekten geri yükle seçeneği geçerli bir FORM yedeğini onayından sonra mevcut kayıtların yerine koyar. Önce cihazındaki güncel verileri ayrı bir dosyaya kaydet. Açık antrenman varken geri yükleme kapalıdır.

Antrenman sonu özetinde rekor en yüksek ağırlığa, eşit ağırlıkta en yüksek tekrara göre belirlenir. İlk kayıt karşılaştırma noktasıdır. Gelişim önceki antrenmanla aynı kiloda, aynı sayıda eksiksiz setteki toplam tekrar farkıdır. Tekrar hedefi en az tekrar yapılan son sete bir tekrar ekler.

## Test

⌘U ile arayüz testleri çalışır. Arayüz testleri sentetik verilerle ayrı geçici dosyalarda çalışır. Test sırasında uygulamanın kapatılıp yeniden açılması beklenir. Testten sonra normal kullanım için ⌘R ile aç.

Antrenman mantığının kontrollerini proje dizininde çalıştırmak için

```sh
swiftc Source/Training.swift Tests/main.swift -o "$TMPDIR/form-tests" && "$TMPDIR/form-tests"
```
