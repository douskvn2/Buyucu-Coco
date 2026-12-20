# Büyücü Coco

![Tutulmadan sonra Fener Rıhtımı](docs/quay.png)

## Proje hakkında

Valmor güneşi tacına hapsetti. Işıkkemer’in su yollarını temizlemek için Mira’nın bıraktığı mor iksirleri bul, rün taşlarıyla bir asa döv ve Tutulma Kulesi’ne ulaş. Büyücü Coco, tek oyunculu bir 2B aksiyon platform oyunudur. Türkçe ve İngilizce oynanır.

## Oynanış

Hikâye’yi seç. İlk geçidi açmak için beş iksir topla. Beşten sonra topladığın her iksir kesene gider. İleride kesendeki iksirleri rün taşlarıyla birlikte harcayarak asana özel bir yetenek açabilirsin. Altıncı bölümde Mira’nın notunu okuyup beş rün taşıyla ilk asanı yap. O andan itibaren kapıdan geçmek için bir asan olmalı ve bölümdeki düşmanları yenmelisin.

Yedinci bölümün başındaki anıt etkinleştikten sonra canların biterse iki seçeneğin var. Anıtta üç kalple yeniden doğabilir veya ruh olarak bedenine ulaşabilirsin. İkinci yolda ilerlemen korunur ama bir kalple dönersin. Seçimini fareyle yap.

## Kontroller

| Tuş | İşlev |
|---|---|
| A / D veya sol / sağ ok | Yürü |
| Boşluk | Zıpla. Kısa bir sıçrayış için tuşu erken bırak. |
| W / S veya yukarı / aşağı ok | Sarmaşığa tırman veya aşağı in. |
| E | Konuş, oku, geçide gir veya ocağı kullan. |
| J veya sol tık | Asayla ateş et. |
| Q | Açtığın asa yeteneğini kullan. |
| I | Envanteri aç veya kapat. |
| H / F | Merhem kullan / kuşanılmış kalkanı etkinleştir. |
| Esc | Oyunu duraklat. Açılışta sinematiği atla. |
| Açılışta Boşluk | Anlatımı durdur veya sürdür. |

## Özellikler

- 14 hikâye bölümü, 4 isteğe bağlı zindan ve iki evreli Valmor mücadelesi
- Alev, buz, toprak ve fırtına asaları, üç yükseltme kademesi ve dört özel yetenek
- Köz Çarşısı, görevler, 9 ekipman, 15 rozet ve antrenman alanı
- Ses ve dil ayarları, duraklatma menüsünde varsayılan olarak kapalı ölümsüzlük seçeneği

Menüdeki Ana Oyun gelecek sürüm için ayrılmıştır. Bu sürümün oynanabilir ana içeriği Hikâye’dir.

## Ekran görüntüleri

| Köz Çarşısı | Kristal Madenleri |
|---|---|
| ![Çarşı](docs/market.png) | ![Prizma Devi](docs/crystal.png) |

![Tutulma Kulesi’nde Valmor](docs/valmor.png)

## Kurulum ve çalıştırma

1. Bu depoyu indirip arşivi aç ya da klonla. [Godot 4.7.2 Standard](https://godotengine.org/download/archive/4.7.2-stable/) ile test edildi.
2. Proje yöneticisinde **İçe Aktar** ile kökteki `project.godot` dosyasını seç. İlk kaynak aktarımının tamamlanmasını bekle.
3. **F5** ile projeyi çalıştır. Başlangıç sahnesi `Scenes/LoadingScreen.tscn`. Harici eklenti gerekmez.
4. Dışa aktarma için aynı sürümün şablonlarını kur. `build/web` ve `build/windows` dizinlerini oluştur, **Project → Export** içinde Web veya Windows Desktop önayarını seç. Web çıktısının dizininde `python3 -m http.server 8000 --bind 127.0.0.1` çalıştırıp [yerel sayfayı](http://127.0.0.1:8000/) aç. Windows’ta EXE ve PCK aynı klasörde kalmalıdır.

## Teknolojiler

Godot 4.7.2, GDScript, GL Compatibility, 960 × 540 temel görünüm. Bölümler `Scenes/Levels` altında. Oyun durumu `Scripts/GameManager.gd`, hareket `Scripts/player.gd`, büyüler `Scripts/Spell.gd`, bölüm etkileşimleri `Scripts/Stage.gd` tarafından yönetilir.

## Kaynaklar ve krediler

**Doğukan Çam**

Oyunun genel tasarımını, hikâyesini, bölüm düzenlerini ve oyun mekaniklerini ben belirledim. Çizimlerimi yaparken Aseprite uygulamasını kullandım. Ayrıntılı arka planlar, açılış sahneleri ve bazı ek görsellerin oluşturulmasında kendi çizimlerimi referans vererek ChatGPT’den destek aldım. Böylece kendi çizim tarzımı ve renk paletimi korumayı amaçladım.

Kodların bir kısmını kendim yazdım. Teknik olarak zorlandığım noktalarda ChatGPT ve Codex’ten yardım aldım. Ayrıca ses tasarımı, arayüz çalışmaları ve bazı diyalogların düzenlenmesinde bu araçlardan yararlandım.

Bu projeyi Oyun İçin Programlama dersi kapsamında Platformer 2D Starter Kit’i temel alarak geliştirdim. [Kaynaklar ve lisanslar](CREDITS.md).
