# Google Play Store Listing Kit — Useva

## 1. Basic App Information
- **Package Name:** `com.ilhaaam24.useva`
- **Default Language:** English (en-US)
- **App Name (max 30 chars):** `Useva - EXP & PAO Tracker` (25 chars)
- **App Category:** Productivity (or Lifestyle)
- **Free / Paid:** Free (no ads, no in-app purchases)

## 2. Primary Listing — English (en-US)

### Short Description (max 80 chars)
`Track product EXP & PAO dates privately on-device so nothing goes to waste.` (75 chars)

### Full Description
Useva helps you track the shelf life of everyday products—including food, drinks, skincare, cosmetics, and household essentials—so you use them in time instead of throwing them away.

KEY FEATURES:
• Separate EXP & PAO Tracking
Record both the printed expiration date (EXP) and Period After Opening (PAO), such as 6M or 12M. As soon as you open a product, Useva automatically calculates its safe-use deadline.

• Use First Priority
The dashboard highlights items that need attention soonest, complete with countdowns, freshness status, and an Android home screen widget.

• Fast Product Entry
Add items in seconds with Barcode Scan (auto-fills product name and brand), on-device Camera EXP Date Scan (OCR), reusable Product Templates, and Duplicate New Batch.

• Flexible Local Reminders
Customize local notifications for 14, 7, 3, and 1 day before expiry—plus on the day itself—at your preferred reminder time, with separate schedules for EXP and PAO.

• Shopping List & Calendar
Move low or expiring items straight to your Shopping List, share your list as a checklist, and review all upcoming EXP/PAO dates in a monthly calendar view.

• Usage & Waste Insights
Review your used-vs-wasted ratio and estimated value saved on the History screen.

• 100% Local-First & No Login Required
All data stays privately on your device in local SQLite storage. Includes manual JSON backup and restore, plus System, Light, and Dark themes.

### Release Notes (v1.0.0)
Initial release of Useva:
- Track everyday products with separate EXP and PAO deadlines
- Barcode scan lookup and on-device camera EXP date scan (OCR)
- Use First priority dashboard and Android home screen widget
- EXP & PAO calendar, Shopping List, Product Templates, and History usage summary
- Customizable local reminder notifications
- Manual JSON backup & restore, plus Light and Dark mode support

## 3. Optional Secondary Translation — Indonesian (id-ID)

### App Name (maks. 30 karakter)
`Useva - Pantau EXP & PAO` (24 karakter)

### Short Description (maks. 80 karakter)
`Pantau tanggal EXP & PAO produk harian agar tidak terbuang. Privat & cepat.` (75 karakter)

### Full Description
Useva membantu Anda mencatat dan memantau masa pakai produk harian seperti makanan, minuman, skincare, kosmetik, dan kebutuhan rumah tangga agar tidak kedaluwarsa sebelum dipakai.

FITUR UTAMA:
• Pantau EXP & PAO Terpisah
Catat tanggal kedaluwarsa (EXP) sekaligus Period After Opening (PAO) seperti 6M atau 12M. Saat kemasan dibuka, Useva otomatis menghitung batas aman pemakaian.

• Prioritas Pakai Duluan (Use First)
Dashboard menampilkan produk yang perlu segera dipakai duluan lengkap dengan hitung mundur, status kesegaran, dan widget layar beranda.

• Input Super Cepat
Tambah produk dalam hitungan detik dengan Scan Barcode (auto-isi nama & merek), Scan Tanggal EXP lewat kamera (OCR di perangkat), Template Produk, dan Duplikat Batch Baru.

• Pengingat Lokal Fleksibel
Atur jadwal notifikasi H-14, H-7, H-3, H-1, hingga hari H serta jam pengingat pilihan Anda. Pisahkan pengingat EXP dan PAO sesuai kebutuhan.

• Daftar Belanja & Kalender
Pindahkan produk yang hampir habis ke Shopping List, bagikan daftar belanja sebagai checklist, dan lihat seluruh jadwal EXP/PAO di tampilan kalender bulanan.

• Ringkasan Pemakaian & Pemborosan
Pantau rasio produk habis terpakai dibanding yang terbuang beserta estimasi nilainya di halaman Riwayat.

• 100% Local-First & Tanpa Login
Semua data tersimpan aman di perangkat Anda. Dilengkapi export dan import cadangan file JSON serta pilihan tema Sistem, Terang, dan Gelap.

### Release Notes (v1.0.0)
Rilis perdana Useva:
- Pencatatan produk harian dengan pemantauan EXP dan PAO terpisah
- Scan Barcode otomatis dan Scan Tanggal EXP lewat kamera (OCR)
- Dashboard prioritas Pakai Duluan dan Widget Layar Beranda Android
- Kalender EXP & PAO, Daftar Belanja, Template, dan Riwayat dengan ringkasan pemakaian
- Pengingat notifikasi lokal yang dapat diatur jadwal dan waktunya
- Backup & restore file JSON serta dukungan Mode Terang dan Gelap

## 4. Data Safety Form Guide (Play Console)
1. **Does your app collect or share any of the required user data types?**
   Select: **No** (all product data is stored locally on-device; optional barcode lookup sends only the anonymous EAN/UPC code to OpenFoodFacts/OpenBeautyFacts with no personal data).
2. **Is all of the user data collected by your app encrypted in transit?**
   (Only shown if Yes; all optional barcode lookup requests use HTTPS.)
3. **Contains Ads:** **No**
4. **App Access:** **All functionality is available without special access** (no login required).
5. **Target Audience:** **13+ / General Audience** (not designed primarily for children).
6. **Content Rating:** Complete the IARC questionnaire answering **No** to violence, adult content, gambling, and user interaction -> expected rating **Everyone / 3+**.

## 5. Required Graphic Assets Checklist (Play Console)
- **App Icon:** `512 x 512 px` 32-bit PNG (ready: `docs/play_store/play_store_icon_512x512.png`).
- **Feature Graphic:** `1024 x 500 px` PNG (ready: `docs/play_store/feature_graphic_1024x500.png`).
- **Phone Screenshots (6 marketing slides, `1080 x 1920 px` PNG in `docs/play_store/screenshots/phone/`):**
  1. `01_use_first_dashboard.png` — Use First Dashboard & Live Freshness Bar
  2. `02_quick_scan.png` — Fast Input: Barcode & EXP Camera OCR Scan
  3. `03_exp_pao_tracking.png` — Separate EXP & PAO Countdown Tracking
  4. `04_calendar_view.png` — Visual Monthly EXP & PAO Calendar
  5. `05_usage_insights.png` — Usage Insights: Cut Waste & Save Money
  6. `06_dark_mode.png` — True OLED Dark Mode & Local-First Privacy
- **Tablet Screenshots — 7-inch & 10-inch (4 landscape slides, `1920 x 1200 px` PNG in `docs/play_store/screenshots/tablet/`):**
  1. `01_tablet_dashboard.png` — Use First Dashboard
  2. `02_tablet_products.png` — Smart Inventory, Search & Filters
  3. `03_tablet_calendar.png` — EXP & PAO Monthly Calendar
  4. `04_tablet_insights.png` — Usage Insights & Savings
