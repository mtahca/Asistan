# Asistan 0.9.17

macOS menü çubuğunda çalışan yapay zekâ telefon asistanı. iPhone–Mac arama aktarımıyla gelen Telefon/FaceTime ve WhatsApp masaüstü sesli aramalarını karşılar, arayanla Türkçe konuşur ve görüşme notu çıkarır. Görüşmeyi canlı metinden izleyebilir, asistana not gönderebilir, görüşmeyi devralabilir veya sonlandırabilirsiniz. Asistan Canlı 0.6.0 ile iPhone ve Apple Watch üzerinden de yanıt verebilir, talimat gönderebilir veya görüşmeyi sonlandırabilirsiniz. Görüşmeyi devralmak için Mac’i kullanın.

0.8, eski Alpha (kökteki ilk uygulama) ile Beta 0.7.3'ü tek uygulamada birleştirir. Temeli Beta 0.7.3'tür; Alpha kaynakları depodan kaldırıldı.

## 0.8.1: Arama uygulamalarının ses seçimi otomatik

Bir arama uygulaması (özellikle macOS Telefon) mikrofon olarak Asistan Sanal Mikrofon dışında bir aygıt kullanırsa asistanın sesi arayana gitmez. 0.8.1 bunu her görüşmede kendisi çözer:

1. **Menüden seçim:** Arama bağlanınca Asistan, aramanın geldiği uygulamanın (Telefon, FaceTime, WhatsApp) menüsünde mikrofonu **Asistan Sanal Mikrofon** yapar. Hoparlör yanlışlıkla bir Asistan sanal aygıtındaysa gerçek hoparlöre alır. Uygulama arka plandaysa menüsünü okumak için kısa süre öne getirilir. Seçim, uygulama hazır olana kadar 6 kez yeniden denenir.
2. **Doğrulama:** macOS'un ses sisteminden Asistan Sanal Mikrofon'u gerçekten hangi işlemin kullandığına bakılır.
3. **Yedek:** Üçüncü denemede hâlâ doğrulanmadıysa sistem mikrofonu görüşme süresince **Asistan Sanal Mikrofon** yapılır ("Sistem ayarını kullan" seçili uygulamalar için). Görüşme bitince, uygulama kapanınca veya bir sonraki açılışta eski mikrofon geri gelir. **Ses ayarları…** penceresinden kapatılabilir.
4. **Uyarı:** Hiçbiri sonuç vermezse canlı metne, bildirimlere ve iPhone'a açık bir uyarı düşer; Devral ile görüşmeyi alabilirsiniz.

**Ses ayarları… → Uygulamaları denetle ve düzelt** düğmesi, arama yokken açık olan Telefon, FaceTime ve WhatsApp'ı denetleyip düzeltir ve her birinin mikrofon/hoparlör durumunu gösterir. **Diğer seçenekler → Tanı bilgilerini kaydet** artık bu uygulamaların menü yapısını ve Asistan Sanal Mikrofon'u kullanan işlemleri de kaydeder.

## 0.8'de neler değişti

- **Tek uygulama:** Uygulamanın adı **Asistan**, kimliği `com.mtahca.asistan`. Ayrı Alpha/Beta seçimi kalmadı.
- **Otomatik taşıma:** İlk açılışta Beta'nın veri klasörü (`~/Documents/Codex/Asistan Beta Data`) `~/Documents/Asistan Data` klasörüne taşınır. Ayarlar, API anahtarları, notlar, kişiselleştirme ve Python ortamı korunur. Beta'nın tercihleri de bir kez aktarılır: mobil eşleştirme kodu, otomatik cevaplama, Odak, duraklatma ve Devral mikrofonu. Beta açıksa taşıma yapılmaz; Beta'dan çıkıp Asistan'ı yeniden açın.
- **Asistan Mobile:** Port yeniden **47821** oldu; Mobile'ın Bonjour listesi de elle IP alanı da çalışır. **iPhone ve Odak…** penceresi Mac'in yerel IP adresini gösterir. Bonjour adı artık `— Asistan` ile bitiyor; telefonda Mac'i listeden bir kez yeniden seçin. Eşleştirme kodu aynı kalır.
- **Canlı görüşme penceresi:** Metni yukarı kaydırıp okurken yeni satırlar pencereyi aşağı atlatmaz. **Kopyala** düğmesi tüm metni panoya alır. **Hazır notlar** menüsünden sık kullanılan bir talimat yazı alanına eklenir ve Enter ile gönderilir.
- **Menü çubuğu:** Simge durumu gösterir (hazır, görüşmede, duraklatıldı, dikkat gerekiyor). Görüşme sürerken yanında süre görünür. **Son görüşmeler** alt menüsü son sekiz notu tarih ve arayan adıyla listeler.
- **Simge:** Uygulama simgesi olarak `app/AppIcon.iconset` kullanılır.

