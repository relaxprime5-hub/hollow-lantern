# Hollow Lantern - demo 0.2 (Godot 4.7.1)

project.godot dosyasını Godot ile aç, F5.

Kontroller
- Klavye: yön tuşları / WASD yürü, Z / Enter seç, X koş / geri, ESC menü
- Dokunmatik: solda joystick (sonuna kadar it: koş), A seç, B koş, II menü

Klasörler
- scripts/        oyun kodu (main, world, maps/, battle, data, touch, pause)
- art/            pixel art (python3 tools/make_art.py üretir)
- audio/          müzik ve ses (lisanslar: CREDITS.txt)

Derleme: export_presets.cfg içinde Web, Windows, Android hazır.
Web için ardından: python3 tools/make_web.py (32 MB dosya sınırı)

Android imzası: aynı anahtarla imzalanan sürüm eskisinin üstüne kurulur.
release.keystore dosyasını sakla (takma ad: hollow, parola ayrı verildi).

Otomatik test:  godot -- --autotest            (hepsini bağışla)
                godot -- --autotest --kill     (hepsini öldür)
                godot --resolution 1560x720 -- --touchtest
