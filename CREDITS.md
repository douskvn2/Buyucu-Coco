# Büyücü Coco / Kaynaklar ve krediler

## Tasarım ve geliştirme

Oyunun genel tasarımını ve bölüm düzenlerini ben hazırladım. Oyunun ayrıntılı arka planlarını, açılış sahnelerini ve oyun içinde kullandığım bazı ek görselleri oluştururken ChatGPT’ye Aseprite’ta yaptığım çizimleri referans olarak verdim. Bunu yapmamın sebebi kendi çizim tarzımı ve renk paletimi korumak istememdi.

Oyunun kodlarının bir kısmını kendim yazdım. Daha önce deneyimim olmayan ve teknik olarak zorlandığım kısımlarda ChatGPT ve Codex’ten destek aldım. Ayrıca arayüz tasarımı, ses çalışmaları, oyun testleri ve rapor hazırlama sürecinde de bu araçlardan yararlandım.

Karakterin konuşma portresi ile oyun içindeki ana karakter sprite’ı ayrı dosyalardır. Ekran görüntüleri Godot projesinin çalıştırılmasıyla alındı.

## Altyapı

- [Platformer 2D Starter Kit](https://godotengine.org/asset-library/asset/2201) — Games2Play Studios. Başlangıç projesi ve bulut dokusu. Özgün kitin [MIT lisans bildirimi](LICENSE) korunmuştur. © 2022 Leon Oscar Kidando.
- Kitin [kaynak açıklamasında](https://github.com/AdilDevStuff/2D-Platformer-Starter-Kit) 2B kaynaklar için [Kenney](https://kenney.nl/), sesler için Gdfxr (Sfxr eklentisi) belirtilmiştir. Bu atıflar başlangıç paketine aittir.
- [Godot Engine](https://godotengine.org/license/) 4.7.2 — [MIT](docs/licenses/Godot-LICENSE.txt) ve [üçüncü taraf bildirimleri](docs/licenses/Godot-COPYRIGHT.txt).
- [VT323](https://github.com/google/fonts/tree/main/ofl/vt323) — The VT323 Project Authors, Peter Hull. [SIL Open Font License 1.1](Assets/Fonts/OFL.txt).
- Projenin sesleri Assets/Sound/FX, Assets/Audio ve Assets/Cinematic/lightfall.wav içinde bulunur. Oyun içi karışımı Scripts/AudioManager.gd yönetir.

Başlangıç kitinin MIT bildirimi kit bileşenine aittir. Ek çizimler, sesler ve proje içeriği için bu belgede ayrıca bir yeniden dağıtım lisansı verilmemiştir.
