# flutter_app

Struktur dasar aplikasi mobile menggunakan Flutter.

## Struktur Folder

```text
flutter_app/
├── assets/
│   ├── fonts/          # Font kustom
│   └── images/         # Aset gambar
├── lib/
│   ├── main.dart       # Entry point aplikasi
│   ├── models/         # Model/data class
│   ├── screens/        # Halaman UI
│   │   └── home_screen.dart
│   ├── services/       # Logic layanan (API, storage, dll.)
│   └── widgets/        # Widget reusable
├── test/
│   └── widget_test.dart
├── analysis_options.yaml
├── pubspec.yaml
└── README.md
```

## Menjalankan Proyek

1. Pastikan Flutter SDK sudah terpasang.
2. Masuk ke folder proyek:
   ```bash
   cd flutter_app
   ```
3. Install dependency:
   ```bash
   flutter pub get
   ```
4. Jalankan aplikasi:
   ```bash
   flutter run
   ```

## Catatan

- Folder `android/`, `ios/`, dan platform lain dapat dibuat otomatis dengan perintah:
  ```bash
  flutter create .
  ```
  Jalankan perintah tersebut di dalam folder `flutter_app` jika diperlukan.
