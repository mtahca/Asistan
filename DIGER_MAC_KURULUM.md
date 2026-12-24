# Diğer Mac'te Asistan 0.9 kurulumu

Bu depoda hazır uygulama veya kurulum ZIP'i yoktur. Derlediğiniz Mac'te:

```sh
bash paketle.sh      # derler ve "Asistan <sürüm> Kurulum.zip" üretir
```

ZIP yalnızca uygulamayı içerir. API anahtarları, notlar, kişiselleştirme, Python ortamı ve modeller diğer Mac'te sıfırdan hazırlanır; uygulama bunları kendi kurar.

## Normal uygulama olarak kurulum

Hazır paketin macOS gereksinimi derlendiği sisteme bağlıdır. 0.9.16 (53) için hazırlanan aktarım paketi Apple Silicon ve macOS 27.3 veya üzerini gerektirir.

1. Asistan açıksa menü çubuğundan çıkın. ZIP’i açıp Asistan.app’i Uygulamalar klasörüne taşıyın. Önceki sürüm varsa değiştirebilirsiniz. Uygulamayı oradan açın.
2. Menü çubuğundaki telefon simgesinden Ayarlar’ı açın. Durum ekranında “Asistan hazır” görüyorsanız mevcut kurulumunuzu kullanabilirsiniz. İlk kurulumda sol alttaki Kurulum bölümüne gidin. “Ortamı kur” düğmesine basıp kurulum günlüğünde işlemin bitmesini bekleyin. Gemini Live için yerel ses modelleri gerekmez.
3. Modeller → Görüşme ve ses bölümünden modellerinizi seçin. API anahtarları sekmesine seçili sağlayıcıların anahtarlarını girip “Kaydet ve uygula”ya basın. Gemini 4 Live ve Gemini Live 1 için Google Gemini anahtarı gerekir. GPT-Live yedeğini açarsanız OpenAI anahtarı da gerekir.
4. Ses aygıtları bölümünden gerekiyorsa ses sürücüsünü kurun. Durum → İzinleri iste ile mikrofon ve erişilebilirlik izinlerini tamamlayın. İstenirse sistem sesi kaydetme izni verin. Rehber isteğe bağlıdır.
5. Durum bölümünde “Asistan’ı başlat”a basın ve “Asistan hazır” yazısını kontrol edin. “Bağlantıyı sına” küçük bir API ücreti oluşturabilir. iPhone kullanıyorsanız iPhone ve Odak ekranındaki yeni QR koduyla eşleştirin.
6. Deneme aramasından önce diğer Mac’te Asistan’ı kapatın. İlk denemede “Bana sor” modunu kullanın.

Xcode, Homebrew veya elle kurulmuş Python gerekmez; uygulama kendi konuşma ortamını hazırlar. Kullanıcı verileri o Mac'te `~/Documents/Asistan Data` klasöründe oluşturulur. Başka bir Mac'in Python ortamını kopyalamayın.

Taşımak istediğiniz ayarlar varsa yalnızca şu dosyaları kopyalayın: `~/Documents/Asistan Data/.env` (API anahtarları ve model seçimi) ve `asistan_tercihleri.json` (kişiselleştirme). Kopyaladıktan sonra `.env` için `chmod 600` uygulayın. `.venv`, `notlar/`, `summary_jobs/` ve günlükleri kopyalamayın. Mobil eşleştirme kodu Mac'e özeldir; diğer Mac kendi kodunu üretir.

## Bilgisayar gereklilikleri

- **Apple Silicon** (M1 ve sonrası) gerekir; Intel Mac desteklenmez. Alt sınır macOS 14.2'dir (arayanın sesini dinleme için gerekli).
- Asistan yerel ortamı, üç ses aygıtını, erişilebilirlik ve mikrofon izinlerini ve model/anahtar ayarlarını kontrol eder. Yerel ses kurulumu ayrıca Whisper ve EMA modellerini sınar.
- Aygıt adlarının bulunması, arama uygulamalarındaki mikrofon seçiminin doğru olduğunu göstermez; bunu ayrıca kontrol edin.
- Paket API anahtarlarını, kişisel görüşmeleri, Python ortamını ve model önbelleklerini içermez.

