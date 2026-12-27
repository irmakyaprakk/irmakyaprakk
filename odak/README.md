# Odak 🎯

Görevlerini, alışkanlıklarını ve odak seanslarını tek yerde takip edebileceğin, Flutter ile yazılmış bir verimlilik uygulaması. Tüm veriler cihazda saklanır (offline-first), hesap veya internet gerekmez.

| Bugün | Görevler | Alışkanlıklar | Pomodoro |
|---|---|---|---|
| ![Bugün](screenshots/bugun.png) | ![Görevler](screenshots/gorevler.png) | ![Alışkanlıklar](screenshots/aliskanliklar.png) | ![Pomodoro](screenshots/pomodoro.png) |

## Özellikler

- **Bugün** – Selamlama, günün özeti (açık görev, alışkanlık ilerlemesi, pomodoro sayısı), bugünkü alışkanlıklar ve öncelikli görevler.
- **Görevler** – Öncelik (Düşük/Orta/Yüksek) ve son tarih; gecikenler kırmızı vurgulanır. Açık/Biten/Tümü filtresi, kaydırarak silme + geri alma, dokunarak düzenleme, tamamlananları toplu temizleme.
- **Alışkanlıklar** – Emoji ile alışkanlık ekleme, son 7 günü işaretleme, 🔥 seri (streak) hesabı.
- **Pomodoro** – 25/5/15 dk varsayılan; süreler ayarlanabilir ve kaydedilir. 4 seansta bir uzun mola, titreşim + ses bildirimi, günlük odak dakikası ve toplam istatistik. Sayaç bitiş zamanına göre hesaplandığı için sekme değiştirince sapmaz.
- Açık / koyu / sistem teması, Material 3 tasarım.

## Çalıştırma

```bash
cd odak
flutter pub get
flutter run          # bağlı cihaz veya emülatörde
flutter test         # birim + widget testleri
```

Android APK almak için: `flutter build apk --release`

## Proje yapısı

```
lib/
  main.dart                 # Uygulama, tema, alt navigasyon
  models.dart               # Task, Habit ve PomodoroPhase modelleri
  store.dart                # Durum yönetimi + shared_preferences ile kalıcılık
  widgets/format.dart       # Türkçe tarih biçimlendirme
  screens/
    today_screen.dart
    tasks_screen.dart
    habits_screen.dart
    pomodoro_screen.dart
test/widget_test.dart
```