## Kaynaktan derleme

Gereksinimler: Apple Silicon Mac, macOS 14.2 veya üzeri, Xcode Command Line Tools. Loopback gerekmez; ses sürücüsü uygulamayla gelir. API kullanımı, Python/paket kurulumu ve ilk model indirmeleri internet gerektirir.

```sh
git clone https://github.com/mtahca/Asistan.git
cd Asistan
bash make_cert.sh   # bir kez; sabit imza sayesinde izinler yeniden derlemede korunur
bash build.sh
```

Oluşan **Asistan.app** dosyasını **Uygulamalar** klasörüne taşıyıp açın. Başka bir Mac'e taşımak için `bash paketle.sh` bir kurulum ZIP'i üretir; adımlar [DIGER_MAC_KURULUM.md](DIGER_MAC_KURULUM.md) içindedir. `AsistanLocal` imzalama kimliği varsa derleme onu kullanır; yoksa geçici (ad hoc) imza kullanılır. `paketle.sh`, Keychain'de Developer ID Application sertifikası varsa uygulamayı onunla imzalar ve `ASISTAN_NOTARY_PROFILE` verilirse Apple'a notarize ettirir (adımlar DIGER_MAC_KURULUM.md içinde); sertifika yoksa uygulama notarize edilmez. Hazır uygulama, ZIP paketi, Python ortamı ve model dosyaları bu depoda bulunmaz.

### Beta'dan 0.8'e geçiş

1. Asistan Beta'dan ve varsa eski Asistan'dan (Alpha) çıkın.
2. Yeni **Asistan.app**'i Uygulamalar'a koyup açın. Veri ve tercihler otomatik taşınır.
3. **Kurulum ve izinleri kontrol et…** ekranında erişilebilirlik ve mikrofon izinlerini doğrulayın. Uygulama kimliği değiştiği için macOS izinleri yeniden isteyebilir. Erişilebilirlik listesindeki eski **Asistan Beta** kaydını kaldırabilirsiniz.
4. Mobil bağlantı açıksa Asistan Mobile'da Mac'i listeden yeniden seçin.
5. Uygulamalar'daki eski **Asistan Beta.app**'i çalıştığını doğruladıktan sonra silebilirsiniz.

## İlk kurulum

Hazır paketin macOS gereksinimi derlendiği sisteme bağlıdır. 0.9.17 (54) için hazırlanan aktarım paketi Apple Silicon ve macOS 27.3 veya üzerini gerektirir.

1. Asistan açıksa menü çubuğundan çıkın. ZIP’i açıp Asistan.app’i Uygulamalar klasörüne taşıyın. Önceki sürüm varsa değiştirebilirsiniz. Uygulamayı oradan açın.
2. Menü çubuğundaki telefon simgesinden Ayarlar’ı açın. Durum ekranında “Asistan hazır” görüyorsanız mevcut kurulumunuzu kullanabilirsiniz. İlk kurulumda sol alttaki Kurulum bölümüne gidin. “Ortamı kur” düğmesine basıp kurulum günlüğünde işlemin bitmesini bekleyin. Gemini Live için yerel ses modelleri gerekmez.
3. Modeller → Görüşme ve ses bölümünden modellerinizi seçin. API anahtarları sekmesine seçili sağlayıcıların anahtarlarını girip “Kaydet ve uygula”ya basın. Gemini 4 Live ve Gemini Live 1 için Google Gemini anahtarı gerekir. GPT-Live yedeğini açarsanız OpenAI anahtarı da gerekir.
4. Ses aygıtları bölümünden gerekiyorsa ses sürücüsünü kurun. Durum → İzinleri iste ile mikrofon ve erişilebilirlik izinlerini tamamlayın. İstenirse sistem sesi kaydetme izni verin. Rehber isteğe bağlıdır.
5. Durum bölümünde “Asistan’ı başlat”a basın ve “Asistan hazır” yazısını kontrol edin. “Bağlantıyı sına” küçük bir API ücreti oluşturabilir. iPhone kullanıyorsanız iPhone ve Odak ekranındaki yeni QR koduyla eşleştirin.
6. Deneme aramasından önce diğer Mac’te Asistan’ı kapatın. İlk denemede “Bana sor” modunu kullanın.