## Developer ID ile imzalı ve notarize edilmiş paket (önerilen)

Apple geliştirici hesabınız varsa paket Apple'a notarize ettirilebilir; diğer Mac'te "geliştirici doğrulanamadı" uyarısı çıkmaz ve izinler (Erişilebilirlik, Sistem sesi) güncellemelerde korunur. Bir kez hazırlık:

1. Xcode → Settings → Accounts → hesabınız → **Manage Certificates…** → **+** → **Developer ID Application**.
2. Apple Account'ta (appleid.apple.com) bir **uygulamaya özel parola** oluşturun. Parolayı kimseye yazmayın; yalnızca bir sonraki komuta siz girersiniz:
   ```sh
   xcrun notarytool store-credentials asistan-notary --apple-id <Apple kimliğiniz> --team-id <Team ID>
   ```
3. Her paketlemede:
   ```sh
   ASISTAN_NOTARY_PROFILE=asistan-notary bash paketle.sh
   ```
   Betik Developer ID sertifikasını kendisi bulur, hardened runtime ile imzalar, Apple'a gönderir, beklemeyi ve `staple` işlemini yapar, sonunda `spctl` ile doğrular. Bu üretilen ZIP'i diğer Mac'te karantina adımı olmadan açabilirsiniz.

`ASISTAN_NOTARY_PROFILE` verilmezse paket Developer ID ile imzalanır ama notarize edilmez; sertifika da yoksa eski yerel imzalı paket çıkar. Notarize edilmiş uygulamada mikrofon ve rehber izinleri, ses sürücüsünün yönetici parolasıyla kurulumu ve sistem sesi kaydı normal çalışmalıdır; ilk paketi diğer Mac'te bu dört şeyle sınayın.

## İlk açılışta macOS uyarısı (yalnızca notarize edilmemiş pakette)

Yerel imzalı paket Apple tarafından notarize edilmemiştir; başka bir Mac'te "geliştirici doğrulanamadı" ya da "hasarlı" uyarısı çıkabilir. Uyarı, uygulamadan değil, macOS'un indirilen/AirDrop ile gelen dosyalara koyduğu karantina işaretinden kaynaklanır. İki çözüm:

