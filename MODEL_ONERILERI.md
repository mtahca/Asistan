# Model seçenekleri

Bu belge uygulamadaki seçenekleri açıklar; modellerin Türkçe görüşmelerde birbirine üstünlüğünü gösteren bir ölçüm değildir. Hesap erişimini Kurulum ve durum ekranından kontrol edin.

## Ses modları

| Kullanım | Önerim | Sesin işlendiği yer |
|---|---|---|
| Yeni kurulum ve günlük aramalar | [Gemini 4 Live](https://ai.google.dev/gemini-api/docs/models/gemini-4-live) ve Kore. Hızlı yanıt için standart düşünme ayarı kullanılır. | Google |
| Daha önce ayarlanmış Gemini görüşmeleri | 3.8 Live seçiminiz korunur. 4 Live’ı aynı sesle karşılaştırabilirsiniz. | Google |
| OpenAI ile eşzamanlı dinleme ve konuşma | [GPT-Live 1.1](https://developers.openai.com/api/docs/models/gpt-live-1.1), Marin veya Cedar | OpenAI |
| Mac’te konuşma tanıma ve seslendirme | Whisper Large v3 Turbo ve [EMA Lightning](https://huggingface.co/canberkkkkkk/ema-lightning) | Mac |
| Daha az bellekle konuşma tanıma | [Whisper Small](https://huggingface.co/Systran/faster-whisper-small) işlemcide 8 bit çalışır. macOS 26 ve sonrasında Apple Dikte de kullanılabilir. | Mac |
| Bulutta Türkçe konuşma tanıma ve Mac’te seslendirme | [Deepgram Nova-3](https://developers.deepgram.com/docs/models-languages-overview) ve EMA Lightning | Deepgram ve Mac |

Yerel ses modunda da yanıt ve özet için metin seçilen sağlayıcıya gider. Çevrimiçi ses modlarında ilk kurulumda yerel modeller indirilmez. Yerel modelleri kurulum ekranından ayrıca kurabilirsiniz.

[GPT-Live 1](https://developers.openai.com/api/docs/models/gpt-live-1) 1 Haziran 2027’de kapanacağı için eski GPT-Live seçimi 1.1’i kullanır. Kayıtlı ses adı değişmez. Gemini 3.1 ve 2.5 önizleme ayarları Gemini 4 Live’a taşınır. Daha büyük Whisper Large v3 yerine Turbo kullanılır. Mevcut model dosyaları silinmez.

## Metin modelleri

Yerel seste görüşme modeli arayana yanıt verir. Live modunda sesli yanıtı Live modeli üretir. Arka plan modelini değiştirmek Live sesinin hızını doğrudan değiştirmez. Özet için ayrı bir model seçebilirsiniz.

| Model | İlk metne kadar ortanca süre | Başarılı deneme | Tek özet denemesi |
|---|---:|---:|---:|
| Gemini 3.5 Flash-Lite | 594 ms | 3/3 | 732 ms |
| Claude Haiku 5.5 | 817 ms | 3/3 | 1.062 ms |
| Gemini 4 Hydrogen | 4.244 ms | 1/3 | Bağlantı hatası |
| Gemini 3.8 Flash | — | 0/3 | 7.889 ms |

13 Aralık 2026 tarihli kısa denemede üç kurgusal Türkçe mesaj ve bir özet kullanıldı. Ölçümler ses işlemeyi kapsamıyor. Flash-Lite bir saat değişikliğini kesinleşmiş gibi aktardı. Haiku geri dönüş sözü verdi. Ardından görüşme talimatları güncellendi. Hydrogen ve 3.8 Flash yalnızca özet menüsünde sunuluyor.

Diğer seçenekler Claude Sonnet 5.5, GPT-6 Luna ve GPT-6.2 Sol. Yeni kurulumlarda Haiku 5.5 seçilir. Google metin modeli belirtilmezse Flash-Lite kullanılır. Eski kayıtlı seçimler korunur.

### Google AI Pro

Google API kullanımını tek sağlayıcıda toplamak için Gemini 4 Live, Gemini 3.5 Flash-Lite ve “Görüşme modeliyle aynı” seçeneklerini kullanın. Sesin Mac’te kalması için yerel sesi ve Whisper’ı seçin. Bu durumda metin yine Google’a gönderilir.

[Ücretsiz katmanda](https://ai.google.dev/gemini-api/docs/pricing) kota vardır ve Google verileri ürün geliştirmede kullanabilir. Özel görüşmeler için ücretli katmanın veri koşullarını inceleyin. [Google AI Pro’nun aylık 10 USD geliştirici kredisini](https://developers.google.com/profile/help/benefits) API projesinin bağlı olduğu Cloud Billing hesabına tanımlayın. [Ön ödemeli hesapta](https://developers.google.com/profile/help/faq) bakiye gerekebilir. Kredi bitince ücret doğabilir. Uygulama bakiyeyi göremez ve harcamayı otomatik durdurmaz.

## GPT-Live sesleri

[OpenAI ses listesinde](https://developers.openai.com/api/reference/resources/live/methods/create/) bulunan 38 ses kullanılabilir. Calandria, Compas, Destello, Halo, Hornero, Luciernaga ve Pearl 0.9.3 ile eklendi. Varsayılan ses Marin. Değişiklik sonraki görüşmede uygulanır.

Karşılaştırırken aynı Türkçe cümlelerle isim/numara doğruluğunu, ilk sesi duyma gecikmesini, araya girince susma süresini, notların iletimini ve özet doğruluğunu değerlendirin. Sessiz API bağlantı testi ses kalitesini doğrulamaz. Gerçek ücret ve erişim sağlayıcının hesabına/modeline bağlıdır.

Belgeler: [OpenAI Live](https://developers.openai.com/api/docs/guides/live-conversations), [ses seçenekleri](https://developers.openai.com/api/reference/resources/live/methods/create), [Anthropic modelleri](https://platform.claude.com/docs/en/models/overview).
