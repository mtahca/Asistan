# Model seçenekleri

Öneriler kısa Türkçe denemelere dayanır. Gerçek hat ve konuşmacı sonuçları değiştirebilir. Hesap erişimini Kurulum ve durum ekranından kontrol edin.

## Ses modları

| Kullanım | Önerim | Sesin işlendiği yer |
|---|---|---|
| Yeni kurulum ve günlük aramalar | [Gemini 4 Live](https://ai.google.dev/gemini-api/docs/models/gemini-4-live) ve Kore. Hızlı yanıt için standart düşünme ayarı kullanılır. | Google |
| Kısa duraklamalara daha hızlı yanıt denemesi | [Gemini Live 1](https://aistudio.google.com/docs/models/gemini-live-1) için sessizlik eşiği 500 ms. Gemini 4 Live için 600 ms. | Google |
| Daha önce ayarlanmış Gemini görüşmeleri | 3.8 Live seçiminiz korunur. 4 Live’ı aynı sesle karşılaştırabilirsiniz. | Google |
| OpenAI ile eşzamanlı dinleme ve konuşma | [GPT-Live 1.2](https://developers.openai.com/api/docs/models/gpt-live-1.2), Marin veya Cedar | OpenAI |
| Mac’te konuşma tanıma ve seslendirme | Whisper Large v3 Turbo ve [EMA Lightning](https://huggingface.co/canberkkkkkk/ema-lightning) | Mac |
| Hızlı yerel yazıya çevirme | macOS 26 ve sonrasında Apple Dikte kullanılabilir. | Mac |
| Deneysel yazıya çevirme | [Gemini Transcribe Live 1](https://aistudio.google.com/docs/live-api/live-transcribe) her konuşma parçasını Türkçe olarak çözümler. Gürültüde isim ve aciliyet bilgilerini teyit edin. | Google |
| Bulutta Türkçe konuşma tanıma ve Mac’te seslendirme | [Deepgram Nova-3](https://developers.deepgram.com/docs/models-languages-overview) ve EMA Lightning | Deepgram ve Mac |

Yerel ses modunda da yanıt ve özet için metin seçilen sağlayıcıya gider. Çevrimiçi ses modlarında ilk kurulumda yerel modeller indirilmez. Yerel modelleri kurulum ekranından ayrıca kurabilirsiniz.

[GPT-Live 1](https://developers.openai.com/api/docs/models/gpt-live-1) 1 Haziran 2027’de kapanacağı için eski GPT-Live seçimi 1.2’yi kullanır. Kayıtlı ses adı değişmez. Gemini 3.1 ve 2.5 önizleme ayarları Gemini 4 Live’a taşınır. Daha büyük Whisper Large v3 yerine Turbo kullanılır. Mevcut model dosyaları silinmez.

## Metin modelleri

Yerel seste görüşme modeli arayana yanıt verir. Live modunda sesli yanıtı Live modeli üretir. Arka plan modelini değiştirmek Live sesinin hızını doğrudan değiştirmez. Özet için ayrı bir model seçebilirsiniz.

Görüşmenin arka planında ve özette Gemini 3.5 Flash-Lite önerilir. Alternatifler Claude Haiku 5.5, Claude Sonnet 5.5, GPT-6 Luna ve GPT-6.2 Sol. Özette Gemini 4 Hydrogen da seçilebilir. Eski Gemini 3.8 tercihleri kayıtlıysa korunur.

İkinci kontrol aynı sağlayıcının farklı bir modelini kullanır. Google’da Hydrogen, OpenAI’da GPT-6.2 Sol, Anthropic’te Sonnet 5.5 kullanılır. Zaten bu model seçilmişse sırasıyla Flash-Lite, Luna ve Haiku 5.5 devreye girer. Bu işlem sesi tekrar dinlemez. Dökümdeki hatalar özete de geçebilir.

### Ses ölçümleri

### 0.9.9 için Türkçe ses karşılaştırması

Aynı beş yapay kaydın bitişinden ilk belirgin yanıt sesinin istemciye ulaşmasına kadar geçen süreyi ölçtük. Her model tek oturumda çalıştı. Altıncı kayıt, beşinci yanıttan yaklaşık 450 ms sonra başlayan bir düzeltmeydi. Söz kesme denemesini hız hesabına katmadık.

| Model | Ortanca | Salı yerine perşembe düzeltmesi |
|---|---:|---|
| Gemini Live 1 | 918 ms | Günü düzeltti, fakat arama yönünü tersine çevirdi ve saati atladı. |
| Gemini 4 Live | 968 ms | Arayanın perşembe saat 11’de tekrar arayacağını korudu. |
| Gemini Live Duplex 1 | 995 ms | Testin 90 saniyelik sınırına ulaşıldı. Düzeltme sonucu alınamadı. |
| GPT-Live 1.1 | 1.182 ms | Önce arama yönünü karıştırdı, ardından düzeltti. |
| GPT-Live 1.2 | 1.356 ms | Arayanı, günü, saati ve arama yönünü doğru aktardı. |

Gemini 4 Live varsayılan olarak kaldı. İsteğe bağlı OpenAI yedeği GPT-Live 1.2 kullanıyor. Gemini Live 1’in sessizlik eşiği 100 ms daha kısa olduğundan 50 ms farkı yalnız modele bağlayamayız. Duplex takvime baktığını ve değişiklik yaptığını söylediği için seçeneklere eklenmedi. Denemelerde araçlar kapalıydı. Bu küçük örneklem telefon hattındaki gecikmeyi, gerçek görüşme özetini veya uzun dönem hata oranını ölçmez.

### Önceki ölçüm

13 Aralık 2026 tarihinde aynı beş yapay Türkçe kayıttan sonra ilk belirgin yanıt sesinin geliş süresi Gemini 4 Live için ortanca 1.076 ms, GPT-Live 1.1 için 1.158 ms ölçüldü. Uygulamadaki Performans sekmesi ise karşılama isteğinden ilk sesin gelişine kadar olan süreyi gösterir.

Söz kesme sütununda ölçülebilen kesintilerin toplam kesinti sayısına oranı ve arayanın konuşmaya başlamasından Mac’te sesin durmasına kadar geçen ortanca süre gösterilir. Hat gecikmesi bu süreye dahil değildir. Eski sürümlerde kaydedilmeyen ölçümler çizgiyle gösterilir. GPT-Live için art arda 8 ses bloğu (240 ms) eşiği geçince oynatma kesilir. Bu eşik gerçek durma süresinden farklı olabilir.

Performans kaydı son 100 görüşmeyi yerel voice_stats.json dosyasında tutar. İsim, telefon, ses veya döküm içermez. [Gemini](https://aistudio.google.com/docs/pricing) için gönderilen ses dakikası 0,005 USD, alınan ses dakikası 0,018 USD, [GPT-Live](https://developers.openai.com/api/docs/models/gpt-live-1.2) için bildirilen süre dakikada 0,05 USD ile tahmin edilir. Metin, bağlam, özet ve ek hizmetler dahil değildir. Güncel tutarı sağlayıcınızdan doğrulayın.

### Google AI Pro

Google API kullanımını tek sağlayıcıda toplamak için Gemini 4 Live, Gemini 3.5 Flash-Lite ve “Görüşme modeliyle aynı” seçeneklerini kullanın. Sesin Mac’te kalması için yerel sesi ve Whisper’ı seçin. Bu durumda metin yine Google’a gönderilir.

[Ücretsiz katmanda](https://ai.google.dev/gemini-api/docs/pricing) kota vardır ve Google verileri ürün geliştirmede kullanabilir. Özel görüşmeler için ücretli katmanın veri koşullarını inceleyin. [Google AI Pro’nun aylık 10 USD geliştirici kredisini](https://developers.google.com/profile/help/benefits) API projesinin bağlı olduğu Cloud Billing hesabına tanımlayın. [Ön ödemeli hesapta](https://developers.google.com/profile/help/faq) bakiye gerekebilir. Kredi bitince ücret doğabilir. Uygulama bakiyeyi göremez ve harcamayı otomatik durdurmaz.

## GPT-Live sesleri

[OpenAI ses listesinde](https://developers.openai.com/api/reference/resources/live/methods/create/) bulunan 38 ses kullanılabilir. Calandria, Compas, Destello, Halo, Hornero, Luciernaga ve Pearl 0.9.3 ile eklendi. Varsayılan ses Marin. Değişiklik sonraki görüşmede uygulanır.

Karşılaştırırken aynı Türkçe cümlelerle isim/numara doğruluğunu, ilk sesi duyma gecikmesini, araya girince susma süresini, notların iletimini ve özet doğruluğunu değerlendirin. Sessiz API bağlantı testi ses kalitesini doğrulamaz. Gerçek ücret ve erişim sağlayıcının hesabına/modeline bağlıdır.

Belgeler: [OpenAI Live](https://developers.openai.com/api/docs/guides/live-conversations), [ses seçenekleri](https://developers.openai.com/api/reference/resources/live/methods/create), [Anthropic modelleri](https://platform.claude.com/docs/en/models/overview).
