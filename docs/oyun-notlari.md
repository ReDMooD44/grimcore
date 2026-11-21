# Birlikte oynama notları

Oyunu oynarken bulunan eksikler. Düzelen maddenin başına `[x]` konur.

## Claude (web, giriş + eğitim + kamp)

- [x] Giriş kartlarındaki "devam için bir tuşa bas" yazısı çok küçük ve soluk.
- [x] Eğitimde zıplamanın yüksekliği tuşu basılı tutmaya bağlı ama tabela bunu
  söylemiyor; kısa basınca çift zıplamayla bile çıkıntıya çıkılamıyor.
- [x] Eğitim tabelaları küçük ve bölgenin karanlık tonu yüzünden soluk.
- [x] Ok atar (küçük koyu taş) neredeyse görünmüyor; oklar ekranın dışından
  geliyor (menzil 900 px), oyuncu nereden vurulduğunu anlamıyor.
- [x] Eğitimin sol duvarının alt kenarı havada görünüyor (zemin kadar derin değil).
- [x] Dükkânda "Satın al" ve "Sat" sekmelerinden hangisinin seçili olduğu belli
  değil (yeni menü temasında basılı düğme farklı görünmüyor).
- [x] Kampta zeminin altında yeşilimsi bir şerit görünüyor (orta arka plan
  katmanının alt dolgusu).

## Kullanıcı

- [x] Oklar küçük, biraz büyütelim.
- [x] Kampta arka plandaki evler ile kurukafalı sütun duvarı iç içe geçmiş;
  ikisinden biri kullanılsın.
- [x] Diğer bölümler ve bosslar görülemedi: animasyon, mekanik, duvar hatası
  var mı incelensin.

## Tarama (Claude, 12 kısım + 3 boss, tests/preview/section_tour.gd)

- [x] Boss sözü (üst şerit) boss arenasındaki "— Bölge —" tabelasıyla çakışıyordu;
  başlıksız sözler artık altyazı gibi altta.
- Bosslar (Mahzen Bekçisi, Boğulmuş Kral, Kül Lordu) uyanıp yürüyor, saldırı
  uyarısı görünüyor, vuruyor; kısımlarda kırık duvar ya da görünmez zemin
  görülmedi. Otomatik testler (659 kontrol) de geçiyor.

## Kullanıcı (2. tur)

- [x] Ok atar görüntüsü kötü: zeminle aynı taştan, ok yuvalı ve bronz uçlu
  yeni blok; bölgenin zemin tonunu alıyor.
- [x] Çukur diplerindeki dikenler kaldırıldı (gen_sections.py, kısımlar
  yeniden üretildi; düşmek zaten can götürüyor).
- [x] Okçular kılıçlı iskelet görselindeydi: OpenGameArt "Skeleton Archer"
  (sonild, CC0) küçültülüp takıldı.
- [x] Düşmanların saldırı öncesi turuncu oku kaldırıldı (saydam).
- [x] Hile konsoluna ışınlanma: Kamp, Eğitim, 1-1 … 3-4 düğmeleri;
  ◀/▶ 1500 px atlama ve Boss'a git.
