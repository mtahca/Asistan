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

| Sağlayıcı | Seçenekler | Uygulamadaki kullanım |
|---|---|---|
| Anthropic | Claude Haiku 4.5, Haiku 5.5, Sonnet 5.5 | Görüşme/arka plan ve özet |
| OpenAI | GPT-6 Luna, GPT-6 Sol, GPT-6.1 Sol | Görüşme/arka plan ve özet |

Varsayılan Haiku 4.5 seçimi korunur. Haiku 5.5 kısa yanıtlar için düşünme kapalı/düşük effort ile çağrılır. OpenAI Luna/Sol düşünme kapalı, GPT-6.1 Sol düşük düşünmeyle çağrılır. Gereken anahtarları uygulamanın gizli alanlarına girin; sohbette veya Git dosyalarında paylaşmayın.

## GPT-Live sesleri

[OpenAI ses listesinde](https://developers.openai.com/api/reference/resources/live/methods/create/) bulunan 38 ses kullanılabilir. Calandria, Compas, Destello, Halo, Hornero, Luciernaga ve Pearl 0.9.3 ile eklendi. Varsayılan ses Marin. Değişiklik sonraki görüşmede uygulanır.

Karşılaştırırken aynı Türkçe cümlelerle isim/numara doğruluğunu, ilk sesi duyma gecikmesini, araya girince susma süresini, notların iletimini ve özet doğruluğunu değerlendirin. Sessiz API bağlantı testi ses kalitesini doğrulamaz. Gerçek ücret ve erişim sağlayıcının hesabına/modeline bağlıdır.

Belgeler: [OpenAI Live](https://developers.openai.com/api/docs/guides/live-conversations), [ses seçenekleri](https://developers.openai.com/api/reference/resources/live/methods/create), [Anthropic modelleri](https://platform.claude.com/docs/en/models/overview).