- İlk açılış denemesinden sonra **Sistem Ayarları → Gizlilik ve Güvenlik → Yine de Aç**. [Apple'ın açıklaması](https://support.apple.com/en-gb/102445).
- Ya da uygulamayı Uygulamalar'a taşıdıktan sonra Terminal'de karantina işaretini kaldırın:
  ```sh
  xattr -dr com.apple.quarantine /Applications/Asistan.app
  ```

Genel güvenlik korumalarını kapatmayın. Uygulama sabit bir yerel imzayla imzalanmışsa (`make_cert.sh`), o sertifika diğer Mac'te yoktur; bu sorun değildir, yalnızca o Mac'te yeniden derlerseniz izinler sıfırlanır.

## Ses aygıtları

Sürücü **Asistan Sanal Çıkış** ve **Asistan Sanal Mikrofon** aygıtlarını ekler; Asistan açıkken **Asistan Dinleme** aygıtını kendisi oluşturur. FaceTime'ın Video, WhatsApp'ın Call ve Telefon'un Audio menüsünde mikrofonu **Asistan Sanal Mikrofon**, hoparlörü gerçek hoparlör veya kulaklık olarak seçin. Asistan Dinleme'yi ve Asistan Sanal Çıkış'ı arama uygulamasının mikrofonu veya hoparlörü yapmayın. Sistem varsayılanlarını fiziksel aygıtlarda bırakın. WhatsApp yeni aygıtı görmüyorsa açık görüşme yokken uygulamayı tamamen kapatıp yeniden açın. Daha önce Loopback kullanıldıysa oradaki Asistan aygıtlarını kapatın.

## İsteğe bağlı: Codex veya Claude ile kurulum

Aşağıdaki talimatı diğer bilgisayardaki bir yapay zekâ kodlama asistanına yapıştırıp bu depoyu veya paketi ekleyebilirsiniz. Bu zorunlu değildir; aynı düzeni elle de kurabilirsiniz.

> Bu Mac'te Asistan'ı kurmanı ve ses hattını hazırlamanı istiyorum. Kurulumu gerçekleştir; yalnızca anlatmakla kalma. README.md, DOGRULAMA.md ve WHATSAPP_COZUM.md belgelerini oku. Önce bu Mac'in Apple Silicon ve macOS 14.2 veya üzeri olduğunu kontrol et. Önceki bilgisayarın dosya yollarını veya Python ortamını kullanma; Asistan verileri ~/Documents/Asistan Data klasöründe tutulur. Uygulamayı /Applications klasörüne yerleştir ve kurulum ekranından Python/paket/model hazırlığını tamamla. API anahtarlarını sohbette isteme veya yazdırma; Modeller ve API anahtarları ekranına benim girmemi sağla. macOS'un kimlik doğrulaması isteyen adımlarını bana bırak.
>
> Ses sürücüsünü Ses ayarlarındaki Ses sürücüsünü kur düğmesiyle kur (parolayı ben gireceğim) ve Sistem sesi kaydetme iznini kontrol et. Loopback kullanma. Arama uygulamalarında mikrofon Asistan Sanal Mikrofon, hoparlör gerçek hoparlör veya kulaklık olsun. Sistem varsayılanlarını fiziksel aygıtlarda bırak.
>
> Erişilebilirlik ve mikrofon izinlerinin çalışan Asistan'da gerçekten kullanılabildiğini ve ses modellerinin hazır olduğunu doğrula. iPhone–Mac arama aktarımını kontrol et. Gerçek aramayı ben başka bir telefondan başlatacağım; deneme sırasında önceki bilgisayardaki Asistan'ı kapatmamı hatırlat. WhatsApp ve iPhone/FaceTime sesli aramalarını ayrı ayrı sına: cevaplama, iki yönlü konuşma, araya girince susma, not gönderme, Devral ve Sonlandır. Devral'da arayanı duyabildiğimi ayrıca test et. Bitince hangi testlerin geçtiğini ve kalan eksikleri kısaca bildir.

## GPT-Live 1.2 modu

Varsayılan ses modu **Gemini Live**'dır (0.9.1 ve sonrası). Başka bir mod için **Modeller → Görüşme ve ses** ekranında **Ses modu**nu değiştirebilirsiniz. GPT-Live için OpenAI anahtarı gerekir; arka plan/özet için Claude seçiliyse Anthropic anahtarı da gerekir. Bu modda kurulum yalnızca ses bağlantısı ortamını hazırlar; Whisper ve EMA indirilmez. Sonradan yerel moda dönerseniz tam kurulum gerekir. GPT-Live modunda görüşme sesi OpenAI'ye gider.

## Asistan Mobile ve Odak

**iPhone ve Odak…** ekranından mobil bağlantıyı açın ve Yerel Ağ iznini verin. Telefon aynı Wi-Fi'de olmalı. Asistan Mobile'da adı **— Asistan** ile biten Mac'i listeden seçin ya da ekranda gösterilen Mac adresini yazın (port 47821). Ardından Mac'teki **iPhone ve Odak…** penceresinde görünen QR kodu Asistan Mobile ile okutun. Eşleştirme anahtarı Mac'e özeldir; başka bir bilgisayardan taşınmaz.

Odak açıkken otomatik cevaplamayı ayrıca açabilirsiniz. Odak durumu okunamıyorsa yalnızca bu özellik için Tam Disk Erişimi verip Asistan'ı yeniden başlatın.