Başka bir Mac'e kurulum: [DIGER_MAC_KURULUM.md](DIGER_MAC_KURULUM.md).

## Ses hattı

Loopback veya BlackHole gerekmez. Asistan iki parçalı kendi ses hattını kurar ([Asistan-Audio-Driver](https://github.com/mtahca/Asistan-Audio-Driver)):

| Aygıt | Ne yapar |
|---|---|
| Asistan Sanal Çıkış | Asistan'ın sesi buraya çalınır (sürücü, yalnızca çıkış). |
| Asistan Sanal Mikrofon | Asistan Sanal Çıkış'a çalınan sesi arama uygulamasına mikrofon olarak verir (sürücü, yalnızca giriş). |
| Asistan Dinleme | Asistan açıkken oluşturulur; Core Audio ses yakalamasıyla Asistan'ın kendi sesi hariç sistem sesini dinler. Görüşme sırasında arayanın sesi hoparlörden ayrıca çalmaz. |

Sürücü **Ses ayarları… → Ses sürücüsünü kur** ile `/Library/Audio/Plug-Ins/HAL` klasörüne kurulur; yönetici parolası istenir. **Asistan Dinleme** için macOS 14.2 ve **Gizlilik ve Güvenlik → Sistem sesi kaydetme** izni gerekir; izin verildikten sonra Mac'i yeniden başlatmak gerekebilir. Loopback'te aynı adlı **Asistan Dinleme** aygıtı varsa kapatın.

Telefon **Audio**, FaceTime **Video** ve WhatsApp **Call** menüsünde mikrofon **Asistan Sanal Mikrofon**, hoparlör fiziksel hoparlör veya kulaklık olmalı. Ayrıntılar: [WHATSAPP_COZUM.md](WHATSAPP_COZUM.md).

Asistan sistemin ses aygıtlarını değiştirmez; tek istisna, arama uygulamasının mikrofonu doğrulanamadığında devreye giren ve görüşme bitince geri alınan sistem mikrofonu yedeğidir (Ses ayarlarından kapatılabilir). Asistan kapalıyken sanal mikrofon hattından sizin sesiniz gitmez. Bilgisayardan kendiniz konuşacaksanız arama uygulamasında fiziksel mikrofonu seçin. **Devral** fiziksel mikrofonunuzu aynı hatta aktarır.

## Kullanım

Gelen sesli aramada **Asistan ile Cevapla** düğmesine basın. İsterseniz otomatik cevaplamayı, yalnızca Odak açıkken otomatik cevaplamayı veya arama karşılamayı duraklatmayı açabilirsiniz. Görüşme penceresinde süre ve canlı metin görünür. Buradan en fazla 1000 karakterlik not gönderebilir, **Devral** veya **Sonlandır** düğmelerini kullanabilirsiniz. Görüntülü aramalar kapsam dışıdır. Asistan, arama bağlantısı doğrulandıktan sonra konuşmaya başlar.

**Kişiselleştirme…** penceresinde genel talimatı, yalnızca bugüne ait notu, karşılama metnini ve `Ekrandaki ad=Hitap` eşleşmelerini düzenleyebilirsiniz (örneğin `Ayşe=Ayşe Hanım`). Ekrandaki isim kimlik doğrulaması değildir. İsim veya numara yoksa arayan **Bilinmiyor** gösterilir; bu durumda bildirimin yapısı `~/Documents/Asistan Data/son_arama_tani.txt` dosyasına kaydedilir ve tespit kuralları bu dosyayla düzeltilebilir.

## Modeller

- **Performans** sekmesinde son 100 görüşme için ilk karşılama gecikmesini, hataları ve canlı ses maliyeti tahminlerini görebilirsiniz. Kore, Marin ve EMA örnekleri kurgu bir sipariş düzeltmesine verilen yanıtlardır. Dinlemek için API gerekmez.
- **Yedek bağlantı** ayarı açıksa Gemini ilk bağlantıyı kuramadığında görüşme OpenAI üzerinden başlatılır. Başlamış görüşmede sağlayıcı değişmez. İki sağlayıcı ayrı ücretlendirir.
- **Özet kontrolü** açıksa özet sağlayıcısının ikinci modeli döküm ile özeti karşılaştırır. İlk özet ve düzeltme önerileri ayrı tutulur. İkinci istek ek ücret doğurabilir.
- **Gemini Live** yeni kurulumlarda Gemini 4 Live ve Kore sesini kullanır. Kayıtlı Gemini 3.8 Live tercihi korunur. Görüşme sesi Google’a gider.
- **Yerel ses** için Whisper Turbo veya Apple Dikte ile sesi Mac’te yazıya çevirebilirsiniz. Deepgram veya deneysel Gemini Transcribe Live 1 seçerseniz ses buluta gider. Metin modeli yanıtı üretir, EMA Lightning Mac’te seslendirir.
- **GPT-Live 1.2:** Ses OpenAI'ye gönderilir; gelen ses aynı ses hattında çalınır. Arka plan ve özet modeli ayrı seçilebilir.
- **Görüşme ve özet** için Gemini 3.5 Flash-Lite, Claude Haiku 5.5, Sonnet 5.5, GPT-6 Luna ve GPT-6.2 Sol seçilebilir. Özette ayrıca Gemini 4 Hydrogen bulunur. [Hız denemesi ve Google AI Pro kredisi](MODEL_ONERILERI.md#metin-modelleri)
- **GPT-Live sesi:** 38 yerleşik ses arasından seçim yapabilirsiniz. Varsayılan ses Marin.

Seçenekler: [MODEL_ONERILERI.md](MODEL_ONERILERI.md).

## Asistan Mobile ve Odak

**iPhone ve Odak…** ekranından mobil bağlantıyı açın. Mac ve iPhone aynı yerel ağda olmalı; istenirse Yerel Ağ iznini verin. Asistan Mobile'da **QR kodu tara** ile penceredeki kodu okutun (iPhone Kamera da olur).

QR kodu rastgele 256 bitlik bir anahtar taşır; bağlantı bu anahtarla TLS-PSK ile şifrelenir (port **47821**, `_asistan-canli._tcp`). Bonjour türü `app/Info.plist`'teki `NSBonjourServices` listesinde olmalıdır; yoksa macOS yayını reddeder (NoAuth) ve CI bunu yakalar. Ortak protokol `app/MobileProtocol.swift` dosyasındadır ve Asistan Mobile'daki kopyasıyla birebir aynıdır; CI farkı yakalar. Telefondan gelen aramayı cevaplayabilir, not gönderebilir, canlı metni izleyebilir ve görüşmeyi sonlandırabilirsiniz. Ham ses telefona aktarılmaz.

**Odak açıkken gelen aramaları otomatik cevapla** isteğe bağlıdır. Genel otomatik cevaplama ayarını değiştirmez. macOS'un Odak durumu belgelenmemiş yerel bir dosyadan okunur; okunamıyorsa Tam Disk Erişimi gerekebilir. Odak durumu okunamazsa otomatik cevap başlatılmaz.

## Veriler

Özel veriler `~/Documents/Asistan Data` içindedir: `.env` (API anahtarları), notlar (`notlar/`), dökümler, özet işleri, kişiselleştirme, günlük ve Python ortamı. Bunların hiçbiri Git deposuna girmez. Ham ses kaydı varsayılan olarak kapalıdır.

## Doğrulama

```sh
bash test.sh
```

Testler kurulu Python ortamını kullanır (`~/Documents/Asistan Data/.venv`). Başka bir ortam için `ASISTAN_PYTHON` değişkenine Python çalıştırıcısının tam yolunu verin. Kapsam ve canlı doğrulama sınırları: [DOGRULAMA.md](DOGRULAMA.md). Mimari: [INCELEME.md](INCELEME.md). Paketlenmiş WebSocket kitaplığının lisansı `vendor/websocket_client-1.9.2.dist-info/licenses/LICENSE` içindedir.

Mac ekranlarını örnek verilerle denemek için `bash tests/check-ui.sh` çalıştırın. Test, oturum açılmış bir macOS masaüstü gerektirir. Uygulamayı başlatmadan canlı görüşmeyi, geçmişi ve küçük ayarlar penceresini sınar.

## Sürüm geçmişi

- **0.9.17 (54)** Mobil komutlarda görüşme ve istek kimliği kontrol edilir. Yanlış görüşmeye ait komutlar uygulanmaz. Mac, talimatı ses motoruna iletip iletemediğini bildirir. Mobil komutlar için iPhone ve saati birlikte 0.6.0 sürümüne güncelleyin.
- **0.9.16 (53)** — Asistan bir Apple arama kartını yanıtladığında ilgili Telefon veya FaceTime uygulaması kapalıysa arka planda açar. İlk karşılama öncesinde sanal mikrofonun devreye girmesi için en fazla 1,5 saniye bekler.
- **0.9.15 (52)** — Telefon ve FaceTime kartı yanıtlamadan hemen sonra küçülürse bağlantı, Apple ses servisinin yeni başlayan çift yönlü ses akışıyla da doğrulanır. Sistem mikrofonu yedeği açıksa ve servis sanal mikrofonu kullanmıyorsa uygulama karşılama öncesinde geçici olarak bu mikrofonu seçer.
- **0.9.14 (51)** — Telefon ve FaceTime kartında ad veya numara arama türüyle aynı satırda da okunur. İlk kartta eksikse bağlantı kurulduğunda tekrar kontrol edilir. Arayan kendini tanıtmadıysa özet, ekrandan alınan bilgiyi kaynağıyla gösterir.
- **0.9.13 (49)** — Sonlandır, küçülen Apple arama kartını açıp Bitir düğmesini arar. Ses oturumu ve telefon hattı ayrı izlenir. Kapanış doğrulanamazsa uyarı gösterilir.
- **0.9.12 (48)** — Apple arama kartı küçüldüğünde doğrulanmış görüşme devam eder. GPT-Live, gürültü filtresinden geçmeyen sesleri ve sessiz oynatma kuyruklarını söz kesme saymaz.
- **0.9.11 (47)** — macOS 27.3 menü çubuğunda Telefon ve FaceTime Sesli çağrılarını tanır. Arama simgesi ile ayrı açılan yanıt penceresi birlikte denetlenir. Yanıtlamadan önce aynı düğmenin hâlâ görünür olduğu doğrulanır.
- **0.9.9 (45)** — Gemini Live 1 seçeneği eklendi. OpenAI ses modu ve isteğe bağlı yedek bağlantı GPT-Live 1.2 kullanıyor. Performans ekranında model başına söz kesme sayısı ve sesin durma süresi gösteriliyor.
- **0.9.8 (44)** — Günlük durum ve kurulum ayrı sayfalarda. Kişiselleştirme editörü pencereyle büyür. Her bölümde geçerli sınıra göre sayaç gösterilir.
- **0.9.7 (43)** — Menü çubuğunda cevaplama modu, görüşme kısayolları ve bağlantı durumu tek panelde. Görüşme sırasında devralma ve sonlandırma düğmeleri görünür. Sağ tıklama klasik menüyü açar. Ayarlarda bölümler sol kenar çubuğundan seçilir.
- **0.9.6 (42)** — Basit mesajlar kısa bir onayla alınır. Notta tespit edilen mesajlar dökümden alıntılanır. Canlı ses için app.log tahmini ses başlangıcından kuyruğun temizlenmesine ve ilk sessiz Mac çıkış bloğuna kadar geçen süreleri gösterir. Telefon hattındaki gecikme dahil değildir.
- **0.9.5 (41)** — Açılışta GPT-Live yedeği, kritik bilgilerin teyidi, ikinci modelle özet kontrolü, Performans sekmesi ve çevrimdışı ses örnekleri eklendi. Whisper Small yerine Turbo kullanılır.
- **0.9.4 (40)** — Gemini metin desteği eklendi. Ses ve metin modelleri ayrı seçilebilir. OpenAI anahtarının süresi dolduğunda uygulama yenileme uyarısı verir.
- **0.9.3 (39)** — Gemini 4 Live, GPT-Live 1.1 ve yedi yeni OpenAI sesi eklendi. Whisper Small işlemcide çalışır. Eski Large v3 tercihi Turbo’ya taşınır. EMA Lightning 1.1.2 ve MLX 0.32.5 kullanılır. Güncelleme denetimi yalnızca Asistan’ın kullandığı ses depolarını kapsar.

- **0.9.2 (38)** — Canlı görüşmede arayan ve süre ayrı gösterilir. Geçersiz talimatlar gönderilmez. Geçmişte Özet, Döküm, Notlar ve Tümü bölümlerini ayrı ayrı okuyabilir ve kopyalayabilirsiniz. Son 500 kayıt arka planda yüklenir. Arama Türkçe harflerin düz Latin karşılıklarını da bulur. Ayarlar penceresi küçültülebilir ve kaydırılabilir. Kullanıcı görüşmeyi devraldığında iPhone’dan gelen duraklatma komutları engellenir.

- **0.9.1** — İlk kurulumda yerel model indirilmez: varsayılan ses modu **Gemini Live** oldu, **Ortamı kur** yalnızca hafif çevrimiçi paketleri kurar. Kurulum ekranına **Yerel modeller** sekmesi eklendi: indirilmiş modelleri (ad, boyut, tarih, sürüm) ve ema-lightning paket sürümünü listeler, **Yerel modelleri kur** ile Whisper ve EMA isteğe bağlı indirilir, **Güncellemeleri denetle / Güncelle** PyPI ve Hugging Face'teki yeni sürümleri bulur, kurar ve sınar; sınama geçmezse eski sürüme döner. Güncellenen paket sürümü `local_overrides.txt` ile saklanır, **Ortamı onar** onu geri almaz.
- **0.9.0** — Loopback gerekmez: Asistan kendi ses sürücüsünü (Asistan Sanal Çıkış, Asistan Sanal Mikrofon) Ses ayarlarındaki **Ses sürücüsünü kur** düğmesiyle kurar ve arayanın sesi için **Asistan Dinleme** aygıtını kendisi oluşturur. Aynı anda yalnızca bir Asistan çalışır: Uygulamalar klasöründeki kopya açılınca başka bir kopyayı kapatır, başka bir kopya ise Asistan zaten açıksa uyarıp kapanır; böylece aynı aramayı iki uygulama karşılamaz. GPT-Live ve Gemini Live bağlantısında okuma ve yazmayı artık tek bir iş parçacığı yapar (eskiden iki iş parçacığı aynı TLS bağlantısını kullanıyor ve görüşme 18-30 saniyede bir kopuyordu). Bağlantı 10 saniyede bir ping ile açık tutulur; her kopmada app.log'a kapanış kodu ve son alım/gönderim/pong süreleri yazılır.
- **0.8.15** — Kişiselleştirmedeki talimatlarınız artık sabit kuralların önüne geçer: görev tanımı, hitap, paylaşılacak bilgiler, sohbetin süresi ve konuşma tarzında sizin talimatınız uygulanır (söz vermeme, bilgi uydurmama ve yapay zekâ olduğunu gizlememe değişmez). Görüşme sırasındaki `!` komutları da aynı önceliktedir ve bağlantı yenilense de kaybolmaz. Kişiselleştirme > Hitaplar'a **Benden bahsederken** alanı eklendi (ör. "Mehmet Başkan"); karşılama ve bütün talimatlar bu unvanı kullanır. Özel karşılamada yapay zekâ asistanı olduğu söylenmediyse asistan bunu bir sonraki cümlesinde söyler.
- **0.8.14** — Görüşme sırasında gönderilen notlar artık arayana birebir okunmaz: asistan anlamını kavrayıp konuşmaya ve arayanın sorularına uygun kendi cümlesiyle kullanır ("yarın 10'da müsait olacağım" → "Yarın saat onda müsait olacak, size uyar mı?"). `!` ile başlayan notlar yalnızca asistana komuttur ("!daha kibar konuş ve muhabbet et"); arayana söylenmez, davranışa uygulanır. Bu üç ses modunda da geçerlidir. Genel bilgi soruları (Muğla–Ankara kaç km gibi) kısa ve yaklaşık yanıtlanır; GPT-Live emin olmadığında arka plandaki görüşme modeline sorar, Gemini Live da aynısını `bilgi_al` aracıyla yapar (model aracı kabul etmezse araçsız devam eder).
- **0.8.13** — iPhone bağlantısı düzeltildi: QR ile eşleşme eski porta (47821, `_asistan-canli._tcp`) döndü. 0.8.12'deki 47822 servis türü Mac'in Info.plist'inde olmadığı için macOS yayını reddediyor, dinleyici 2 saniyede bir yeniden açılıp kapanıyordu. 8 haneli kodla bağlanma tamamen kaldırıldı; bu hata bir daha olursa dinleyici döngüye girmez, açık bir hata gösterir. Gemini Live'da uzun cümlelerin yarıda kesilip bağlantının "yenilenmesi" düzeltildi: Gemini sesi gerçek zamandan hızlı gönderir; oynatma sırası artık 120 sn ses alır (GPT-Live'daki 3 sn sınırı uygulanmıyor). Gemini 3.1 Flash Live listeden kaldırıldı; kayıtlı ayar 3.8 Live'a geçer. GPT-Live'daki ~18 saniyede bir kopmalar düzeltildi: 0,5 sn'lik soket zaman aşımı kısa bir Wi-Fi takılmasında gönderimi yarıda kesip hatta yarım çerçeve bırakıyor, sunucu da bağlantıyı kapatıyordu; artık gönderim yarıda kesilmez (5 sn), sıkışan arayan sesi kuyrukta en eskiden atılır. Yeniden bağlanınca eski ve yeni yanıtın metni aynı balonda iç içe geçmez; karşılama hatırlatması ilk ses 4 sn içinde gelmezse gönderilir (önceden 1 sn, iki yanıt üst üste başlıyordu). Kopma bildirimi artık nedenini de yazar.
- **0.8.12 model seçenekleri** — Ses modu olarak **Gemini Live** (Google'ın kararlı modeli 3.8 Live ; 30 hazır ses, `GEMINI_API_KEY`). Yerel modda konuşmayı yazıya çevirmek için Whisper'a ek olarak **Apple SpeechAnalyzer** (macOS 26+, Türkçe dikte modeli bu Mac'te; ilk kullanımda indirilir, `asistan-speech` yardımcısı) ve **Deepgram Nova-3 Türkçe** (bulut, `DEEPGRAM_API_KEY`). Anahtarlar Ayarlar > Modeller'den girilir; bağlantı testi Gemini ve Deepgram'ı da sınar.
- **0.8.12** — Canlı penceredeki konuşma balonlarında yazıların alt alta dizilmesi düzeltildi; balonlarda ve notlarda saat görünür. Görüşme dökümünde her satırda saat ve aramanın başından geçen süre (`[20:48:06 +00:01]`). Whisper'ın gürültüde uydurduğu kısa cümleler ("Altyazı M.K." gibi) artık arayanın sözü sayılmaz; konuşma başladıktan sonraki ilk 1,2 sn araya girme yok sayılır (`BARGE_GRACE_S`), karşılama gürültüyle kesilirse bir kez yeniden söylenir. Mobil dinleyici ağ değişikliğinde sessizce kapanmak yerine günlüğe yazar ve kendini yeniden başlatır.
- **0.8.11** — QR ile mobil eşleştirme (256 bit anahtar, 47822 portu; eski 8 haneli kod seçimlik). Gelen aramalar için tek seçim: Kapalı / Bana sor / Odak açıkken / Her zaman (⌘P yine duraklatır). Gelen arama bildiriminde "Asistanla cevapla" düğmesi; panelde Return cevaplar, Esc kapatır. Ayarlar tek pencerede sekmeler hâlinde. Canlı pencerede konuşma balonları. **Tüm görüşmeler…** penceresi: aranabilir not listesi. Hazır notlar Kişiselleştirme'den düzenlenir ve iPhone'a gider; iPhone son görüşmelerin özetlerini görür. Arama algılama: arama uygulamalarının erişilebilirlik olayları hemen tarama başlatır, düğmeler önce kimlikle eşlenir, cevaplama düğmesi bulunamayan aramada uyarı ve tanı dosyası. `main.swift` konularına göre dosyalara bölündü. GitHub Actions CI.
- **0.8.10** — GPT-Live gürültü kapısı: arayan konuşmazken trafik gibi arka plan sesi OpenAI'ye gönderilmez, yerine sessizlik gider; model gürültüden konuşma uydurmaz. Arka plan seviyesi sürekli ölçülür (son ~3 sn'nin alt yüzdeliği), konuşma onun 3 katını aşınca kapı açılır; 240 ms ön tampon ve 750 ms gecikme sözcük başlarını/sonlarını korur. Modeller penceresinde (GPT-Live modunda) kapatılabilir; `.env`: `LIVE_NOISE_GATE`, `LIVE_GATE_RATIO`. Modele ayrıca gürültüye yanıt vermeme kuralı eklendi.
- **0.8.9** — Arayan tespiti: 0.8.6'daki genişletme Telefon uygulamasının Son Aramalar satırlarını ("Ad, Outgoing FaceTime Audio, 6 calls, …") arayan sanabiliyordu ve Swift testi düşüyordu. Bildirim kuralı tam olarak "Ad, Tür" biçimine daraltıldı.
- **0.8.8** — GPT-Live: karşılıklı vedalaşma (arayanın son sözü ve asistanın yanıtı "hoşça kal / iyi günler / görüşürüz…" içeriyorsa) algılanır ve görüşme ses bittikten 3 sn sonra kapatılır; önce bu karar yalnızca arka plan modelinden geliyordu. Sessiz başlangıçta karşılama hatırlatması 2 sn yerine 1 sn sonra gönderilir.
- **0.8.7** — GPT-Live'da notlar artık talimat kanalıyla gider (önce yok sayılan "yorum" kanalıyla gidiyordu); modelin kabulü not durumunda görünür. Karşılama gecikmesi kısaldı: GPT-Live oturumu cevap düğmesine basılır basılmaz, arama bağlantısı doğrulanırken açılır; doğrulama taraması bu sırada 0,6 sn yerine 0,2 sn'de bir yapılır.
- **0.8.6** — FaceTime/iPhone bildirimindeki arayan adı gerçek yapıya göre düzeltildi: `AXGenericElement` öğesi, yön işaretleri ve "FaceTime Audio" içindeki bölünmez boşluk artık sorun çıkarmıyor.
- **0.8.5** — FaceTime ve iPhone aramalarında arayan adı: Bildirim Merkezi'nin `AXUnknown`/`AXGroup` öğelerindeki "Ad, FaceTime Audio", "Ad⏎From Your iPhone" ve ayrı öğe biçimleri tanınır; numara görünüyorsa nota yazılır. Arayan yine bulunamazsa bildirimin ham yapısı `son_arama_tani.txt` dosyasına kaydedilir.
- **0.8.4** — Asistan Mobile 0.2 için protokol alanları: `state` içinde arama kaynağı, duraklatma ve devralma durumu, `hello` içinde sürüm; telefondan `pause` komutu (görüşme yokken). Eski Mobile sürümleri etkilenmez.
- **0.8.3** — GPT-Live bağlantısı görüşme ortasında koparsa aynı aramada en fazla iki kez otomatik yeniden bağlanılır; yeni oturum konuşmanın geçmişini alır ve karşılamayı tekrarlamaz. Kısa ağ duraksamaları artık görüşmeyi bitirmez (gönderim yeniden denenir, ses karesi düşürülür). Menü durumu ve gelen arama paneli arayan adını gösterir. Görüşme notuna süre eklendi. Ayar dosyası her 0,4 sn yerine yalnızca değiştiğinde okunur.
- **0.8.2** — WhatsApp menü başlıklarındaki görünmez yön işaretleri artık mikrofon listesinin tanınmasını engellemiyor. GPT-Live bağlantısı koptuğunda sunucunun asıl hata nedeni gösteriliyor ve `app.log`a "GPT-Live tanı" satırı olarak yazılıyor.
- **0.8.1** — Arama uygulamalarının mikrofon/hoparlör seçimi her görüşmede otomatik yapılıyor ve doğrulanıyor; sistem mikrofonu yedeği, Ses ayarlarında denetle-düzelt düğmesi ve menüleri içeren tanı kaydı.
- **0.8.0** — Alpha ve Beta tek uygulamada birleşti. Veri ve tercih taşıma, Mobile portu 47821, Mac adresinin gösterilmesi, canlı pencere iyileştirmeleri, durum simgesi ve Son görüşmeler menüsü eklendi.
- **0.7.3** — GPT-Live karşılamasında tek seslendirme hatırlatmasından önceki bekleme 4 saniyeden 2 saniyeye indi.
- **0.7.2** — WhatsApp sesli arama başlıkları için algılama düzeltmesi; GPT-Live karşılaması arayanı beklemeden başlıyor.
- **0.7.1** — Bağımsız Beta: sabit Loopback hattı, GPT-Live 1, model seçimi, Asistan Mobile ve Odak.
