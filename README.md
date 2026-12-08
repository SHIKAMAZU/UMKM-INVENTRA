# INVENTRA

INVENTRA adalah sistem manajemen informasi stok barang toko berbasis web dan mobile. Aplikasi ini membantu admin dan staff mencatat produk, kategori, supplier, pergerakan stok, transaksi penjualan, serta melihat laporan stok secara terpusat.

## Fitur

- Autentikasi JWT dengan role `admin`, `staff`, dan `customer`.
- Dashboard ringkasan produk, stok menipis, transaksi hari ini, dan pesanan pending.
- CRUD kategori, supplier, dan produk beserta gambar berbasis URL/upload.
- Upload gambar produk (lokal atau Cloudinary).
- Stok masuk, stok keluar, penyesuaian stok, dan riwayat pergerakan.
- Transaksi kasir dengan validasi stok dan rollback otomatis.
- Katalog produk, keranjang, dan pesanan online untuk customer.
- Pembayaran manual (transfer, e-wallet, COD), unggah bukti bayar, dan verifikasi admin.
- Pembatalan penjualan/pesanan yang mengembalikan stok.
- Notifikasi pesanan baru, notifikasi stok menipis, dan laporan ringkasan.
- Antarmuka Flutter responsif untuk web dan Android.

## Teknologi

| Lapisan | Teknologi |
|---|---|
| Frontend | Flutter, Dart, Material 3 |
| Backend | Node.js, Express, Zod, JWT |
| Database | PostgreSQL |
| Storage | Cloudinary / folder lokal |
| Deployment | Netlify, Vercel, Aiven |
| Version control | Git dan GitHub |

## Struktur Repository

```text
.
├── backend/          # REST API Express + PostgreSQL (serverless di Vercel)
├── flutter/          # Aplikasi Flutter (web, Android, desktop)
├── docs/             # SRS, diagram, dan panduan deployment
├── render.yaml       # Blueprint alternatif backend Render
├── netlify.toml      # Konfigurasi deploy frontend Netlify
└── README.md
```

## Menjalankan Secara Lokal

### 1. Backend

```powershell
cd backend
npm install
copy .env.example .env
npm run db:init
npm start
```

Sesuaikan `DB_*` dan `JWT_SECRET` di `backend/.env`. API berjalan di `http://localhost:3000` dan health check tersedia di `GET /api/health`.

### 2. Frontend

```powershell
cd flutter
flutter pub get
flutter run -d chrome
```

Untuk menunjuk API lain:

```powershell
flutter run -d chrome --dart-define=API_BASE_URL=http://localhost:3000
```

## Akun Pengujian

| Role | Email | Password |
|---|---|---|
| Admin | `admin@toko.test` | `admin123` |
| Staff | `user@toko.test` | `user123` |
| Customer | Buat melalui registrasi | Ditentukan pengguna |

Akun admin dan staff dibuat oleh `backend/database/seed.sql`. Akun customer dibuat dari layar registrasi dengan role Pembeli. Ganti password dan `JWT_SECRET` sebelum digunakan di lingkungan produksi.

## Pengujian

```powershell
cd backend
npm test

cd ..\flutter
flutter analyze
flutter test
flutter build web --release
```

## Deployment

Panduan lengkap ada di [`docs/DEPLOYMENT.md`](docs/DEPLOYMENT.md). Ringkasan platform:

- Frontend: Netlify — https://silver-cocada-e5a190.netlify.app (aktif).
- Backend: Vercel — https://inventra-stok-api.vercel.app (ter-deploy; environment database perlu diperbarui).
- Database: Aiven for PostgreSQL (host lama tidak dapat di-resolve; perlu service/host baru).
- Gambar produk dan bukti bayar: Cloudinary (fallback folder `uploads` lokal).

Health check backend: https://inventra-stok-api.vercel.app/api/health

> Status terakhir: health check mengembalikan `ENOTFOUND` karena host Aiven lama sudah tidak tersedia. Perbarui environment `DB_*` di Vercel dan jalankan `npm run db:init` pada database baru.

## Dokumentasi

- [`docs/SRS_INVENTRA.docx`](docs/SRS_INVENTRA.docx) — dokumen SRS lengkap.
- [`docs/SRS_INVENTRA.pdf`](docs/SRS_INVENTRA.pdf) — versi PDF.
- [`backend/api.md`](backend/api.md) — daftar endpoint API.
- [`backend/README.md`](backend/README.md) — dokumentasi backend.
- [`flutter/README.md`](flutter/README.md) — dokumentasi aplikasi Flutter.

## Lisensi

Proyek ini dibuat untuk keperluan pembelajaran di SMK Taruna Bhakti.
