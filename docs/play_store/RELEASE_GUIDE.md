# Panduan Deploy Useva ke Google Play Store

## Langkah 1: Buat Upload Keystore Rilis (Sekali Saja)
Jalankan perintah berikut di terminal (ganti password dan informasi diri Anda):

```bash
keytool -genkey -v \
  -keystore android/app/upload-keystore.jks \
  -keyalg RSA -keysize 2048 -validity 10000 \
  -alias useva
```

> Simpan file `android/app/upload-keystore.jks` dan password-nya di password manager / backup aman. File ini sudah diabaikan oleh `.gitignore` agar tidak pernah ter-commit ke Git.

## Langkah 2: Buat File `android/key.properties`
Salin dari `android/key.properties.example`:

```bash
cp android/key.properties.example android/key.properties
```

Isi dengan password keystore yang baru Anda buat:

```properties
storePassword=PASSWORD_KEYSTORE_ANDA
keyPassword=PASSWORD_KEY_ANDA
keyAlias=useva
storeFile=../app/upload-keystore.jks
```

## Langkah 3: Host Kebijakan Privasi
1. Ubah email kontak di `docs/play_store/privacy_policy.html`.
2. Host file HTML tersebut di URL publik HTTPS (misalnya GitHub Pages, Vercel, Cloudflare Pages, atau Firebase Hosting).
3. Salin URL publiknya untuk dimasukkan ke Play Console -> App Content -> Privacy Policy.

## Langkah 4: Build App Bundle (.aab) Rilis
Pastikan semua tes lulus lalu bangun file `.aab`:

```bash
flutter analyze
flutter test
flutter build appbundle --release
```

Hasil build siap upload ada di:
`build/app/outputs/bundle/release/app-release.aab`

Untuk uji coba instalasi langsung di HP Android sebelum upload:
```bash
flutter build apk --release
```

## Langkah 5: Upload ke Google Play Console
1. Buka [Google Play Console](https://play.google.com/console) -> **Create app**.
2. Isi Store Listing dari `docs/play_store/store_listing.md` dan unggah ikon + screenshot + feature graphic.
3. Lengkapi menu **App content**: Privacy Policy URL, Ads (No), App access (No login), Content rating (IARC), Target audience, Data safety.
4. Aktifkan **Play App Signing** (direkomendasikan Google Play).
5. Upload `app-release.aab` ke track **Internal testing** terlebih dahulu dan tes di perangkat nyata (termasuk Scan Barcode, Scan EXP, Notifikasi Tes, dan Widget Layar Beranda).
6. Untuk akun developer personal baru, lanjutkan ke **Closed testing** (minimal 12 tester opt-in selama 14 hari) sebelum mengajukan akses **Production**.

## Menaikkan Versi untuk Update Berikutnya
Setiap upload baru ke Play Console wajib menaikkan `versionCode` (angka setelah `+`) di `pubspec.yaml`:
- Contoh: `version: 1.0.0+1` -> `version: 1.0.1+2`
