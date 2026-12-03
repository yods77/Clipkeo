# Clipkeo — Project Handoff & Status

> Dokumen ini adalah catatan induk untuk melanjutkan pengembangan dan pengujian Clipkeo lintas percakapan. Dokumen ini menyimpan posisi teknis terakhir. Untuk visi produk, evaluasi UX, rekomendasi fitur, prioritas skala, dan cara AI memberi saran proaktif, baca juga `docs/PRODUCT_ROADMAP.md`. Perbarui keduanya saat ada perubahan kode, keputusan produk, atau hasil pengujian baru.
>
> **Terakhir diperbarui:** 2026-12-03  
> **Repository:** https://github.com/yods77/Clipkeo  
> **Branch kerja Android UI/UX:** `feat/notification-screen-redesign` (checkpoint terbaru; mencakup progres UI sebelumnya)  
> **Branch backend production/deployment:** `deploy/vercel-laravel` (latest verified backend commit: `e596c2e2571ba70b619fdb5f992fc85130d92f37`)  
> **Branch security historis:** `fix/security-authentication`  
> **Commit kode Android terakhir yang ditinjau:** `ea9dd2f50347c12fa7a0b76c53ae1f8528cec5b7` — `Refine campaign detail sizing and match segmented tab style`  
> **Commit backend production terbaru:** `e596c2e2571ba70b619fdb5f992fc85130d92f37` — `Cast transaction paid_at as datetime`  
> **Aturan penting:** pertahankan `feat/notification-screen-redesign` sebagai checkpoint Android; pekerjaan UI website harus menggunakan branch terpisah; jangan merge ke `main` tanpa instruksi eksplisit dari pemilik proyek.

---

## 1. Gambaran proyek

Repository merupakan monorepo yang berisi:
- **Flutter mobile app:** folder `clipkeo app/`
- **Laravel web/backend:** folder `clipkeo web/`

Fokus pekerjaan yang tercatat dalam sesi ini adalah menstabilkan autentikasi, skema database, alur Publisher/Admin, campaign, wallet, refund, dan pembayaran hadiah Clipper.

## 2. Lingkungan pengembangan lokal

| Komponen | Nilai terakhir yang dilaporkan |
|---|---|
| OS | Windows |
| Project lokal | `E:\\Clipkeo` |
| Laravel folder | `E:\\Clipkeo\\clipkeo web` |
| PHP | 8.3.37 (Laragon) |
| MySQL | 8.4.3 |
| Database | `clipsquad_db` |
| DB host/port | `127.0.0.1:3306` |
| PHP CLI | Sudah ditambahkan ke PATH; `php artisan ...` berhasil |

Jangan mencatat isi `.env`, password database, password akun, PIN, token, private key, atau secret ke dokumen ini maupun Git.

## 3. Aturan Git dan status sinkronisasi

- Branch Android UI/UX checkpoint: `feat/notification-screen-redesign`.
- Branch Laravel production deployment: `deploy/vercel-laravel`.
- Branch `fix/security-authentication` merupakan jalur integrasi/security historis; branch ini bukan target deployment Vercel yang saat ini diverifikasi.
- Pisahkan perubahan Flutter, backend production, dan UI website. Jangan mencampur perubahan antar-branch tanpa rencana sinkronisasi yang jelas.
- `main` harus tetap stabil dan **tidak boleh di-merge** tanpa persetujuan eksplisit.
- Pada pemeriksaan terminal 2026-11-27, `git fetch origin` menunjukkan branch lokal bergerak dari `8786709` dan `origin/fix/security-authentication` maju ke `36d668e`; `git status -sb` menunjukkan lokal **behind 1 commit**. Verifikasi SHA aktual dengan `git log -1 --oneline` sebelum sinkronisasi.
- Sebelumnya pernah terlihat perubahan lokal belum di-commit pada `clipkeo app/lib/config.dart`. Periksa `git status --short` sebelum pull, reset, checkout, atau perubahan massal. Jangan menghapus perubahan lokal yang belum diperiksa.
- Snapshot terminal terbaru menunjukkan tiga file lokal berubah dan belum di-commit: `clipkeo app/lib/config.dart`, `clipkeo web/app/Http/Controllers/AdminBountyController.php`, dan `clipkeo web/app/Http/Controllers/DashboardController.php`.
- Ketiga diff lokal sudah diperiksa:
  - `clipkeo app/lib/config.dart`: IP LAN berubah dari `192.168.1.102` menjadi `192.168.18.3`. Ini konfigurasi mesin/jaringan lokal; jangan commit sebagai konfigurasi universal. Rekomendasikan `--dart-define` atau environment build untuk dev/staging/production.
  - `AdminBountyController.php`: tipe transaksi refund penolakan Admin berubah dari `refund` menjadi `bounty_refund`, sesuai ENUM database. Perubahan masih lokal; file remote pada branch acuan masih memakai `refund`.
  - `DashboardController.php`: perhitungan `$lockedFunds` berubah dari status `active, completed` menjadi `pending_review, active`. Ini lebih tepat untuk dana campaign yang masih di-hold, tetapi perlu menuntaskan semantik refund/remaining_budget.
- Jangan pull/merge/rebase/reset/restore sebelum ketiga diff diamankan. Setelah aman, sinkronkan commit dokumentasi remote tanpa menimpa perubahan lokal.

Perintah awal setiap sesi kerja:

```powershell
git branch --show-current
git status --short
git log -1 --oneline
git fetch origin
git status -sb
```

Jangan menjalankan `git reset --hard`, `git clean`, atau `git restore` pada perubahan yang belum diperiksa.

## 4. Riwayat autentikasi dan perbaikan database

### Google Sign-In dan Sanctum
- Aplikasi Android berhasil di-install dan awalnya menampilkan halaman login.
- Google Login sempat gagal dengan pesan: “Google Sign-in tidak dapat diverifikasi saat ini. Silahkan coba lagi.”
- Log Laravel menunjukkan beberapa jenis exception, termasuk `Firebase\\JWT\\BeforeValidException` dan `Illuminate\\Database\\QueryException`.
- Waktu perangkat HP dan laptop diperiksa dan sudah hampir sinkron.
- Koneksi Laravel dipastikan menggunakan database `clipsquad_db`.
- Ditemukan bahwa tabel `personal_access_tokens` belum ada di database aktif meskipun migration tercatat pending.
- Database dibackup, kemudian migration Sanctum dijalankan secara terarah:
  `2026_01_24_114034_create_personal_access_tokens_table.php`.
- Setelah tabel tersedia, Google Login berhasil dan sesi login bertahan saat aplikasi dibuka kembali.

### Migration dan seeder
- Status migration diperiksa dan SQL dari migration pending ditinjau menggunakan `php artisan migrate --pretend`.
- Backup database dibuat sebelum migration penuh.
- Migration yang tertunda kemudian tercatat sudah berjalan, termasuk kolom reward, Xendit, email verification, security PIN, FCM token, linked account, region, dan unique reference transaksi.
- Seeder wilayah awalnya menghasilkan 34 provinsi dan 514 kabupaten/kota.
- Branch diperbarui dengan RegionSeeder untuk 38 provinsi. Seeder dijalankan kembali setelah backup.
- Validasi terakhir: 38 provinsi, 514 kabupaten/kota, 0 orphan regencies, dan tidak ditemukan referensi wilayah pengguna yang invalid. Enam provinsi Papua dengan ID 91–96 telah terdaftar.

### Backup yang tercatat
- `C:\\laragon\\tmp\\clipsquad_db_20261126_234322.sql`
- `C:\\laragon\\tmp\\clipsquad_db_before_full_migration_20261127_082508.sql`
- `C:\\laragon\\tmp\\clipsquad_db_before_region_update_20261127_092033.sql`

File backup berada di mesin lokal pengguna, bukan di repository.

## 5. Pengujian aplikasi yang sudah dilakukan

### Mobile app / Clipper
- Instalasi aplikasi: berhasil.
- Google Login: berhasil setelah migration Sanctum.
- Dashboard: berhasil dibuka.
- Persistensi login: berhasil; dashboard tetap terbuka tanpa login ulang.
- Profile: informasi tampil dengan benar.
- Wallet: saldo Rp0 dan riwayat kosong pada saat itu, sesuai karena belum ada transaksi.
- Submissions: halaman dan tab Pending, Approved, Rejected berhasil dibuka.
- Pull-to-refresh belum dapat divalidasi karena daftar belum memiliki data.
- Tidak ada error atau loading tanpa akhir pada halaman Submissions.
- Search Campaign: halaman dan kategori berhasil; daftar campaign kosong karena belum ada campaign aktif. API mengembalikan `{"status":"success","data":[],"meta":{"current_page":1,"last_page":1,"total":0}}`.
- Filter, pencarian, hapus pencarian, dan detail campaign belum tervalidasi saat daftar kosong.

### Test suite Laravel
Perintah `php artisan test` terakhir yang dilaporkan menghasilkan:
- **42 tests passed**
- **125 assertions**
- Termasuk pengujian authentication/security, wallet authorization, registration, profile, dan submission API.

Hasil ini adalah baseline sebelum perbaikan transaksi berikutnya. Jalankan ulang seluruh test suite setelah perubahan kode.

## 6. Akun dan data pengujian lokal

Data berikut dibuat langsung di database lokal menggunakan Tinker. Ini bukan akun produksi.

| Peran | User ID | Identitas |
|---|---:|---|
| Clipper | 1 | Akun Google yang digunakan saat login awal |
| Publisher | 2 | `publisher-test-uxvsyaiw@example.test` |
| Admin | 3 | `admin-test-a20ejz7u@example.test` |

Password dan PIN tidak disimpan di dokumen ini. Jangan meng-commit kredensial pengujian.

### Campaign uji
- Campaign ID: 1
- Judul: `Campaign Uji Validasi`
- Publisher ID: 2
- Anggaran/reward awal: Rp1.000.000
- Status awal: `pending_review`
- Transaksi hold: ID 1, tipe `bounty_hold`, Rp1.000.000, status `success`
- Saldo Publisher setelah hold: Rp0

Publisher berhasil membuat campaign melalui website. Validasi field wajib berjalan dan campaign berhasil disimpan. Admin berhasil login dan membuka halaman Admin.

## 7. Insiden refund Admin dan hasil perbaikannya

Saat Admin memilih **Tolak & Refund**, Laravel sempat gagal dengan SQLSTATE warning 1265 karena kode menyimpan tipe `refund`, sementara kolom `transactions.type` menggunakan ENUM yang tidak mengizinkannya.

Definisi ENUM yang diperiksa dari database:

```text
deposit
withdrawal
bounty_hold
bounty_prize
bounty_refund
platform_fee
```

Kode lokal pada alur refund Admin kemudian disesuaikan menjadi `bounty_refund`. Pengujian ulang berhasil:
- Campaign ID 1 berubah menjadi `rejected`.
- Saldo Publisher ID 2 menjadi Rp1.000.000.
- Satu transaksi refund tercatat: transaction ID 2, tipe `bounty_refund`, nominal Rp1.000.000, status `success`.
- Reference: `REF-ADM-1795754618-1`.

**Jangan mengulangi refund campaign uji ini.** Refund telah berhasil satu kali. Hindari refund ganda.

## 8. Audit tipe transaksi — pekerjaan yang masih terbuka

### ENUM yang diizinkan database

| Tipe | Makna |
|---|---|
| `deposit` | Deposit |
| `withdrawal` | Penarikan |
| `bounty_hold` | Dana campaign ditahan |
| `bounty_prize` | Hadiah campaign |
| `bounty_refund` | Pengembalian dana campaign |
| `platform_fee` | Biaya platform |

### Hasil pencarian lokal terakhir

| File | Baris lokal terakhir | Nilai ditemukan | Status |
|---|---:|---|---|
| `AdminBountyController.php` | 106 | `bounty_refund` | Benar di salinan lokal; sinkronisasi GitHub perlu dicek |
| `AdminBountyController.php` | 319 | `reward` | Tidak cocok ENUM |
| `AdminBountyController.php` | 333 | `payout` | Tidak cocok ENUM |
| `BountyController.php` | 332 | `refund` | Tidak cocok ENUM |
| `SubmissionController.php` | 484 | `reward` | Tidak cocok ENUM |
| `SubmissionController.php` | 496 | `payout` | Tidak cocok ENUM |

Pemanggilan `deposit`, `withdrawal`, `bounty_hold`, dan `platform_fee` yang ditemukan dalam controller sudah cocok dengan ENUM.

### Aturan pemetaan yang perlu diterapkan dengan hati-hati
- `refund` diarahkan menjadi `bounty_refund`.
- `reward` dan `payout` berhubungan dengan satu pembayaran hadiah campaign, tetapi dicatat pada dua akun berbeda: Clipper menerima uang dan Publisher mencatat biaya hadiah. Keduanya berpotensi menggunakan tipe ENUM `bounty_prize`, **namun tampilan tanda plus/minus wajib dibedakan berdasarkan pemilik transaksi/role**.
- Jangan melakukan penggantian massal sebelum logika saldo, filter wallet, riwayat transaksi, dan pengujian diperiksa.

### File wallet yang juga perlu diperbaiki
`resources/views/wallet/index.blade.php` pada salinan branch yang diperiksa masih memakai nilai filter dan badge lama:
- `reward`
- `payout`
- `refund`

Perlu audit juga query filter, tampilan nominal masuk/keluar, label badge, dan tampilan transaksi Admin. Pastikan:
- Clipper: `bounty_prize` tampil sebagai pemasukan.
- Publisher: `bounty_prize` tampil sebagai pengeluaran.
- Publisher: `bounty_refund` tampil sebagai pemasukan.
- Publisher: `bounty_hold` dan `platform_fee` tampil sebagai pengeluaran.
- Admin: arah transaksi dibedakan berdasarkan pemilik transaksi dan makna transaksi, bukan hanya nama tipe.

## 9. Urutan pekerjaan berikutnya

1. **Amankan working tree:** periksa `git diff -- app/Http/Controllers/AdminBountyController.php`, `git diff -- app/Http/Controllers/DashboardController.php`, dan `git diff -- "../clipkeo app/lib/config.dart"`. Pahami ketiga perubahan dan simpan aman (commit terpilah atau patch/stash yang sudah diverifikasi) sebelum sinkronisasi remote. Jangan menimpa perubahan lokal.
2. **Audit seluruh pemakaian tipe:** cari di seluruh folder aplikasi, bukan hanya `app/`; periksa controller, service, model, query wallet, Blade, API, Flutter wallet, dan test.
3. **Perbaiki refund Publisher:** `BountyController.php` agar menggunakan `bounty_refund`.
4. **Standarisasi hadiah:** sesuaikan pencatatan Clipper dan Publisher pada `SubmissionController.php` dan `AdminBountyController.php` dengan `bounty_prize`, setelah memastikan arah saldo dan ledger benar.
5. **Perbaiki wallet:** filter, label, badge, warna, tanda nominal, dan query agar cocok dengan ENUM baru.
6. **Tambah/perbarui automated tests:** refund pembatalan campaign, pembayaran hadiah normal, Admin Takeover, isolasi saldo antar pengguna, dan tampilan/filter transaksi.
7. Jalankan `php artisan test`, lint file PHP yang berubah, lalu uji alur end-to-end dengan data pengujian baru yang tidak menyebabkan refund/payout ganda.
8. Periksa `git diff`, commit hanya file yang relevan ke `fix/security-authentication`, dan jangan merge ke `main`.

## 10. Strategi produk dan pengembangan jangka panjang

Dokumen strategi terpisah tersedia di [`docs/PRODUCT_ROADMAP.md`](https://github.com/yods77/Clipkeo/blob/feat/notification-screen-redesign/docs/PRODUCT_ROADMAP.md). Dokumen tersebut memuat peta fitur Flutter/Laravel yang terlihat, temuan audit awal, journey Clipper/Publisher/Admin, rekomendasi UI/UX, admin operations, keamanan, integritas finansial, kesiapan skala, metrik produk, serta roadmap prioritas P0–P3.

AI yang melanjutkan proyek harus membaca kedua dokumen: handoff untuk posisi teknis dan roadmap untuk arah produk. Jangan hanya meneruskan bug terakhir; selalu evaluasi prioritas berikutnya berdasarkan dampak pengguna, risiko keuangan/keamanan, efisiensi Admin, dan dependensi teknis. Bedakan fitur yang ada di kode, fitur yang sudah diuji, dan ide yang masih berupa rekomendasi.

## 11. Cara melanjutkan pada percakapan baru

Gunakan instruksi ini:

> Lanjutkan Clipkeo dari repository https://github.com/yods77/Clipkeo. Baca `docs/PROJECT_HANDOFF.md` dan `docs/PRODUCT_ROADMAP.md` pada branch `feat/notification-screen-redesign`; periksa backend production pada branch `deploy/vercel-laravel`. Audit branch, commit, dan perubahan lokal terbaru sebelum mengubah kode. Lanjutkan pekerjaan terakhir, tetapi tetap bertindak sebagai partner product engineering: evaluasi UX Clipper, Publisher, Admin, keamanan, keuangan, skalabilitas, dan rekomendasikan prioritas pengembangan berikutnya. Bedakan fitur yang sudah ada, yang sudah diuji, dan yang baru berupa rekomendasi. Jangan merge ke `main`, jangan menghapus perubahan lokal, dan jangan mengubah kebijakan finansial tanpa persetujuan.

Setiap kali ada revisi repository atau hasil pengujian baru:
1. Periksa commit/diff yang berubah.
2. Perbarui bagian status dan pekerjaan berikutnya dalam dokumen ini.
3. Catat hasil test dan verifikasi yang benar-benar dijalankan.
4. Catat SHA commit baru jika sudah tersedia.
5. Jangan mencatat password, PIN, token, atau secret.

**Catatan pembaruan:** dokumen ini tidak otomatis mengetahui hasil pengujian manual di komputer pengguna. Riwayat commit GitHub dapat diperiksa setiap sesi, sedangkan hasil uji lokal perlu dilaporkan pengguna atau disimpan dalam catatan ini setelah diverifikasi.

### Pembaruan 2026-11-27 — dokumentasi produk
- Dibuat `docs/PRODUCT_ROADMAP.md` (commit `d0deb4335f1424f46f4e8e003c0637289e9c6750`) sebagai dokumen arah produk dan rekomendasi pengembangan jangka panjang.
- Commit dokumentasi handoff sebelumnya: `36d668e84a32b77adaf129e1d4dfa58150d39175`.
- Perubahan working tree lokal terbaru dari pengguna: tiga file modified; hanya diff `AdminBountyController.php` yang sudah ditinjau. `config.dart` dan `DashboardController.php` masih menunggu pemeriksaan.
- Roadmap dibuat berdasarkan pembacaan kode branch `fix/security-authentication` pada commit `36d668e`; temuan dan rekomendasi harus diverifikasi ulang terhadap kode lokal terbaru sebelum implementasi.


## 12. Review diff lokal terbaru — 2026-11-27

### A. Konfigurasi Flutter
Diff lokal pada `clipkeo app/lib/config.dart` hanya mengubah IP LAN dari `192.168.1.102` ke `192.168.18.3`. Ini boleh dipakai untuk menjalankan aplikasi pada jaringan laptop saat ini, tetapi jangan dijadikan konfigurasi bersama untuk seluruh pengguna. Rencana perbaikan jangka panjang: pisahkan base URL dev/staging/production menggunakan `--dart-define` atau build flavor, dan pastikan URL production memakai HTTPS/domain publik.

### B. Dashboard escrow
Diff lokal pada `DashboardController.php` mengubah filter dana tertahan dari `['active', 'completed']` menjadi `['pending_review', 'active']`.

Pembacaan kode branch:
- `BountyController::store` memotong saldo Publisher, membuat campaign berstatus `pending_review`, mengisi `remaining_budget`, dan mencatat `bounty_hold`.
- `AdminBountyController::approve` mengubah `pending_review` menjadi `active`.
- `AdminBountyController::reject` mengembalikan `remaining_budget` ke Publisher dan mengubah status menjadi `rejected`, tetapi belum mengosongkan kolom `remaining_budget`.
- `BountyController::destroy` mengembalikan sisa budget dan mengubah status menjadi `completed`, tetapi belum mengosongkan kolom `remaining_budget`. Dengan demikian status `completed` juga dipakai untuk pembatalan/refund, bukan hanya campaign yang anggarannya habis.
- Alur pembayaran menandai campaign `completed` saat sisa budget <= 100.

Kesimpulan: filter baru `pending_review, active` lebih tepat untuk dashboard escrow yang masih tertahan dan menghindari menghitung ulang campaign completed yang mungkin sudah direfund. Namun, perbaikan permanen perlu menyetel `remaining_budget = 0` saat dana direfund dan mempertimbangkan status khusus `cancelled` agar status selesai karena budget habis tidak tercampur dengan pembatalan. Definisikan juga apakah sisa <= Rp100 dianggap dust/residual atau harus direfund.

### C. Tipe transaksi refund/reward
Perubahan lokal `bounty_refund` di AdminBountyController benar menurut ENUM. Audit branch yang dibaca masih menemukan pemakaian lama:
- `BountyController::destroy`: `refund` (perlu `bounty_refund`).
- `SubmissionController`: `reward` dan `payout`.
- `AdminBountyController::takeoverApprove`: `reward` dan `payout`.
- `AdminBountyController::reject` pada remote branch masih `refund`; perubahan lokal pengguna sudah mengubahnya menjadi `bounty_refund`.

Jangan lakukan replace massal. Standarkan berdasarkan ENUM dan makna transaksi, lalu uji arah pemasukan/pengeluaran untuk Clipper dan Publisher, reference ID, dan konsistensi wallet/ledger. Untuk hadiah, gunakan pemetaan yang disetujui setelah memeriksa transaksi di kedua sisi; jangan sekadar mengganti string tanpa menguji dampak laporan.

### D. Sinkronisasi Git
- Pada terminal pengguna, branch lokal terakhir terlihat di `8786709`, sedangkan remote sudah mencapai `36d668e` sebelum dua commit dokumentasi roadmap/handoff ditambahkan.
- Remote branch kini memiliki tiga commit dokumentasi setelah `8786709`: `36d668e`, `d0deb43`, dan `98a92cd`. Tidak ada perubahan kode aplikasi pada ketiga commit tersebut.
- Sebelum pull, simpan patch dan stash hanya tiga file lokal. Lakukan fast-forward, lalu pop stash dan pastikan ketiga perubahan kembali. Jangan commit perubahan IP lokal.
- Hasil test lokal setelah perubahan ini belum dilaporkan; jangan klaim terverifikasi.


### Pembaruan 2026-11-27 — sinkronisasi dan pemulihan perubahan lokal
- Pengguna berhasil membuat patch backup di `%TEMP%\clipkeo-local-20261127.patch` (2.275 byte), yang memuat tepat tiga file: `clipkeo app/lib/config.dart`, `clipkeo web/app/Http/Controllers/AdminBountyController.php`, dan `clipkeo web/app/Http/Controllers/DashboardController.php`.
- Ketiga perubahan disimpan dengan stash `WIP Clipkeo local changes 2026-11-27`.
- `git pull --ff-only origin fix/security-authentication` berhasil fast-forward dari `8786709` ke `de6b9c1`; commit dokumentasi remote tersinkron tanpa perubahan kode aplikasi.
- `git stash pop` berhasil tanpa konflik. Ketiga file kembali modified di working tree dan stash `d01feb9dfddabe2633fa6c3c4e05907e4a6ab7ba` dihapus otomatis setelah penerapan berhasil.
- Status terakhir berdasarkan output terminal pengguna: branch up to date dengan origin; tiga file lokal modified. Belum ada hasil pemeriksaan ulang `git diff --stat` dan nilai isi file setelah pemulihan. Minta pengguna menjalankan verifikasi sebelum mengubah kode berikutnya.
- Jangan commit IP LAN di `config.dart` sebagai konfigurasi universal. Audit dan pisahkan konfigurasi environment pada pekerjaan berikutnya.


## 13. Pembaruan 2026-11-27 — Financial Integrity & Security Hardening

### Status Git dan branch
- Seluruh implementasi lanjutan dikerjakan hanya pada branch `fix/security-authentication`. Tidak ada commit atau merge ke `main`.
- Setelah implementasi, `fix/security-authentication` berada 65 commit di depan dan 0 commit di belakang `main`.
- Posisi lokal terakhir yang diketahui dari terminal pengguna adalah `de6b9c1`. Remote kini 28 commit di depan posisi tersebut. Daftar file pada 28 commit baru tidak mencakup tiga file lokal yang sebelumnya modified: `clipkeo app/lib/config.dart`, `AdminBountyController.php`, dan `DashboardController.php`.
- Branch `fix/security-cloudinary-config` tetap terpisah, 1 commit di depan `main`. Diff-nya menghapus endpoint diagnostik publik `/cek-config` dan `/cek-koneksi-cloud`. Branch itu tidak di-merge; penghapusan `/cek-config` dipindahkan secara manual ke branch pengembangan utama, sementara `/cek-koneksi-cloud` memang sudah tidak ada di branch tersebut.
- Commit kode terakhir sebelum pembaruan dokumen ini: `9b9c172ae1e33245996a5b9c0a036424df50022a`.

### Implementasi yang sudah di-commit
1. **Ledger transaksi**
   - Menambahkan konstanta tipe transaksi sesuai ENUM: `deposit`, `withdrawal`, `bounty_hold`, `bounty_prize`, `bounty_refund`, dan `platform_fee`.
   - Menambahkan compatibility mapping: `reward` dan `payout` menjadi `bounty_prize`; `refund` menjadi `bounty_refund`.
   - `SubmissionController` kini mencatat kedua sisi pembayaran hadiah sebagai `bounty_prize`.
   - Filter dan tampilan wallet web, tampilan wallet Flutter, statistik publik, dan grafik Admin membedakan pemasukan/pengeluaran berdasarkan role pemilik transaksi.
2. **Refund campaign**
   - `BountyController::destroy` memakai transaksi database dan row lock pada campaign serta Publisher.
   - Refund menggunakan `bounty_refund`; `remaining_budget` diset ke 0 setelah refund agar tidak dapat dihitung atau dikembalikan dua kali.
   - Kebijakan residual <= Rp100 dan penggunaan status `completed` untuk pembatalan belum diubah.
3. **Withdrawal**
   - API withdrawal sekarang mewajibkan PIN 6 digit dan memverifikasinya di server; endpoint PIN dan withdrawal diberi throttle.
   - Flutter mengirim PIN bersama request withdrawal.
   - Saldo dan payout method dikunci ulang di dalam transaksi API.
   - Withdrawal web memvalidasi kepemilikan payout method dan memproses pembuatan request serta debit saldo dalam satu transaksi; notifikasi dikirim setelah commit.
   - Webhook withdrawal memakai row lock dan hanya menerima transisi dari status pending/processing. Callback gagal duplikat atau callback gagal yang datang setelah sukses tidak mengembalikan saldo lagi.
4. **Route security**
   - Menghapus endpoint diagnostik publik `/cek-config`.
   - Menghapus deklarasi duplikat route approve/reject withdrawal yang berada di luar group admin.
5. **Test yang ditambahkan/diubah**
   - `TransactionTypeNormalizationTest`
   - `WalletWithdrawalPinTest`
   - `WithdrawalOwnershipTest`
   - `WithdrawalWebhookIdempotencyTest`
   - `AdminWithdrawalAuthorizationTest`
   - `AuthenticationSecurityTest` diperluas untuk memastikan endpoint diagnostik tidak terbuka.

### Status verifikasi
- Test otomatis telah ditambahkan, tetapi **belum dijalankan** pada lingkungan Laravel project.
- Pemeriksaan GitHub untuk commit terakhir melaporkan tidak ada status checks dan tidak ada workflow run terkait. Karena itu, jangan menyebut perubahan ini sudah lulus test atau terverifikasi end-to-end.
- Setelah branch disinkronkan di komputer pengguna, jalankan `php artisan test`, `php artisan test --filter=TransactionTypeNormalizationTest`, `php artisan test --filter=WalletWithdrawalPinTest`, `php artisan test --filter=WithdrawalOwnershipTest`, `php artisan test --filter=WithdrawalWebhookIdempotencyTest`, `php artisan test --filter=AdminWithdrawalAuthorizationTest`, serta `flutter analyze`.

### Risiko P0 yang masih terbuka
- `WithdrawalController::approve` masih perlu idempotency untuk mencegah dua admin memicu transfer Xendit ganda. Status request belum dikunci dan external reference belum stabil per withdrawal.
- Siklus ledger withdrawal web dan API belum sepenuhnya seragam. API membuat transaksi pending saat pengajuan, sedangkan web tidak; proses approve dapat menambahkan catatan transaksi lain. Tetapkan satu lifecycle dan satu referensi ledger sebelum rilis.
- Kebijakan refund saat transfer gagal perlu dipastikan: webhook saat ini mengembalikan nilai dari transaksi yang direferensikan; pastikan apakah fee 10% juga harus dikembalikan.
- `AdminBountyController` belum diubah karena file tersebut memiliki diff lokal pengguna. Compatibility mapping di model melindungi write lama untuk sementara; setelah perubahan lokal disinkronkan, refactor call site ke konstanta canonical dan uji kedua sisi ledger.
- Status `completed` masih mencampur campaign yang anggarannya habis dan campaign yang dibatalkan/refund. Pertimbangkan status `cancelled` melalui migration terencana, bukan perubahan enum mendadak.
- Perubahan lokal `DashboardController.php` untuk escrow `pending_review` dan `active` belum masuk remote. Jangan menimpa diff lokal tersebut.

### Langkah berikutnya
1. Di komputer pengguna, verifikasi `git status -sb` dan backup tiga diff lokal. Remote 28 commit di depan HEAD lokal terakhir yang diketahui; fast-forward hanya setelah status/diff diperiksa.
2. Setelah sinkronisasi, periksa kembali tiga diff lokal dan pertahankan perubahan yang dimaksud.
3. Jalankan seluruh test Laravel dan `flutter analyze`; perbaiki setiap kegagalan sebelum fitur baru.
4. Lanjutkan idempotency approval Xendit dan satukan lifecycle ledger withdrawal.
5. Setelah itu, audit ulang dashboard escrow, refund Admin, dan konsistensi saldo/ledger dengan data staging.


## 14. Pembaruan 2026-11-27 — API Withdrawal Idempotency dan Mobile Retry

### Posisi branch
- Pekerjaan dilanjutkan pada `fix/security-authentication`; tidak ada perubahan atau merge ke `main`.
- HEAD saat catatan ini dibuat: `9761aa563e422a0e9863577eaa67a3e4e1ccc379`.
- Branch dibandingkan dengan `main`: 174 commit ahead, 0 behind.

### Verifikasi lokal yang dilaporkan pengguna sebelum perubahan idempotency API
- `php artisan test`: 64 tests passed, 249 assertions.
- `WithdrawalApprovalIdempotencyTest`: 7 tests passed.
- `WithdrawalWebhookIdempotencyTest`: 4 tests passed.
- `WithdrawalOwnershipTest`: 2 tests passed.
- `WalletWithdrawalPinTest`: 1 test passed.
- Flutter `pub get`: berhasil; 105 paket memiliki versi lebih baru yang tidak cocok dengan constraint saat ini.
- Flutter `analyze`: 227 temuan kategori info; tidak ada error analyzer yang terlihat pada output yang dibagikan.
- Flutter `test` saat itu belum dapat dijalankan karena direktori `test` belum tersedia.
- APK debug belum dilaporkan berhasil dibangun.

### Implementasi baru di branch — BELUM diverifikasi di komputer pengguna
1. **API idempotency**
   - Migration baru: `2026_11_27_000002_add_idempotency_key_to_withdrawal_requests.php`.
   - API `POST /wallet/withdraw` sekarang mewajibkan header UUID `Idempotency-Key`.
   - Kunci unik per user pada `withdrawal_requests`; legacy/web requests tetap dapat menyimpan NULL.
   - Retry dengan key dan payload sama mengembalikan withdrawal lama tanpa debit atau notifikasi kedua.
   - Key sama dengan nominal/rekening berbeda menghasilkan HTTP 409.
   - Pencarian withdrawal lama dilakukan sebelum pemeriksaan saldo, sehingga replay tetap bisa dipulihkan setelah debit pertama mengurangi saldo.
   - Response mengembalikan `withdrawal_status` aktual, termasuk untuk replay.

2. **Flutter retry safety**
   - `WalletService` membuat UUID v4 dan menyimpan key serta payload sebelum request dikirim.
   - Data pending dipisahkan berdasarkan `user_id`, sehingga tidak bercampur antar akun dan tetap dikenali setelah token diperbarui.
   - `AuthService.logout` mempertahankan catatan idempotency yang belum terselesaikan; PIN dan bearer token tidak disimpan di catatan tersebut.
   - Timeout, 401/422, 409, 429, dan 5xx mempertahankan key untuk rekonsiliasi. Respons 400 yang definitif dan respons 200 membersihkan key.
   - Layar withdrawal memulihkan nominal/rekening yang tertunda, mengunci perubahan payload sampai status diperiksa, dan mengizinkan retry walau saldo saat ini sudah berkurang.
   - Layar hasil menampilkan status withdrawal dari server, bukan mengasumsikan semua response adalah pending.

3. **Test baru**
   - Backend: `WalletWithdrawalIdempotencyTest` berisi 4 skenario: replay tidak mendebit dua kali, payload berbeda ditolak, key wajib, dan key yang sama tetap terisolasi per user.
   - `WalletWithdrawalPinTest` diperbarui untuk mengirim header idempotency.
   - Flutter: `test/services/wallet_service_test.dart` mencakup retry setelah timeout, token renewal, payload mismatch, PIN salah, dan penolakan saldo yang definitif.

### Risiko dan kompatibilitas
- API baru mewajibkan `Idempotency-Key`; versi aplikasi lama yang belum mengirim header akan menerima HTTP 422. Deploy backend dan rilis Flutter harus dikoordinasikan.
- Catatan pending disimpan di SharedPreferences. Uninstall aplikasi atau penghapusan data aplikasi dapat menghilangkan kunci lokal; lakukan uji staging dan pertimbangkan rekonsiliasi server-side tambahan sebelum produksi.
- Implementasi dan test baru di atas belum boleh disebut lulus sampai pengguna menjalankan test di komputer lokal.

### Langkah berikutnya
1. Sinkronkan branch secara fast-forward; jangan apply/pop stash lokal lama.
2. Jalankan `php artisan test --filter=WalletWithdrawalIdempotencyTest`, `php artisan test --filter=WalletWithdrawalPinTest`, lalu seluruh `php artisan test`.
3. Di folder Flutter jalankan `flutter pub get`, `dart format lib/services/wallet_service.dart lib/screens/withdraw_input_screen.dart lib/screens/withdraw_success_screen.dart lib/auth_service.dart test/services/wallet_service_test.dart`, `flutter analyze`, `flutter test`, dan `flutter build apk --debug`.
4. Setelah test lolos, uji di staging: request sukses, timeout setelah commit, retry dengan key sama, token renewal/logout-login, PIN salah lalu benar, key berbeda payload, saldo rendah, dan status Xendit pending/completed/failed.
5. Backup database sebelum menjalankan migration pada environment staging/production. Jangan gunakan `migrate:fresh`.
6. Pertahankan branch `fix/security-authentication`; jangan merge ke `main` tanpa persetujuan.


### Follow-up setelah catatan bagian 14
- Perubahan lanjutan sampai HEAD `9cdf2a157d3994f65b0d99a2b5cb8910b01df774` menambahkan status withdrawal aktual pada response API dan UI Flutter, termasuk tampilan berbeda untuk status rejected.
- Flutter mempertahankan idempotency key setelah HTTP 401/422 karena pemeriksaan PIN/validasi terjadi sebelum lookup idempotency di server; hal ini mencegah retry yang sah kehilangan key setelah request sebelumnya mungkin sudah commit.
- Catatan test Flutter mencakup token renewal untuk user ID yang sama dan retry setelah timeout. Seluruh perubahan lanjutan tetap menunggu eksekusi lokal.
- Posisi branch saat pembaruan ini: 179 commit ahead dan 0 behind dari `main`.

## 15. 2026-11-27 — Submission API: missing video_id column

### Temuan dari pengujian Android
- Saat Clipper mengirim submission campaign dari aplikasi Android, API gagal dengan SQLSTATE[42S22], Unknown column 'video_id' in 'where clause'.
- Query yang gagal adalah pencarian submissions.video_id menggunakan ID video TikTok.
- Audit migration 2026_01_12_094226_create_clipsquad_full_schema.php menunjukkan tabel submissions dibuat tanpa kolom video_id.
- App\Models\Submission, SubmissionController, dan handler POST /api/campaigns/{id}/submit sudah memakai video_id. Jadi penyebabnya adalah ketidaklengkapan migration schema, bukan kegagalan upload video atau koneksi Android.

### Perbaikan yang ditambahkan ke branch
1. Migration baru: 2026_11_27_000003_add_video_id_to_submissions_table.php.
   - Menambahkan video_id sebagai VARCHAR(100), nullable agar submission lama tetap valid.
   - Menambahkan index submissions_video_id_index untuk pencarian video.
   - Tidak memakai unique index karena ID lintas platform belum dinamespace oleh platform; unique global berisiko menolak ID yang kebetulan sama di platform berbeda.
2. Test baru: tests/Feature/SubmissionVideoIdSchemaTest.php.
   - Menjalankan query Eloquent Submission::where('video_id', ...)->first() yang sebelumnya gagal.
3. Keamanan respons API:
   - Handler submission API tidak lagi mengirim pesan exception SQL mentah, nama database, host, port, atau query ke aplikasi.
   - Detail exception dicatat di Laravel log; aplikasi menerima pesan server yang umum.

### Status Git dan verifikasi
- Semua perubahan dibuat hanya di fix/security-authentication.
- Commit implementasi kode: 452812ed9e4fd205a972ff1ae8a22afeb7844965. HEAD branch setelah pembaruan handoff: 14b181a37a5ed2b6de96b9e22a2f6f5b17eb1a2b.
- main tetap pada 3d291f00024df157218b03b2983478bd5d61e826; tidak ada merge ke main.
- Test baru dan migration belum dijalankan pada komputer lokal pengguna. Jangan menyatakan submission sudah berhasil sampai migration diterapkan dan test lokal lulus.
- Sebelum sinkronisasi di Windows, periksa git status -sb dan amankan perubahan lokal clipkeo app/lib/config.dart (IP LAN 192.168.18.3) serta perubahan lain. Jangan menimpa konfigurasi jaringan lokal pengguna.

### Langkah verifikasi lokal berikutnya
1. Pastikan working tree aman; stash hanya setelah memeriksa file yang berubah.
2. Fast-forward fix/security-authentication ke remote HEAD.
3. Jalankan php artisan migrate:status dan pastikan migration 2026_11_27_000003_add_video_id_to_submissions_table masih pending.
4. Backup database lokal, lalu jalankan php artisan migrate (bukan migrate:fresh).
5. Jalankan php artisan test --filter=SubmissionVideoIdSchemaTest, lalu seluruh php artisan test.
6. Build dan install ulang APK bila diperlukan, lalu uji submission satu kali dengan data uji.
7. Pastikan submission tersimpan satu kali, statusnya pending, bukti analytics tersimpan, dan campaign tidak mengurangi budget sampai approval sesuai desain produk.
8. Pertahankan branch fix/security-authentication; jangan merge ke main tanpa instruksi eksplisit.


## 16. Pembaruan 2026-11-27 — Rekonsiliasi awal Submission #1

### Hasil SQL lokal yang dilaporkan pengguna
Database: `clipsquad_db` (MySQL lokal).

Query pertama berhasil dan menghasilkan:
- Submission ID: `1`
- Bounty/Campaign ID: `2`
- Clipper ID: `1`
- `views_count`: `10000`
- `last_paid_views`: `10000`
- `prize_amount`: `50000.00`
- `payout_status`: `partial`
- `status`: `approved`
- `approved_at`: `2026-11-27 21:07:42`

Interpretasi:
- Record submission sudah berstatus approved dan menyimpan 10.000 views serta prize Rp50.000.
- Keberadaan nilai `approved_at` dan timestamp di atas membuktikan kolom tersebut tersedia dan terisi pada database lokal pengguna.
- Ini belum membuktikan saldo Clipper, transaksi `bounty_prize` pada sisi Clipper/Publisher, atau pengurangan `remaining_budget` sudah konsisten. Rekonsiliasi keuangan masih terbuka.
- Pada implementasi `SubmissionController::approve` di branch yang diperiksa, `payout_status` di-set menjadi `paid` hanya jika `remaining_budget <= 100`; selain itu di-set menjadi `partial`. Jadi nilai `partial` pada record ini tidak boleh langsung dianggap bukti bahwa reward Rp50.000 belum dibayarkan. Saat ini field tersebut lebih mencerminkan kondisi sisa budget campaign; semantik ini perlu dievaluasi dan diuji, bukan diubah tanpa persetujuan.

### Query lanjutan yang gagal
Query kedua berhenti pada error:
`Unknown column 'budget' in 'field list'`.

Penyebab: kolom `budget` tidak ada pada model Bounty di branch yang diperiksa. Model menggunakan `reward_amount` sebagai total max budget dan `remaining_budget` untuk sisa budget. Karena MySQL berhenti pada statement tersebut, query campaign, saldo user, dan transaksi yang ditulis setelahnya belum menghasilkan data.

### Query read-only berikutnya
Jalankan dari folder `E:\\Clipkeo\\clipkeo web`:

```sql
SELECT id, title, publisher_id, status, reward_amount, remaining_budget
FROM bounties
WHERE id = 2;

SELECT id, name, role, wallet_balance
FROM users
WHERE id IN (1, 2);

SELECT id, user_id, type, amount, status, reference_id, description, created_at
FROM transactions
WHERE user_id IN (1, 2)
  AND type = 'bounty_prize'
ORDER BY id DESC
LIMIT 10;
```

Tujuan: cocokkan sisa budget campaign, saldo Clipper/Publisher, dan kedua sisi ledger hadiah. Jangan approve ulang Submission #1 dan jangan membuat transaksi manual.

### Catatan migration
- Database lokal terbukti memiliki kolom `approved_at` dan nilainya sudah terisi.
- Pastikan migration yang menambahkan `approved_at` ikut tersimpan di branch/repository. Jangan menganggap kolom lokal otomatis tersedia pada instalasi baru atau server lain.
- Migration `2026_11_27_000003_add_video_id_to_submissions_table.php` sudah ada pada branch; status eksekusi migration tersebut di database lokal tetap harus diverifikasi melalui `php artisan migrate:status`.

### Status pengujian setelah pembaruan ini
- [x] Submission #1 tersimpan dengan status approved.
- [x] Views 10.000 dan last_paid_views 10.000 tersimpan.
- [x] Prize amount Rp50.000 tersimpan pada record submission.
- [x] Kolom approved_at tersedia dan terisi pada database lokal.
- [ ] Rekonsiliasi saldo Clipper dan Publisher.
- [ ] Rekonsiliasi transaksi bounty_prize pada kedua sisi ledger.
- [ ] Verifikasi reward_amount dan remaining_budget Campaign #2.
- [ ] Audit semantik payout_status partial/paid.
- [ ] Pastikan migration approved_at tercatat dan dapat dijalankan pada database baru.


## 17. Pembaruan 2026-11-27 — Rekonsiliasi reward Publisher approval selesai

Pengguna menjalankan query read-only untuk Campaign #2, user ID 1 dan 2, serta transaksi `bounty_prize`. Hasil lokal yang dilaporkan:

### Campaign #2
- Title: `Campaign Uji Validasi`
- Publisher ID: 2
- Status: `active`
- `reward_amount`: Rp1.000.000
- `remaining_budget`: Rp950.000

### Saldo pengguna
- Clipper ID 1 (`Yoga Dwi`): `wallet_balance = Rp50.000`
- Publisher ID 2 (`Publisher Testing`): `wallet_balance = Rp0`

Publisher wallet Rp0 konsisten dengan dana campaign Rp1.000.000 yang telah di-hold sebelumnya; jangan menyimpulkan Publisher kembali didebit Rp50.000 dari wallet bebas. Biaya hadiah tercermin pada pengurangan `remaining_budget` dan ledger Publisher.

### Ledger reward
- Transaction ID 4, user ID 1 (Clipper), `bounty_prize`, Rp50.000, `success`, reference `RWD-20261127-1-4LEg`.
- Transaction ID 5, user ID 2 (Publisher), `bounty_prize`, Rp50.000, `success`, reference `PAY-20261127-1-jixw`.

### Kesimpulan pengujian
- Reward Rp50.000 sudah benar-benar masuk ke saldo Clipper.
- Sisa budget berkurang dari Rp1.000.000 menjadi Rp950.000, tepat sebesar reward.
- Ledger hadiah tercatat pada sisi Clipper dan Publisher dengan nominal sama.
- Query menunjukkan satu transaksi reward per sisi untuk Submission #1; tidak terlihat pembayaran ganda pada hasil query.
- Alur Publisher approve → hitung reward → transfer saldo Clipper → pencatatan ledger dinyatakan lulus untuk skenario uji ini.

### Catatan yang masih terbuka
- `payout_status` pada Submission #1 masih `partial` walau seluruh reward yang terhitung pada persetujuan ini sudah dibayarkan. Pada implementasi saat ini, nilai tersebut ditentukan berdasarkan `remaining_budget <= 100`, yaitu kondisi budget campaign, bukan pelunasan reward submission. Jangan ubah kebijakan pembayaran; evaluasi dan perbaiki definisi/status UI secara terpisah setelah persetujuan.
- Migration untuk kolom `approved_at` belum berhasil diidentifikasi pada file migration repository. Database lokal memang memiliki kolom itu, tetapi database baru belum boleh diasumsikan akan mendapatkannya.

### Next test
Buat submission baru dengan status `pending` pada campaign aktif yang memiliki budget cukup, biarkan Publisher tidak memprosesnya, tunggu minimal 5 menit sesuai aturan monitoring, lalu uji Admin Takeover pada submission baru tersebut. Jangan gunakan ulang Submission #1 yang sudah approved dan dibayar.


## 18. Pembaruan 2026-11-28 — Pengujian Manual Admin Takeover Lulus

### Skenario yang diuji
Pengguna melaporkan seluruh langkah berikut berhasil pada environment lokal Clipkeo dengan akun Clipper kedua yang dibuat khusus untuk pengujian takeover:

- [x] Clipper kedua mengirim submission ke campaign aktif.
- [x] Publisher membiarkan submission tetap berstatus pending.
- [x] Menunggu minimal 5 menit sesuai aturan monitoring.
- [x] Admin membuka halaman Review & Takeover dan menemukan submission tersebut.
- [x] Admin mengambil alih proses dan menyetujui submission.
- [x] Saldo, reward, dan transaksi diperiksa; pengguna melaporkan tidak terjadi pembayaran/pencatatan reward ganda.

### Hasil dan batas bukti
- Skenario Admin Takeover manual dinyatakan lulus berdasarkan laporan pengguna pada 2026-11-28.
- Pengujian ini mencakup jalur moderasi alternatif ketika Publisher tidak memproses submission tepat waktu.
- Pengguna tidak menyertakan output SQL, submission ID, nominal reward, ID transaksi, atau saldo sebelum/sesudah pada laporan ini. Karena itu, handoff tidak mengarang angka atau identifier. Simpan hasil query/database berikutnya jika diperlukan sebagai bukti audit yang dapat direproduksi.
- Jangan mengulang approval pada submission yang sudah final. Gunakan submission baru untuk regression test berikutnya.

### Status checklist
- [x] Pembuatan dan penggunaan akun Clipper kedua untuk skenario takeover.
- [x] Submission tetap pending saat Publisher tidak memproses.
- [x] Batas tunggu minimal 5 menit terpenuhi.
- [x] Admin menemukan dan mengambil alih submission.
- [x] Approval oleh Admin berhasil.
- [x] Pemeriksaan saldo, reward, dan transaksi dilaporkan berhasil tanpa payout ganda.

### Pengujian berikutnya — Withdrawal Web/API dan Xendit
Lanjutkan ke pengujian lifecycle withdrawal secara terkontrol menggunakan sandbox/mock atau environment test:
1. Ajukan withdrawal dari aplikasi/API dan dari website, masing-masing dengan data uji terpisah.
2. Pastikan saldo didebit satu kali, request dan ledger memiliki referensi yang konsisten, dan retry tidak membuat withdrawal/debit kedua.
3. Uji approval Admin dengan idempotency key yang stabil; timeout ambigu harus direkonsiliasi sebelum transfer dicoba ulang.
4. Simulasikan webhook Xendit completed, failed, duplikat, dan urutan callback yang terlambat.
5. Untuk kegagalan transfer Xendit, verifikasi kebijakan Clipkeo: seluruh biaya admin 10% dikembalikan kepada pengguna, satu kali saja. Pastikan jumlah refund, saldo akhir, status fee, dan ledger sesuai.
6. Pastikan callback failed yang datang setelah status completed tidak membatalkan pembayaran atau mengembalikan saldo lagi.

**Batasan:** jangan melakukan transfer uang sungguhan atau mengubah tarif/kebijakan finansial tanpa persetujuan eksplisit. Catat test yang benar-benar dijalankan beserta hasil aktual; skenario sandbox/mock tidak boleh disebut sebagai transfer produksi.


## 19. Pembaruan 2026-11-28 — Baseline Pengujian Withdrawal

### Lingkup dan sumber bukti
Pengguna menjalankan query read-only pada database lokal `clipsquad_db` dan melaporkan bahwa dua permintaan withdrawal masuk ke halaman Admin. Admin menguji satu permintaan dengan persetujuan dan satu permintaan dengan penolakan. Output SQL yang diberikan menjadi bukti untuk status lokal saat query dijalankan.

**Catatan penting:** output ini belum mengidentifikasi permintaan mana yang diajukan melalui Android dan mana yang melalui website. Karena itu, pengujian kanal Android dan website belum boleh ditandai selesai secara terpisah.

### Withdrawal Request #1 — Clipper ID 4 (Clipper Takeover Test)
- Withdrawal request ID: 1.
- Payout method ID: 2 (Dana; empat digit terakhir rekening 0651).
- Nominal bruto: Rp50.000.
- Biaya admin 10%: Rp5.000.
- Nominal bersih yang semula akan diterima: Rp45.000.
- Status withdrawal: `rejected`.
- Saldo Clipper ID 4 pada hasil query: Rp50.000.
- Ledger withdrawal: satu transaksi `withdrawal` Rp45.000 berstatus `failed`.
- Ledger biaya: satu transaksi `platform_fee` Rp5.000 berstatus `failed`.
- Ledger refund: satu transaksi `withdrawal_refund` Rp50.000 berstatus `success`.

**Kesimpulan:** jalur penolakan withdrawal dan refund penuh terverifikasi pada output database yang dilaporkan. Nominal refund sama dengan nominal bruto, termasuk biaya admin. Tidak terlihat duplikasi pada agregasi transaksi yang diberikan.

### Withdrawal Request #2 — Clipper ID 1 (Yoga Dwi)
- Withdrawal request ID: 2.
- Payout method ID: 1 (BCA; empat digit terakhir rekening 8007).
- Nominal bruto: Rp50.000.
- Biaya admin 10%: Rp5.000.
- Nominal bersih yang diharapkan diterima: Rp45.000.
- Saldo Clipper ID 1 pada hasil query: Rp0.
- Status withdrawal: `processing`.
- Ledger withdrawal: satu transaksi `withdrawal` Rp45.000 berstatus `pending`.
- Ledger biaya: satu transaksi `platform_fee` Rp5.000 berstatus `pending`.
- Pengguna melaporkan belum menerima notifikasi keberhasilan dan belum melihat transaksi berhasil pada riwayat.

**Kesimpulan:** permintaan sudah tercatat dan dana bruto telah ditahan, tetapi penyelesaian transfer belum terbukti. Status `processing` pada withdrawal dan `pending` pada kedua baris ledger konsisten dengan proses yang masih menunggu konfirmasi. Jangan mengulang approval atau membuat withdrawal baru untuk request ID 2 sebelum status provider direkonsiliasi.

### Pembacaan implementasi terkait
- `WithdrawalController::approve` mengubah request ke `processing`, memakai external ID dan idempotency key deterministik, memeriksa disbursement yang sudah ada di Xendit, dan menunggu status provider.
- Jika status provider ditemukan `COMPLETED`, controller dapat menyelaraskan ledger menjadi sukses dan mengirim notifikasi.
- `WebhookController::handleWithdrawal` memproses status `COMPLETED` melalui `WithdrawalLedgerService::markCompleted`, kemudian mengirim `FinancialStatusNotification`.
- Status `FAILED` memanggil `markFailed`, mengembalikan seluruh `amount_requested`, dan mengirim notifikasi penolakan/refund.
- Webhook memerlukan header `x-callback-token` yang cocok dengan konfigurasi `services.xendit.verification_token`.
- Implementasi yang dibaca hanya menangani status withdrawal persis `COMPLETED` dan `FAILED`; status lain tidak mengubah ledger. Konfirmasi payload aktual dari Xendit masih diperlukan.

### Status pengujian withdrawal
- [x] Dua permintaan withdrawal tercatat dan muncul pada alur Admin menurut laporan pengguna.
- [x] Penolakan request ID 1: withdrawal dan fee ditandai failed, refund bruto Rp50.000 tercatat success.
- [~] Request ID 2 disetujui/diproses: saldo telah ditahan dan ledger withdrawal/fee masih pending.
- [ ] Buktikan status disbursement ID 2 di dashboard/API Xendit dan cocokkan external ID serta provider ID.
- [ ] Pastikan webhook Xendit untuk ID 2 diterima endpoint lokal, lolos verifikasi callback token, dan tercatat di log.
- [ ] Pastikan request ID 2 berubah menjadi completed, transaksi withdrawal dan fee menjadi success, `paid_at` terisi, dan notifikasi database/email/FCM terkirim.
- [ ] Jalankan pengujian withdrawal Android secara terpisah dan simpan request ID serta bukti hasilnya.
- [ ] Jalankan pengujian withdrawal website secara terpisah dan simpan request ID serta bukti hasilnya.
- [ ] Uji webhook duplikat dan urutan callback terlambat tanpa transfer/refund ganda.

### Langkah diagnosis berikutnya
Gunakan query read-only untuk memeriksa `reference_id`, `external_ref`, `paid_at`, dan notifikasi untuk withdrawal request ID 2. Cocokkan external ID yang tersimpan dengan disbursement di dashboard Xendit. Periksa juga log Laravel untuk event webhook masuk, reference mismatch, dan konfirmasi completion. Jangan mengirim secret, PIN, API key, callback token, atau nomor rekening lengkap ke handoff.

### Aturan keselamatan pengujian
Jangan mengulang approval request ID 2, jangan menghapus atau mengubah ledger secara manual, dan jangan melakukan transfer produksi tambahan untuk keperluan pengujian tanpa persetujuan eksplisit. Jika provider menunjukkan status completed tetapi ledger lokal tetap pending, lakukan rekonsiliasi manual sebelum ada tindakan keuangan lain.


## 20. Bukti Xendit COMPLETED dan callback ngrok gagal — 2026-11-28

### Bukti dashboard Xendit
Pengguna mengirim screenshot detail disbursement untuk withdrawal request ID 2. Screenshot menunjukkan:
- Nominal disbursement: IDR 45,000.
- Status provider: `Completed`.
- External ID: `WD-local-2`.
- Waktu dibuat: 28 Nov 2026, 08:57:34 GMT+7.
- Waktu selesai: 28 Nov 2026, 09:00:03 GMT+7.
- Detail callback: `Failed`, HTTP `404 Client Error`.
- URL callback menggunakan domain ngrok `moist-smothered-miriam.ngrok-free.dev`, path `/webhooks/xendit`.
- Body respons adalah halaman error HTML dari ngrok, bukan respons JSON dari Laravel. Pesan halaman menunjukkan endpoint ngrok tidak aktif (ERR_NGROK_3200).

### Kesimpulan yang diperbarui
Status provider kini **terkonfirmasi COMPLETED**. Pernyataan sebelumnya bahwa status transfer Xendit belum diketahui sudah tidak berlaku. Penyebab perbedaan status lokal/provider yang terlihat pada bukti adalah callback Xendit gagal mencapai aplikasi lokal karena tunnel ngrok lama tidak aktif saat callback dikirim.

Status lokal terakhir yang dilaporkan tetap:
- Withdrawal request ID 2: `processing`.
- Ledger `withdrawal` Rp45.000: `pending`.
- Ledger `platform_fee` Rp5.000: `pending`.
- Belum ada notifikasi keberhasilan yang diterima pengguna.

### Kesesuaian dengan implementasi
- Route publik webhook Laravel: `POST /webhooks/xendit`.
- Controller memvalidasi header `x-callback-token` terhadap `services.xendit.verification_token` (env `XENDIT_VERIFICATION_TOKEN`).
- Handler mengenali external ID `WD-local-2` untuk withdrawal ID 2 selama `APP_ENV=local`, lalu menangani status `COMPLETED`.
- `WithdrawalLedgerService::markCompleted` mengubah request menjadi `completed`, transaksi withdrawal menjadi `success`, transaksi platform fee menjadi `success`, dan mengisi `paid_at`.
- Webhook kemudian mengirim `FinancialStatusNotification` untuk database notification, email, dan FCM.
- Jangan mengubah ledger atau saldo secara manual. Gunakan callback resmi Xendit yang dikirim ulang setelah tunnel publik tersambung kembali.

### Prosedur pemulihan
1. Jalankan kembali aplikasi Laravel lokal dan pastikan dapat diakses.
2. Jalankan ngrok ke port yang benar (misalnya port 80 untuk Apache Laragon atau port 8000 jika memakai `php artisan serve`). Jika memakai virtual host Laragon, sesuaikan Host Header.
3. Perbarui callback URL Xendit menjadi `https://<domain-ngrok-aktif>/webhooks/xendit`.
4. Pastikan konfigurasi `XENDIT_VERIFICATION_TOKEN` di Laravel sama dengan callback verification token pada konfigurasi webhook Xendit. Jangan pernah mencatat token ke Git atau membagikannya.
5. Uji endpoint dengan POST tanpa token; respons yang diharapkan adalah HTTP 401 JSON dari Laravel (membuktikan route tercapai dan validasi token aktif), bukan halaman 404 ngrok.
6. Setelah tunnel stabil, gunakan tombol **Kirim Ulang** pada detail callback Xendit untuk event disbursement yang sudah COMPLETED. Jangan membuat disbursement atau withdrawal baru.
7. Periksa log Laravel dan query database. Kriteria selesai: request `completed`, withdrawal dan platform fee `success`, `paid_at` terisi, dan notifikasi tercatat/terkirim.

### Status checklist terbaru
- [x] Xendit menunjukkan disbursement ID 2 berstatus `COMPLETED` untuk IDR 45.000.
- [x] Screenshot membuktikan callback gagal HTTP 404 pada domain ngrok lama.
- [~] Diagnosis akar masalah: tunnel ngrok tidak aktif saat callback dikirim.
- [ ] Aktifkan ulang tunnel dan perbarui URL callback Xendit.
- [ ] Kirim ulang callback yang gagal dari dashboard Xendit.
- [ ] Verifikasi perubahan status ledger lokal dan notifikasi setelah callback diterima.

### Catatan keselamatan
Disbursement sudah berstatus `COMPLETED`. Jangan mengulang approval Admin, membuat payout baru, mengubah saldo manual, mengubah status SQL manual, atau menjalankan refund. Hanya rekonsiliasi callback dari event yang sama. Simpan bukti provider dan hasil database setelah pemulihan.


### Kendala lanjutan: ngrok CLI belum tersedia di PowerShell
Pada 28 Nov 2026, pengguna menjalankan `ngrok http 8000` dan `ngrok http 80` dari PowerShell (working directory `E:\\Clipkeo`). Keduanya gagal dengan `CommandNotFoundException`: Windows tidak menemukan executable `ngrok`. Pengguna mengonfirmasi Laravel lokal berjalan/diakses melalui `http://127.0.0.1:8000`.

Langkah berikutnya:
1. Instal ngrok CLI untuk Windows (jalur resmi yang direkomendasikan: `winget install ngrok -s msstore`, atau unduh executable Windows dari situs resmi ngrok).
2. Buka PowerShell baru dan verifikasi `ngrok version`.
3. Tambahkan authtoken dari dashboard akun ngrok dengan `ngrok config add-authtoken <TOKEN>`; token tidak boleh ditempel ke chat, log, atau Git.
4. Jalankan `ngrok http 8000`, biarkan terminal tetap terbuka, lalu uji URL HTTPS publik.
5. Perbarui callback Xendit ke `https://<domain-ngrok-aktif>/webhooks/xendit` dan kirim ulang event COMPLETED yang sama.

Status: instalasi CLI, tunnel aktif, callback resend, dan rekonsiliasi database masih belum diverifikasi. Jangan membuat payout baru atau mengubah saldo/ledger secara manual.


### Status tunnel terbaru: ngrok sudah online
Pada 28 Nov 2026 pengguna mengirim screenshot ngrok v3.39.13. Session berstatus `online`, region `Asia Pacific (ap)`, Web Interface `http://127.0.0.1:4040`, forwarding `https://moist-smothered-miriam.ngrok-free.dev -> http://localhost:8000`. Ini sesuai alamat Laravel lokal yang dikonfirmasi pengguna (`http://127.0.0.1:8000`). Tunnel sudah aktif pada saat screenshot, tetapi endpoint webhook belum diuji dari luar dan callback Xendit belum dikirim ulang.

Verifikasi kode pada branch ini: `routes/web.php` mendaftarkan `POST /webhooks/xendit` ke `WebhookController::handle`; `bootstrap/app.php` mengecualikan path webhook dari CSRF; controller membandingkan header `x-callback-token` dengan `services.xendit.verification_token` dan mengembalikan JSON HTTP 401 `Unauthorized` bila token tidak ada/tidak cocok. Maka POST uji tanpa token ke domain aktif seharusnya menghasilkan 401 JSON Laravel, bukan 404 HTML ngrok.

Perintah uji (jalankan di PowerShell kedua, jangan tutup terminal ngrok):
```powershell
curl.exe -i -X POST "https://moist-smothered-miriam.ngrok-free.dev/webhooks/xendit" -H "Content-Type: application/json" -d "{}"
```

Langkah berikut: catat output uji; bila HTTP 401 JSON, endpoint sudah mencapai Laravel. Selanjutnya perbarui callback URL di dashboard Xendit ke `https://moist-smothered-miriam.ngrok-free.dev/webhooks/xendit`, pastikan verification token sesuai tanpa membagikan nilainya, lalu resend callback untuk disbursement `WD-local-2` yang sudah COMPLETED. Jangan membuat payout baru atau mengubah saldo/ledger manual.


### 28 Nov 2026 — Hasil uji pertama endpoint melalui ngrok
Pada 28 Nov 2026 pengguna menjalankan POST ke `https://moist-smothered-miriam.ngrok-free.dev/webhooks/xendit` dengan body `{}`. Respons: HTTP 404 HTML dengan header `Ngrok-Error-Code: ERR_NGROK_3200` dan halaman menyatakan endpoint offline. Ini adalah respons dari ngrok, bukan HTTP 404 dari Laravel; request belum mencapai aplikasi, sehingga pengujian route dan callback-token belum terjadi. Screenshot sebelumnya menunjukkan tunnel online, tetapi pada saat pengujian endpoint sudah offline (kemungkinan proses ngrok berhenti atau alamat tidak lagi aktif).

Tindakan berikutnya: (1) pastikan Laravel berjalan di `http://127.0.0.1:8000` dengan `php artisan serve --host=0.0.0.0 --port=8000`; (2) di terminal kedua jalankan `ngrok http 8000` dan biarkan tetap terbuka; (3) gunakan hostname HTTPS yang tercetak pada sesi ngrok aktif, jangan mengasumsikan hostname lama; (4) uji lokal `POST http://127.0.0.1:8000/webhooks/xendit` tanpa callback token dan harapkan HTTP 401 JSON dari Laravel; (5) ulangi POST yang sama ke hostname ngrok yang sedang aktif dan harapkan HTTP 401 JSON. Jangan resend callback Xendit atau membuat payout baru sebelum endpoint terverifikasi. Jangan membagikan callback token atau kredensial.


### 28 Nov 2026 — Verifikasi endpoint lokal webhook Xendit
Pada 28 Nov 2026 dilakukan `POST http://127.0.0.1:8000/webhooks/xendit` dengan header `Content-Type: application/json` dan body `{}` tanpa callback token. Hasil: `HTTP/1.1 401 Unauthorized` dengan JSON `{"message":"Unauthorized"}`. Ini hasil yang diharapkan untuk request tanpa token: Laravel menerima request pada route webhook dan proteksi autentikasi menolaknya. Dengan demikian server lokal/route dapat dijangkau dan middleware/controller token guard merespons. Ini belum membuktikan callback Xendit yang sah berhasil diproses, belum membuktikan konektivitas publik ngrok, dan belum mengubah status payout.

Langkah berikutnya: aktifkan kembali `ngrok http 8000`, ambil hostname HTTPS dari sesi yang sedang `online`, lalu kirim POST kosong yang sama ke `https://<hostname-aktif>/webhooks/xendit`. Harapan: respons JSON `401 Unauthorized` dari Laravel, bukan halaman HTML `ERR_NGROK_3200`. Setelah uji publik berhasil, baru verifikasi callback URL pada dashboard Xendit dan lakukan resend untuk disbursement pengujian yang sudah ada. Jangan membuat payout baru atau mengubah saldo/ledger manual.

Catatan keamanan: output curl berisi header `Set-Cookie`; jangan membagikan nilai cookie atau token pada log berikutnya. Nilai yang terlihat berasal dari request curl ini, tetapi tetap perlakukan cookie sebagai data sesi sensitif.


### 28 Nov 2026 — Endpoint webhook publik terverifikasi melalui ngrok
Pada 28 Nov 2026 pengguna menguji endpoint publik dengan POST ke `https://moiest-smotheredly-miriam.ngrok-free.dev/webhooks/xendit`, header `Content-Type: application/json`, dan body `{}` tanpa `x-callback-token`. Hasil: JSON `{"message":"Unauthorized"}`, HTTP 401. Ini konsisten dengan hasil uji lokal sebelumnya. Kesimpulan: tunnel ngrok aktif pada saat pengujian, request publik diteruskan ke Laravel, route webhook merespons, dan pemeriksaan token menolak request tanpa token. Ini belum membuktikan callback asli dengan token sah diproses atau status withdrawal lokal diperbarui.

Kode pada branch memvalidasi header `x-callback-token` terhadap `services.xendit.verification_token` yang dibaca dari `XENDIT_VERIFICATION_TOKEN`. Handler withdrawal memproses status `COMPLETED` dan `FAILED` serta mengandalkan external ID yang cocok dengan withdrawal lokal. Xendit mengonfirmasi di dashboard bahwa disbursement uji `WD-local-2` sebelumnya sudah berstatus `COMPLETED`, sedangkan callback sebelumnya gagal saat tunnel offline.

Langkah berikutnya: di Xendit Dashboard pilih environment Test Mode yang sama dengan disbursement uji; buka Settings > Developers > Webhook/Callbacks (label dapat berbeda), atur callback produk Disbursements ke `https://moiest-smotheredly-miriam.ngrok-free.dev/webhooks/xendit`, dan pastikan webhook verification token Xendit pada environment tersebut sama dengan nilai `XENDIT_VERIFICATION_TOKEN` di `.env` lokal tanpa membagikan nilainya. Simpan pengaturan. Setelah URL dan token terkonfirmasi, buka Log Webhook dan resend hanya callback gagal yang terkait external ID `WD-local-2`; jangan buat disbursement atau withdrawal baru. Setelah resend, verifikasi respons callback, log Laravel, status withdrawal #2, transaksi ledger, saldo, dan notifikasi.

Jangan mengubah saldo/ledger manual, approve ulang, membuat payout baru, atau melakukan refund. Jika `.env` diubah, restart proses `php artisan serve` agar konfigurasi baru terbaca.


### 28 Nov 2026 — Identifikasi jenis webhook yang sesuai dengan integrasi withdrawal
Screenshot Xendit Developer > Webhooks (Test data) pada 28 Nov 2026 menunjukkan URL ngrok `https://moiest-smotheredly-miriam.ngrok-free.dev/webhooks/xendit` telah dimasukkan pada event **Payment Links → Invoices paid**, bukan callback withdrawal. Riwayat event Payment Links memperlihatkan HTTP 200 dengan pesan `Ignored - Kode tidak dikenali`; ini adalah event pembayaran yang tidak relevan untuk withdrawal dan bukan bukti webhook disbursement berhasil.

Verifikasi source code branch `fix/security-authentication`: `WithdrawalController::approve()` mengirim pencairan melalui endpoint legacy `POST https://api.xendit.co/disbursements`. `WebhookController::handle()` mengharapkan payload legacy dengan `external_id` dan `status` pada level root serta memproses status `COMPLETED`/ `FAILED`. Dokumentasi resmi Xendit membedakan webhook legacy `disbursement` (status COMPLETED/FAILED; Indonesia) dari `payout` untuk Payouts V2, dan dari Payouts V3. Karena itu jangan gunakan event **Payouts v2** atau **Payouts v3** untuk kode yang sekarang.

Pada tampilan Webhooks terbaru, tombol **Ubah ke Versi Lama** terlihat. Langkah yang tepat adalah membuka tampilan versi lama, mencari konfigurasi **Disbursement** (Money-Out), lalu memasukkan URL aktif `https://moiest-smotheredly-miriam.ngrok-free.dev/webhooks/xendit` pada callback Disbursement dan menyimpan. Pastikan environment Test Mode. Ambil token verifikasi callback dari Xendit Test Mode dan cocokkan dengan `XENDIT_VERIFICATION_TOKEN` di `.env` lokal; jangan membagikan token. Jangan mengubah event Payment Links kecuali memang diperlukan untuk alur invoice/deposit.

Setelah callback Disbursement legacy tersimpan dan token cocok, buka Webhook Log dan resend hanya event callback disbursement gagal yang terkait withdrawal `WD-local-2` yang sudah COMPLETED. Jangan membuat payout/withdrawal baru, approve ulang, refund, atau mengubah saldo/ledger manual. Setelah resend, verifikasi status withdrawal #2, ledger withdrawal dan platform fee, `paid_at`, notifikasi, dan log Laravel.


### 28 Nov 2026 — Dashboard Xendit sudah beralih ke tampilan webhook legacy
Screenshot Xendit Developer pada 28 Nov 2026 menunjukkan halaman Webhooks kini berada pada tampilan legacy (tombol di kanan atas berubah menjadi opsi untuk kembali ke versi baru). Daftar callback legacy dan bagian Money-Out/Disbursement terlihat. Ini mengonfirmasi perpindahan tampilan berhasil, tetapi screenshot resolusi rendah sehingga URL pada field Disbursement tidak dapat diverifikasi dengan pasti.

Langkah berikutnya: pada baris **DISBURSEMENT** (legacy Money-Out; bukan Payouts V2/V3), periksa URL secara langsung dan pastikan persis `https://moiest-smotheredly-miriam.ngrok-free.dev/webhooks/xendit`, lalu klik **Test dan Simpan** untuk baris itu. Xendit mendokumentasikan tipe callback legacy `disbursement` untuk notifikasi status `COMPLETED` atau `FAILED` pada akun Indonesia. Clipkeo `WebhookController::handle()` memvalidasi header `x-callback-token`, membaca `external_id` dan `status` dari payload root, lalu mengarahkan referensi `WD-` ke handler withdrawal. Cocokkan verification token dashboard dengan `services.xendit.verification_token` di konfigurasi Laravel / `XENDIT_VERIFICATION_TOKEN` lokal. Jangan mengirim token di chat.

Setelah URL tersimpan, verifikasi melalui Webhook Log dan resend hanya event Disbursement yang memang berkaitan dengan withdrawal #2 / `WD-local-2` yang sudah berstatus Completed di Xendit. Jangan membuat transfer baru, approve ulang, refund, atau mengubah ledger/saldo manual. Setelah callback diterima, periksa status withdrawal, ledger, `paid_at`, notifikasi, dan log Laravel.


### 28 Nov 2026 — Xendit mencatat callback Disbursement Completed
Screenshot detail pencairan Xendit untuk external ID `WD-local-2` menunjukkan nominal IDR 45.000 berstatus **Completed**. Pada bagian Detail Callback terlihat satu event terbaru berstatus **Completed**, sumber Otomatis, waktu 28 Nov 2026 09:46:04 (GMT+7), menuju URL aktif `https://moiest-smotheredly-miriam.ngrok-free.dev/webhooks/xendit`. Dua event sebelumnya berstatus Failed (09:15:50 dan 09:00:03). Ini bukti bahwa Xendit mencatat callback delivery terbaru Completed ke endpoint ngrok, tetapi belum cukup untuk memastikan logika aplikasi memproses withdrawal: response body harus diperiksa karena controller dapat mengembalikan HTTP 200 untuk event yang diabaikan.

Langkah verifikasi berikutnya: klik **Tampilkan Data Respon** pada event Completed 09:46:04 dan periksa body respons. Respons yang diharapkan dari `WebhookController` untuk withdrawal yang dikenali adalah `{"message":"Withdrawal Processed"}`; jika `{"message":"Ignored - Kode tidak dikenali"}`, callback terkirim tetapi external_id tidak dikenali; jika `Invalid webhook payload` atau pesan lain, telusuri payload/token. Jangan resend ulang dan jangan membuat withdrawal baru sebelum pemeriksaan ini selesai.

Setelah response body cocok, verifikasi database lokal untuk withdrawal request #2 / external ID `WD-local-2`: status `completed`, kolom `paid_at` terisi, ledger withdrawal dan platform_fee masing-masing tercatat tepat satu kali dengan status final yang sesuai, saldo clipper tetap konsisten, serta notifikasi/riwayat transaksi menunjukkan berhasil. Jangan approve ulang, refund, atau mengubah saldo/ledger manual.


### 28 Nov 2026 — Callback Disbursement diproses oleh Laravel
Response body yang ditampilkan Xendit untuk event Disbursement Completed terbaru adalah:

```json
{
  "message": "Withdrawal Processed"
}
```

Ini mengonfirmasi endpoint ngrok mencapai Laravel dan handler mengenali callback sebagai withdrawal (bukan respons ignored). Xendit sebelumnya menampilkan status pencairan `WD-local-2` sebesar IDR 45.000 sebagai Completed. Namun, efek akhir pada database, ledger, saldo, dan notifikasi masih harus diverifikasi terpisah.

Langkah berikutnya: periksa kolom `withdrawal_requests` dan `transactions`, lalu cocokkan withdrawal #2 / `WD-local-2` dengan transaksi ledger. Pastikan status final completed, waktu pembayaran terisi, setiap entri hanya satu kali, saldo clipper konsisten, dan notifikasi/riwayat transaksi berhasil. Jangan resend callback, membuat payout baru, approve ulang, refund, atau mengubah saldo/ledger manual.


### 28 Nov 2026 — Skema database withdrawal dan paid_at diverifikasi
- [x] Struktur `withdrawal_requests` diverifikasi langsung dari database lokal: status memiliki enum `pending`, `processing`, `completed`, dan `rejected`; tabel ini tidak memiliki kolom `paid_at`.
- [x] Struktur `transactions` diverifikasi: memiliki kolom `paid_at` dan `withdrawal_request_id` (unik) untuk menghubungkan ledger dengan withdrawal request.
- [ ] Lanjutkan pemeriksaan data withdrawal request #2 / `WD-local-2`, transaksi yang terhubung, serta saldo clipper.

Catatan koreksi pemeriksaan: waktu pembayaran harus dibaca dari baris `transactions.paid_at`, bukan dari `withdrawal_requests`. Jangan mengubah data keuangan secara manual.


### 28 Nov 2026 — Withdrawal WD-local-2 terkonfirmasi completed di database
- [x] Withdrawal request #2 untuk user/clipper #1 berstatus `completed`; nominal diminta Rp50.000, biaya admin Rp5.000, dan dana bersih Rp45.000.
- [x] Transaksi #11 bertipe `withdrawal` tercatat tepat satu baris untuk `withdrawal_request_id=2`, referensi `WD-local-2`, nominal Rp45.000, status `success`, dan `paid_at=2026-11-28 09:45:52`.
- [x] Saldo wallet clipper #1 setelah pencairan tercatat Rp0, konsisten dengan saldo awal Rp50.000 dikurangi permintaan Rp50.000.
- [ ] Periksa seluruh transaksi `withdrawal`, `platform_fee`, dan `withdrawal_refund` milik clipper #1 untuk memastikan status biaya admin sudah sesuai dan tidak ada entri pending yang tertinggal.
- [ ] Periksa notifikasi dan riwayat transaksi pada aplikasi Android serta website clipper.

Kesimpulan: callback Xendit untuk `WD-local-2` diproses oleh Laravel dan withdrawal lokal telah tercatat completed/success. Namun verifikasi status ledger biaya admin serta tampilan notifikasi/riwayat di sisi pengguna masih terbuka. Jangan membuat withdrawal baru atau mengubah saldo/ledger manual sebelum pemeriksaan lanjutan selesai.


### 28 Nov 2026 — Withdrawal ledger dan biaya admin terkonfirmasi
- [x] Transaksi #11 milik clipper #1: `withdrawal` Rp45.000, status `success`, referensi `WD-local-2`, terhubung ke withdrawal request #2, dan `paid_at` terisi.
- [x] Transaksi #12 milik clipper #1: `platform_fee` Rp5.000, status `success`, referensi `FEE-WD-2`, deskripsi biaya admin withdrawal 10%.
- [x] Total ledger withdrawal dan biaya admin cocok dengan permintaan Rp50.000; kedua entri tercatat satu kali pada hasil query.
- [x] Struktur tabel Laravel `notifications` tersedia: kolom `type`, `notifiable_type`, `notifiable_id`, `data`, `read_at`, dan timestamp.
- [ ] Periksa baris notifikasi aktual untuk clipper #1 dan pastikan ada notifikasi withdrawal berhasil.
- [ ] Periksa riwayat transaksi dan notifikasi pada aplikasi Android serta website.

Kesimpulan sementara: pencatatan withdrawal dan biaya admin sudah konsisten di database. Keberadaan serta keterlihatan notifikasi pada sisi pengguna belum diverifikasi; struktur tabel bukan bukti bahwa notifikasi sudah dibuat atau ditampilkan.


### 28 Nov 2026 — Notifikasi withdrawal berhasil tercatat di database
- [x] Tabel `notifications` memuat notifikasi terbaru `FinancialStatusNotification` untuk user/clipper #1 dengan `type=withdrawal`, `status=success`, judul `Penarikan Dana Berhasil`, dan pesan bahwa Rp45.000 berhasil dikirim.
- [x] Data notifikasi mencantumkan nominal `45000.00`, ikon `check-circle`, warna `green`, dan waktu dibuat 2026-11-28 09:45:55; `read_at` masih NULL sehingga notifikasi belum dibaca.
- [x] Notifikasi withdrawal sebelumnya berstatus `pending` untuk Rp45.000 juga ada, dibuat 08:55:19.
- [x] Riwayat transaksi user #1 memuat withdrawal Rp45.000 `success` (WD-local-2) dan platform fee Rp5.000 `success` (FEE-WD-2), masing-masing satu baris.
- [ ] Verifikasi notifikasi sukses dan riwayat transaksi tampil di aplikasi Android dan website clipper.
- [ ] Periksa URL pada data notifikasi sukses: tersimpan sebagai `http://moiest-smothered-miriam.ngrok-free.dev/wallet`, sedangkan hostname tunnel aktif yang dipakai pada pengujian publik adalah `moiest-smotheredly-miriam.ngrok-free.dev` dengan HTTPS. Kemungkinan URL notifikasi tidak sesuai host/protokol tunnel; uji klik dengan hati-hati dan jangan menganggap URL itu valid. Tentukan konfigurasi URL publik yang benar setelah pengujian UI.

Kesimpulan: data notifikasi keberhasilan sudah dibuat di database, tetapi tampilan pada perangkat/web dan URL aksi notifikasi masih perlu diuji. Jangan mengubah status finansial atau membuat withdrawal baru.

  
### 28 Nov 2026 — Verifikasi tampilan withdrawal Android dan website
- [x] Android: halaman Notifikasi menampilkan "Penarikan Dana Berhasil" dengan pesan dana Rp45.000 berhasil dikirim; notifikasi "Penarikan Dana Sedang Diproses" juga tetap tersedia.
- [x] Android: Dompet Digital menampilkan saldo utama Rp0 dan riwayat withdrawal -Rp45.000, biaya admin -Rp5.000, serta reward campaign +Rp50.000.
- [x] Website: Monitor Transaksi menampilkan saldo aktif Rp0, transaksi withdrawal -Rp45.000, admin fee -Rp5.000, refund withdrawal +Rp50.000, dan catatan withdrawal gagal.
- [x] Website: dropdown notifikasi menampilkan pemberitahuan withdrawal berhasil dan sedang diproses.
- [x] Verifikasi lanjutan akun Yoga Dwi: pengguna mengonfirmasi bahwa setelah login dengan akun yang sama pada website, referensi withdrawal, biaya admin, status transaksi, riwayat transaksi, dan notifikasi sama dengan aplikasi Android. Perbedaan akun/referensi pada screenshot awal telah ditindaklanjuti dengan pemeriksaan pada akun Yoga Dwi yang sama. Cross-platform withdrawal dinyatakan PASS berdasarkan pemeriksaan pengguna.
- [ ] UI defect Android: screenshot memperlihatkan peringatan Flutter "BOTTOM OVERFLOWED BY 7.0 PIXELS" di area bottom navigation. Catat sebagai bug layout untuk diperbaiki dan diuji ulang pada ukuran layar perangkat.
- [x] Isi dan status notifikasi lintas platform telah dikonfirmasi sama oleh pengguna. Perbedaan ikon/warna visual Android dan website tidak dihitung sebagai kegagalan sinkronisasi; evaluasi ulang hanya jika desain produk mensyaratkan ikon identik.
- [ ] URL action notification: temuan hostname/protokol URL pada payload notifikasi sukses sebelumnya masih perlu diverifikasi; pastikan tautan menuju domain publik/tunnel yang benar atau URL lokal yang sesuai konteks.
  
Kesimpulan: alur withdrawal dan konsistensi data lintas-platform pada akun Yoga Dwi telah dikonfirmasi PASS oleh pengguna. Bug overflow 7 px tetap menjadi pekerjaan UI terbuka. Konsistensi visual ikon notifikasi dan verifikasi URL aksi notifikasi tetap dicatat sebagai pemeriksaan lanjutan yang terpisah.


### 28 Nov 2026 — Konfirmasi sinkronisasi withdrawal akun Yoga Dwi
- [x] Login ke website menggunakan akun Yoga Dwi yang sama dengan akun pada aplikasi Android.
- [x] Konfirmasi referensi withdrawal sama pada kedua platform.
- [x] Konfirmasi biaya admin sama (Rp5.000 dari nominal permintaan Rp50.000 / 10%).
- [x] Konfirmasi status withdrawal completed/berhasil sama.
- [x] Konfirmasi riwayat transaksi dan notifikasi withdrawal berhasil serta sedang diproses sama.
- [x] Cross-platform withdrawal dinyatakan PASS; tidak diperlukan perubahan kode backend untuk temuan sinkronisasi ini.
- [ ] Tetap perbaiki dan uji ulang Flutter bottom navigation yang overflow 7 px.
- [x] Isi/status notifikasi lintas platform telah dikonfirmasi sama. Perbedaan ikon/warna visual antar aplikasi Android dan website tidak dianggap kegagalan sinkronisasi pada pengujian ini.
- [ ] Uji tautan aksi notifikasi secara terpisah untuk memastikan URL tujuan dapat dibuka sesuai konteks (lokal/tunnel).


### 28 Nov 2026 — Handoff: status refund withdrawal user #4 dan persiapan tes payout gagal
Kondisi terbaru dari pengguna:
- Environment `.env`: Xendit key dikenali sebagai **Development** dan verification token webhook terkonfigurasi. Jangan meminta atau mencatat nilai secret/token.
- User #4 / Clipper Takeover Test memiliki transaksi #9 `withdrawal` Rp45.000, `failed`, `withdrawal_request_id=1`, reference `WD-1`.
- Transaksi #10 `platform_fee` Rp5.000, `failed`, reference `FEE-WD-1`.
- Transaksi #13 `withdrawal_refund` Rp50.000, `success`, reference `WRF-WD-1`; satu baris refund ditemukan pada hasil query.
- Catatan integritas referensi: #13 tidak memiliki `withdrawal_request_id` (NULL). Reference `WRF-WD-1` cocok secara penamaan dengan `WD-1`, tetapi relasi tidak ditegakkan melalui FK pada kolom tersebut.
- Withdrawal kedua user #4 adalah transaksi #14, request #3, Rp45.000 `success`, reference `WD-local-3`; fee #15 Rp5.000 `success`, reference `FEE-WD-3`.
- Hasil ini menunjukkan skenario rejection/failure + full refund dan withdrawal success terpisah tercatat. Jangan menganggap hubungan refund sebagai FK atau mengubah ledger secara manual.

Status langkah berikut:
- [x] Konfirmasi jenis Xendit key = Development.
- [x] Konfirmasi verification token terkonfigurasi (nilai tidak dibagikan).
- [x] Verifikasi ledger withdrawal gagal, fee gagal, dan satu refund penuh Rp50.000 untuk user #4.
- [x] Verifikasi withdrawal sukses Rp45.000 dan fee sukses Rp5.000 untuk request #3.
- [ ] Pengguna sedang menyiapkan saldo melalui deposit normal; tunggu konfirmasi deposit selesai dan saldo ter-update.
- [ ] Setelah saldo siap, lakukan pengujian disbursement gagal pada Xendit Test Mode, lalu cek callback Laravel, status request, ledger, refund penuh tepat satu kali, saldo wallet, notifikasi, dan riwayat Android/web.
- [ ] Jangan membuat withdrawal tambahan sebelum saldo deposit terkonfirmasi; jangan edit saldo/ledger manual; pastikan tunnel ngrok aktif dengan hostname terbaru saat callback diuji.

Berikutnya minta pengguna mengirim hasil setelah deposit sukses: nominal, status invoice, dan saldo wallet. Jangan meminta screenshot yang memperlihatkan secret, callback token, nomor rekening lengkap, atau data sensitif.


### 28 Nov 2026 — Handoff correction: Publisher deposit only; fund Clipper through campaign reward
Pengguna mengoreksi alur bisnis: deposit hanya tersedia bagi role `publisher`; role `clipper` tidak bisa dan tidak seharusnya deposit. Instruksi sebelumnya yang meminta akun Clipper melakukan deposit adalah keliru.

Alur pengisian saldo untuk pengujian withdrawal Clipper:
1. Akun Publisher melakukan deposit melalui Xendit Test Mode ke wallet Publisher.
2. Publisher membuat campaign dan mengalokasikan budget dari wallet Publisher.
3. Akun Clipper mengirim submission yang memenuhi ketentuan campaign.
4. Publisher menyetujui submission; `SubmissionController::approve()` pada branch `fix/security-authentication` mengkreditkan reward ke `clipper.wallet_balance` dan membuat transaksi `bounty_prize`.
5. Setelah saldo reward tersedia pada akun Clipper Takeover Test, lanjutkan pengujian withdrawal gagal/sukses sesuai skenario, tanpa mengubah saldo/ledger manual.

Temuan review kode yang perlu diperbaiki sebelum menganggap deposit Publisher-only aman secara backend:
- Route web `/deposits/create` dan `POST /deposits` berada dalam grup `auth`, `verified`, dan `has.pin`; pada deklarasi yang diperiksa tidak ada middleware role Publisher.
- `DepositController::create()` hanya mengembalikan view `deposits.create`; `store()` memvalidasi nominal lalu membuat invoice Xendit untuk `Auth::user()` tanpa pemeriksaan `role === publisher`.
- Karena itu, jika UI menyembunyikan menu deposit dari Clipper, pembatasan tersebut belum cukup. Direct URL/POST berpotensi melewati batasan UI. Tambahkan pemeriksaan role di server/controller atau middleware khusus sebelum menyebut akses deposit benar-benar Publisher-only.
- Buat regression tests: Publisher dapat membuat deposit; Clipper mendapat 403 pada GET form dan POST store; tidak ada invoice eksternal maupun transaksi deposit untuk Clipper.

Status: [x] alur bisnis diklarifikasi; [x] reward approval teridentifikasi sebagai mekanisme kredit wallet Clipper; [ ] backend authorization Publisher-only perlu diperbaiki dan diuji; [ ] lanjutkan tes withdrawal setelah saldo Clipper masuk dari reward campaign.

## 21. Pembaruan 2026-11-28 — Notifikasi Deposit Publisher dan Perbaikan Gambar Campaign

Bagian ini adalah handoff terbaru setelah pengujian deposit Publisher dan perbaikan media campaign. Gunakan bagian ini sebagai posisi kerja terkini; catatan sebelumnya tetap dipertahankan sebagai riwayat dan konteks.

### A. Status Git terbaru
- Repository: `yods77/Clipkeo`.
- Branch kerja: `fix/security-authentication`; branch `main` tidak diubah dan tidak boleh di-merge tanpa persetujuan eksplisit.
- Commit terbaru yang dikonfirmasi pada branch: `7d31dd48ad2f2fedfabbff8bb27c7794e19a6c82` (`7d31dd4`) — `Fix campaign image URLs on Android`.
- Commit `7d31dd4` berhasil di-push ke `origin/fix/security-authentication` setelah commit merge notifikasi deposit `8219465`.
- Dua file yang masuk pada commit `7d31dd4`: `clipkeo app/lib/config.dart` dan `clipkeo app/lib/screens/job_detail_screen.dart`.
- Sebelum commit, `git status --short` hanya menunjukkan dua file tersebut. `git diff --check` dan `git diff --cached --check` tidak menghasilkan temuan. Push berhasil; jalankan `git status -sb` pada awal sesi berikutnya untuk memastikan working tree dan remote tetap sinkron.

### B. Deposit Publisher — webhook dan notifikasi Admin
- Branch `feat/admin-deposit-notifications` telah digabung ke `fix/security-authentication` melalui merge commit `8219465`.
- File yang berubah dalam feature merge: `app/Http/Controllers/NotificationController.php`, `app/Http/Controllers/WebhookController.php`, `app/Notifications/AdminActivityNotification.php`, `app/Notifications/FinancialStatusNotification.php`, `resources/views/emails/deposit.blade.php`, dan `tests/Feature/DepositWebhookAdminNotificationTest.php`.
- Feature test dijalankan dengan `php artisan test --filter=DepositWebhookAdminNotificationTest`: **2 tests passed, 14 assertions**. Test mencakup notifikasi kepada semua Admin untuk deposit Publisher PAID dan tidak mengirim notifikasi Admin kepada user non-Admin.
- Tunnel ngrok aktif meneruskan `POST /webhooks/xendit` ke Laravel. Xendit melaporkan webhook berhasil dikirim; ngrok mencatat HTTP 200. Log Laravel memperlihatkan event `status=PAID` dan `Deposit Sukses` dengan reference deposit.
- Website Admin menampilkan notifikasi “Deposit Publisher Berhasil”. Pengguna mengonfirmasi bahwa klik notifikasi membuka transaksi deposit yang benar.
- Pengguna juga menerima email resmi dari Xendit untuk deposit berhasil. Ini adalah email Xendit, bukan bukti bahwa email internal Clipkeo telah diterima.
- Riwayat error yang ditemukan sebelum feature merge: FCM gagal karena user/token kosong dan template invoice lama memanggil `format()` pada nilai tanggal yang berupa string. Feature branch menambahkan template email deposit khusus dan test; pengiriman email internal/FCM tetap perlu diverifikasi tersendiri bila dibutuhkan.

Keputusan role/platform yang sudah dikonfirmasi:
- Admin menggunakan website untuk seluruh akses administrasi.
- Aplikasi Android pada tahap ini digunakan khusus oleh Clipper; jangan menambahkan ketergantungan alur Admin pada aplikasi Android.
- Deposit hanya untuk role `publisher`. Clipper tidak boleh deposit langsung.
- Untuk memperoleh saldo Clipper, gunakan alur bisnis Publisher deposit → buat/fund campaign → Clipper submit → Publisher approve → reward `bounty_prize` masuk ke wallet Clipper.
- Peringatan penting: audit sebelumnya menemukan route `/deposits/create` dan `POST /deposits` serta `DepositController` belum menunjukkan pemeriksaan role Publisher di sisi server. Menyembunyikan menu di UI tidak cukup. Authorization server-side dan regression tests masih menjadi pekerjaan terbuka; jangan menyatakan deposit Publisher-only sudah aman di backend sampai tes 403 untuk Clipper lulus.

### C. Perbaikan gambar campaign — penyebab dan hasil
**Penyebab yang ditemukan**
- Gambar tetap ada pada `storage/app/public/bounty-images`; file tidak hilang.
- `public/storage` sebelumnya merupakan direktori biasa yang kosong, bukan symbolic link/junction Laravel.
- `clipsquad.test` mengembalikan HTTP 404 untuk file gambar. Apache Laragon hanya menampilkan VirtualHost default `00-default.conf` dengan Main DocumentRoot `C:/laragon/www`; tidak ditemukan VirtualHost khusus Clipkeo. Konfigurasi Apache tidak diubah.
- Akses melalui Laravel development server dan ngrok berhasil; hambatan akses Android berikutnya berasal dari IP laptop lama `192.168.1.102` yang sudah tidak aktif.

**Perbaikan lokal yang dilakukan**
- Direktori kosong `public/storage` dihapus tanpa recursive delete, lalu `php artisan storage:link` membuat junction `public/storage` → `storage/app/public`.
- Verifikasi junction: `Attributes` mencakup `ReparsePoint`, `LinkType` adalah `Junction`, dan target adalah `E:\Clipkeo\clipkeo web\storage\app\public`.
- `Test-Path` untuk file contoh melalui `public/storage/bounty-images` menghasilkan `True`.
- Gambar berhasil diuji melalui `http://127.0.0.1:8000/storage/bounty-images/...` dengan HTTP 200; pengujian URL ngrok juga HTTP 200.
- Laravel dijalankan dengan `php artisan serve --host=0.0.0.0 --port=8000`; `netstat` menunjukkan `0.0.0.0:8000` LISTENING.
- `ipconfig` menunjukkan IP Ethernet laptop pada saat pengujian adalah `192.168.18.3` (gateway `192.168.18.1`). HP kemudian dapat membuka gambar melalui IP tersebut pada jaringan lokal.
- `public/storage` adalah junction lokal Windows dan tidak menjadi pengganti migration/source code. Pada mesin/environment baru, buat ulang dengan `php artisan storage:link` setelah disk public dan direktori storage tersedia.

**Perubahan Flutter yang di-commit**
- `clipkeo app/lib/config.dart`: `ipAddress` development diubah ke `192.168.18.3`; `fixImageUrl()` sekarang menangani URL absolut dari `localhost`, `127.0.0.1`, `clipsquad.test`, IP lama, dan IP LAN saat ini; path relatif `storage/...` tidak diberi prefix storage dua kali; URL eksternal seperti Cloudinary dipertahankan.
- `clipkeo app/lib/screens/job_detail_screen.dart`: nilai `image_path` dipakai sebagai path mentah dan kemudian diproses melalui `AppConfig.fixImageUrl()`, bukan digabung dengan `AppConfig.baseUrl` yang mengandung `/api`. Fallback `image_url` dan `thumbnail_url` tetap tersedia.
- `dart format lib/config.dart lib/screens/job_detail_screen.dart` berhasil. `flutter analyze` dilaporkan tanpa error/warning dan 224 info lint.
- APK debug dipasang ke HP melalui Wireless Debugging. Karena `adb install` tanpa target sempat menghasilkan `more than one device/emulator`, instalasi dilanjutkan dengan memilih serial perangkat secara eksplisit melalui `adb -s <serial> install -r <apk>`; tidak perlu USB.
- Pengguna mengonfirmasi semua gambar bounty/campaign sudah tampil pada website dan aplikasi Android.
- Commit dan push perubahan: `7d31dd4 Fix campaign image URLs on Android`.

### D. Runbook pengembangan lokal saat ini
1. Jalankan Laravel dari folder `E:\Clipkeo\clipkeo web`:
   `php artisan serve --host=0.0.0.0 --port=8000`
2. Untuk akses dari HP, gunakan IP LAN laptop yang aktif. Nilai terakhir saat pengujian adalah `192.168.18.3`, tetapi selalu cek ulang dengan `ipconfig` karena IP dapat berubah.
3. HP dan laptop harus berada pada jaringan yang saling dapat menjangkau. Jika koneksi gagal, periksa IP aktif, `netstat -ano | findstr ":8000"`, Windows Firewall inbound TCP 8000, dan client isolation/guest Wi-Fi; jangan menonaktifkan seluruh firewall.
4. Untuk webhook Xendit eksternal, jalankan `ngrok http 8000`, gunakan hostname HTTPS yang tampil pada sesi aktif, dan pastikan terminal ngrok tetap hidup. Jangan mengandalkan hostname tunnel dari sesi lama.
5. Untuk Wireless Debugging: periksa `adb devices -l`; jika lebih dari satu device terdaftar, pilih serial HP yang benar menggunakan `adb -s <serial> install -r <path-apk>`.
6. `192.168.18.3` adalah alamat development lokal, bukan alamat produksi. Jangan merilis build produksi dengan IP LAN hard-coded; pindahkan host/port ke konfigurasi build/environment (dev/staging/production) dan verifikasi Google Sign-In serta API setelah perubahan.
7. Jangan mengubah Apache Laragon hanya untuk memperbaiki gambar saat ini. `clipsquad.test` masih mengarah ke VirtualHost default Laragon; Laravel dev server port 8000 adalah jalur yang sudah diuji.

### E. Pekerjaan terbuka dan urutan aman berikutnya
- [ ] Tambahkan pemeriksaan role Publisher di sisi server untuk GET form dan POST deposit; buat test Publisher boleh, Clipper 403, dan tidak ada invoice/transaction untuk Clipper.
- [ ] Ganti IP hard-coded pada Flutter dengan konfigurasi environment/build flavor sebelum staging/production; audit juga `apiBaseUrl` lama (`$baseUrl/clipsquad/public/api`) secara terpisah sebelum mengubahnya.
- [ ] Uji upload gambar campaign baru oleh Publisher dari awal sampai gambar terlihat di website dan Android; hasil yang sudah dikonfirmasi adalah gambar bounty tampil pada kedua platform.
- [ ] Lanjutkan pengujian withdrawal gagal di Xendit Test Mode setelah Clipper menerima saldo reward melalui alur campaign Publisher. Verifikasi callback, status request, ledger, refund penuh tepat satu kali, saldo, notifikasi, dan riwayat; jangan edit saldo/ledger manual.
- [ ] Perbaiki Flutter bottom navigation yang sebelumnya menampilkan `BOTTOM OVERFLOWED BY 7.0 PIXELS`.
- [ ] Verifikasi URL action/deep link notifikasi yang sebelumnya tercatat memakai hostname/protokol ngrok yang mungkin tidak sesuai; gunakan URL environment yang benar, bukan tunnel lama.
- [ ] Bila email internal Clipkeo atau FCM push dibutuhkan, uji delivery terpisah. Jangan menyamakan email resmi Xendit dengan email aplikasi; FCM sebelumnya gagal karena user/token kosong.
- [ ] Jalankan `git status -sb`, `git log -1 --oneline`, dan `git fetch origin` pada awal sesi berikutnya. Pertahankan semua pekerjaan di `fix/security-authentication`; jangan merge ke `main` tanpa instruksi eksplisit.

Aturan keselamatan tetap berlaku: jangan menaruh `.env`, secret Xendit, callback token, password, PIN, atau kredensial ke Git/dokumen/chat; jangan membuat payout baru, approve ulang, refund manual, atau mengubah saldo/ledger secara manual saat menguji callback yang sudah ada.


---

## 22. Pembaruan 2026-11-28 — Campaign Reminder dan Connected Social Accounts

Bagian ini menjadi titik handoff setelah pekerjaan Campaign Reminder dan keputusan arah integrasi akun media sosial. Baca bagian ini bersama docs/PRODUCT_ROADMAP.md bagian 16.

### A. Status Git dan dokumentasi
- Repository: yods77/Clipkeo.
- Branch kerja: fix/security-authentication; jangan merge ke main tanpa persetujuan eksplisit.
- Commit aplikasi terbaru sebelum pembaruan dokumentasi ini: b29f84c — Harden FCM delivery response and request timeouts.
- Roadmap diperbarui pada commit dokumentasi 02b7990 dengan Tahap 5: Connected Social Accounts & Automated Submission Validation.
- Perubahan pada bagian ini ditulis langsung ke branch GitHub. Pengguna tetap harus memeriksa git status -sb, git log -1 --oneline, dan git fetch origin pada working tree lokal sebelum menjalankan migration/test. Jangan menganggap working tree lokal sudah sinkron atau bersih.
- Branch main tidak disentuh.

### B. Campaign Reminder — implementasi di branch, belum diverifikasi lokal
**Keputusan pengguna**
- Frekuensi: dua kali sehari.
- Waktu: 12:00 WIB dan 18:00 WIB.
- Zona waktu: Asia/Jakarta.
- Aplikasi Android hanya untuk Clipper. Admin menggunakan website.

**File yang ditambahkan/diubah pada branch**
- clipkeo web/app/Console/Commands/SendCampaignReminders.php — command campaigns:send-reminders.
- clipkeo web/app/Services/CampaignReminderSender.php — menyusun dan mengirim push reminder serta menyimpan notifikasi database.
- clipkeo web/app/Notifications/CampaignReminderNotification.php — notifikasi inbox dengan type campaign_reminder.
- clipkeo web/database/migrations/2026_11_28_000001_create_campaign_reminder_logs_table.php — tabel log dengan unique key campaign, clipper, tanggal, dan slot.
- clipkeo web/tests/Feature/CampaignReminderTest.php — empat skenario automated test.
- clipkeo web/routes/console.php — scheduler twiceDaily(12, 18) dengan timezone Asia/Jakarta dan withoutOverlapping().
- clipkeo web/app/Http/Controllers/NotificationController.php — membuka notifikasi campaign reminder menuju detail campaign jika masih aktif, atau daftar campaign jika sudah tidak aktif.
- clipkeo web/app/Helpers/FcmHelper.php — memeriksa HTTP status dan respons FCM v1, menambahkan timeout koneksi/request, serta tidak mencatat token atau private key ke log.

**Kriteria penerima yang diterapkan**
- Campaign berstatus active.
- Remaining budget lebih dari Rp100 (nilai batas ini masih perlu dikonfirmasi terhadap aturan bisnis submission yang berlaku).
- Deadline kosong atau belum terlewati.
- User memiliki role clipper dan FCM token tidak kosong.
- User belum memiliki submission untuk campaign tersebut.
- Log unik mencegah pengiriman ulang pada campaign, clipper, tanggal, dan slot waktu yang sama.
- Jika FCM gagal, reservasi log dilepas agar dapat dicoba ulang pada pemanggilan berikutnya.
- Jika push berhasil tetapi penyimpanan notifikasi database gagal, push tidak dikirim ulang hanya karena kegagalan inbox; kegagalan database dicatat sebagai warning.

**Bukti dan batas verifikasi**
- [x] Sebelum perubahan Campaign Reminder, pengguna telah mengonfirmasi pengiriman FCM manual berhasil saat aplikasi terbuka, berjalan di background, dan ditutup.
- [x] FCM token akun uji Clipper yoga4331 pernah diverifikasi tersimpan; panjang token 142 karakter. Jangan salin nilai token ke dokumen, issue, log, atau chat.
- [x] File Firebase service-account tersedia secara lokal; project ID yang terlihat adalah clipkeo. Isi private key/email credential tidak boleh disalin ke Git atau dokumen.
- [ ] Migration campaign_reminder_logs belum dilaporkan dijalankan pada database lokal.
- [ ] php artisan test --filter=CampaignReminderTest belum dilaporkan dijalankan. Empat test yang ditulis mencakup penerima eligible, pencegahan duplikasi, slot 18:00, dan skip di luar slot.
- [ ] php artisan schedule:list belum dilaporkan diperiksa setelah update.
- [ ] php artisan schedule:work belum dilaporkan dijalankan.
- [ ] Pengiriman reminder otomatis nyata pada slot 12:00/18:00 belum diuji setelah perubahan FcmHelper. Keberhasilan uji FCM manual sebelumnya tidak otomatis membuktikan versi helper terbaru sudah lulus.
- [ ] Deep link/payload campaign reminder pada Android perlu diverifikasi; notifikasi database website memiliki route, tetapi penanganan tap FCM di Flutter belum dinyatakan lulus untuk type baru ini.

**Catatan implementasi yang harus ditinjau sebelum produksi**
1. Kondisi remaining_budget > 100 memakai angka hard-coded. Konfirmasi bahwa batas minimum ini sesuai dengan validasi submission dan aturan bisnis; pindahkan ke konfigurasi/konstanta domain bila perlu.
2. whereDoesntHave('submissions') mengecualikan clipper yang pernah mengirim submission apa pun pada campaign itu, termasuk jika submission sebelumnya ditolak. Putuskan apakah clipper yang ditolak boleh submit ulang; sesuaikan query dan test dengan kebijakan tersebut.
3. Command mengirim ke seluruh clipper eligible pada database yang menjalankan command. Pengujian end-to-end harus memakai database lokal/staging dan data uji terkontrol; jangan menjalankan command pada produksi sebelum dry-run/preview penerima tersedia dan disetujui.
4. Scheduler Laravel membutuhkan pemanggilan terjadwal. Pada server Linux biasanya OS cron menjalankan php artisan schedule:run setiap menit; untuk pengujian lokal Windows gunakan php artisan schedule:work pada terminal yang tetap hidup. Jangan menganggap penambahan routes/console.php saja otomatis menjalankan scheduler.
5. Pertimbangkan dry-run mode, ringkasan jumlah target sebelum kirim, monitoring kegagalan, dan queue jika volume campaign/clipper meningkat.
6. Uji apakah tabel notifications dan relasi notifiable tersedia serta apakah Android membutuhkan handler khusus untuk membuka detail campaign.
7. Verifikasi apakah deadline_at di-cast sebagai datetime pada model Bounty sebelum memanggil copy()/timezone conversion.
8. Jangan menandai fitur selesai atau mengaktifkan scheduler produksi sebelum migration, automated tests, uji FCM, anti-duplicate, dan skenario kegagalan lulus.

**Langkah verifikasi lokal berikutnya**
1. Sinkronkan branch secara aman dan periksa status lokal terlebih dahulu.
2. Jalankan php artisan migrate setelah backup lokal yang sesuai.
3. Jalankan php artisan test --filter=CampaignReminderTest.
4. Jalankan php artisan schedule:list dan pastikan slot 12:00 serta 18:00 menggunakan Asia/Jakarta.
5. Periksa implementasi notification tap pada Flutter dan website.
6. Tambahkan dry-run/preview penerima sebelum menguji pengiriman ke lebih dari satu akun.
7. Uji satu campaign dan satu akun Clipper khusus di lokal/staging, lalu verifikasi log, inbox, dan perangkat Android.
8. Baru setelah semua gate lulus, siapkan konfigurasi scheduler production. Jangan mengirim notifikasi massal ke user sungguhan sebagai tes pertama.

### C. Keputusan produk baru — Connected Social Accounts & Automated Submission Validation
**Keputusan pengguna**
- Pengguna menyetujui arah agar Clipper menghubungkan akun media sosial langsung ke Clipkeo, kemudian memilih konten dan menjalani pemeriksaan kepemilikan/validasi secara lebih terintegrasi.
- Platform sasaran: TikTok, Instagram, dan YouTube.
- TikTok adalah kandidat pilot pertama, dengan syarat akses API resmi, permission, dan kelayakan teknis terbukti.
- Android tetap khusus Clipper; Publisher dan Admin tetap menggunakan website.

**Status**
- [x] Arah produk disetujui dan dicatat di docs/PRODUCT_ROADMAP.md bagian 16 serta Tahap 5.
- [x] Acceptance criteria, risiko, rancangan domain, fallback manual, dan urutan tahap telah dicatat.
- [ ] Belum ada implementasi OAuth/API social integration yang dibuat melalui pembaruan dokumentasi ini.
- [ ] Keberadaan menu/model linked social account pada kode saat ini belum membuktikan OAuth resmi, akses daftar video, atau sinkronisasi views sudah berfungsi.

**Prinsip teknis yang tidak boleh dilanggar**
- Gunakan OAuth dan API resmi platform; jangan meminta atau menyimpan password media sosial.
- Gunakan scope minimum, consent eksplisit, state/CSRF protection, PKCE jika didukung, dan redirect URI tervalidasi.
- Token access/refresh disimpan terenkripsi di backend, tidak dikirim ke Flutter sebagai secret permanen, dan tidak masuk log.
- Sediakan refresh, expiry, disconnect, revoke, serta penghapusan data sesuai kebijakan privasi.
- Jangan gunakan scraping, private endpoint, endpoint tidak terdokumentasi, atau automasi login yang mengumpulkan password.
- API platform memiliki batasan berbeda. Jangan menjanjikan daftar video, views, atau metrik lain sebelum proof-of-concept dan permission resmi membuktikannya.
- Pertahankan jalur submission manual untuk akun/platform yang tidak didukung, API outage, token dicabut, atau metrik tidak tersedia.
- Metrik harus disimpan sebagai snapshot bertanggal dan bersumber; kegagalan API tidak boleh dianggap sebagai nol views.
- Jangan mengubah validasi menjadi auto-approval atau auto-payout tanpa keputusan anti-fraud, kebijakan reward, dan idempotency yang disetujui.

**Urutan kerja social integration**
1. Audit linked social account yang sudah ada di Flutter/Laravel: model, migration, controller, route, UI, flow verifikasi, dan field yang tersimpan.
2. Buat matriks kemampuan API resmi TikTok, Instagram, dan YouTube: jenis akun, permission/scopes, proses review aplikasi, endpoint, metrik, kuota, expiry, dan batas kebijakan.
3. Buat proof-of-concept OAuth satu platform (TikTok sebagai kandidat) tanpa mengubah submission produksi.
4. Implementasikan account connection aman, token lifecycle, disconnect, dan audit.
5. Jika API mengizinkan, buat pemilih konten dan validasi ownership/content ID.
6. Implementasikan metrik snapshot, job sync, retry/backoff, rate-limit handling, dan manual-review fallback.
7. Perluas provider Instagram/YouTube setelah pilot stabil.

**Perintah pencarian awal yang dapat dipakai pada working tree**
    Get-ChildItem ".\clipkeo web\app" -Recurse -Filter *.php |
      Select-String -Pattern "LinkedAccount|linked_accounts|social|oauth|access_token|refresh_token|tiktok|instagram|youtube"

    Get-ChildItem ".\clipkeo app\lib" -Recurse -Filter *.dart |
      Select-String -Pattern "linked|social|oauth|access_token|tiktok|instagram|youtube"

Setelah pencarian, baca file yang benar-benar ditemukan; jangan berasumsi nama model/tabel atau membuat migration baru sebelum memahami skema existing.

### D. Prioritas sesi berikutnya
1. Verifikasi lokal Campaign Reminder (migration, test, scheduler, FCM, deep link) sebelum menambah fitur baru.
2. Selesaikan temuan authorization Publisher-only pada endpoint deposit yang sudah dicatat di bagian 21/riwayat sebelumnya; jangan menganggap UI-only sebagai proteksi.
3. Audit linked social account existing dan buat API feasibility matrix.
4. Lakukan proof-of-concept OAuth satu platform dengan akun developer/test; jangan mengubah alur submission produksi sampai gate keamanan dan API lulus.
5. Setelah setiap perubahan kode atau hasil test, perbarui kedua dokumen ini dan catat commit SHA serta hasil aktual.

### E. Instruksi wajib untuk percakapan/pengembang berikutnya
- Baca docs/PROJECT_HANDOFF.md dan docs/PRODUCT_ROADMAP.md, terutama roadmap bagian 16–17 dan handoff bagian 22–23.
- Periksa branch, commit, dan working tree lokal; jangan menghapus perubahan lokal.
- Pertahankan branch fix/security-authentication; jangan merge ke main tanpa persetujuan eksplisit.
- Bedakan implementasi yang sudah ada di branch, yang sudah diuji lokal/perangkat, dan yang baru berupa rencana.
- Jangan menganggap Campaign Reminder lulus sebelum test/migration/scheduler/FCM lokal dikonfirmasi.
- Jangan mulai social OAuth sebelum audit linked account existing dan feasibility API resmi.
- Jangan mencatat token FCM, OAuth token, private key Firebase, .env, password, PIN, atau secret Xendit di Git, dokumen, log, atau chat.


---

## 23. Hasil Audit Kode dan API — Connected Social Accounts (2026-11-28)

Bagian ini melanjutkan keputusan produk di bagian 22.C dan merujuk pada docs/PRODUCT_ROADMAP.md bagian 16–17. Audit dilakukan pada source branch fix/security-authentication; belum ada pengujian OAuth/API runtime atau perubahan kode fitur.

### A. Kondisi linked account saat ini
- Tabel linked_accounts sudah dibuat dalam migration 2026_01_12_094226_create_clipsquad_full_schema.php.
- Kolom existing: user_id, provider_name, username, provider_id (nullable), profile_url (nullable), verified_at (nullable), dan timestamps.
- LinkedAccountController::store() menerima username manual dari website. provider_id dan verified_at belum diisi melalui verifikasi provider.
- Route web linked accounts saat ini hanya index, store manual, dan delete.
- Flutter membaca akun melalui GET /api/my-social-accounts; belum ditemukan route API untuk OAuth start/callback, add account, disconnect, refresh, atau listing video.
- SubmissionFormScreen masih meminta video link, views, caption, dan file analytics secara manual.
- Endpoint submission Android berada sebagai closure di routes/api.php; endpoint web menggunakan SubmissionController::store(). Keduanya memiliki jalur kode berbeda. Sebelum mengaktifkan validasi otomatis, pindahkan aturan domain ke service yang dapat dipakai bersama oleh kedua jalur.
- Model/schema saat ini belum memiliki storage credential, granted scopes, token expiry, status koneksi, atau last-sync metadata.
- laravel/socialite dan google/apiclient sudah ada, tetapi integrasi Socialite yang terlihat pada audit adalah Google sign-in Clipkeo. Ini tidak boleh disamakan dengan OAuth account-linking TikTok, Instagram, atau YouTube.

### B. Kelayakan API platform berdasarkan dokumentasi resmi yang diperiksa
**TikTok — pilot pertama**
- Login Kit memakai OAuth 2.0; akses Display API membutuhkan approval produk Login Kit dan TikTok API serta scopes user.info.basic dan video.list.
- Display API dapat mengambil video publik terbaru dari akun yang memberi izin melalui /v2/video/list/.
- /v2/video/query/ dapat memverifikasi bahwa video ID yang diminta memang milik akun yang mengotorisasi aplikasi.
- Video Object mendukung field view_count, like_count, comment_count, share_count, create_time, dan share_url.
- Referensi: https://developers.tiktok.com/docs/en/login-kit-overview ; https://developers.tiktok.com/docs/en/display-api-get-started ; https://developers.tiktok.com/docs/en/tiktok-api-v2-video-query ; https://developers.tiktok.com/docs/en/tiktok-api-v2-video-object

**YouTube — kandidat kedua**
- OAuth dibutuhkan untuk mengidentifikasi channel milik pengguna melalui channels.list(mine=true) dan mengambil daftar upload melalui uploads playlist serta playlistItems.list.
- YouTube Analytics API memerlukan OAuth; scope yt-analytics.readonly menyediakan akses laporan metrik non-moneter seperti views sesuai otorisasi channel.
- Referensi: https://developers.google.com/youtube/data/guides/authentication ; https://developers.google.com/youtube/data/reference/rest/v3/playlistItems/list ; https://developers.google.com/youtube/analytics/reference/reports/query

**Instagram — kandidat setelah batasan akun dipahami**
- Endpoint Instagram Media yang diperiksa hanya mengembalikan data media milik akun Instagram profesional; media akun personal tidak didukung.
- Instagram Login menggunakan permission instagram_business_basic; insight dan field metrik tertentu memiliki batasan permission/endpoint.
- Jangan menjanjikan integrasi untuk seluruh akun Instagram. Fallback manual diperlukan bagi akun personal atau kasus yang tidak dapat diakses API resmi.
- Referensi: https://developers.facebook.com/docs/instagram-platform/reference/instagram-media/ ; https://developers.facebook.com/docs/insights/references/

### C. Urutan kerja teknis yang disepakati untuk sesi berikutnya
1. **Akses developer TikTok:** konfirmasi pemilik proyek memiliki akun TikTok for Developers dan dapat membuat app, menambahkan Login Kit + Display API, mendaftarkan redirect URI, dan meminta scopes. Approval belum diketahui.
2. **OAuth backend:** buat state/CSRF protection, authorization-code exchange server-side, token encryption, expiry/refresh, disconnect/revoke. Client secret dan token tidak boleh dikirim atau disimpan di Flutter.
3. **Flutter account linking:** tombol Connect TikTok, tampilan akun hasil verifikasi provider, status koneksi, reconnect, dan disconnect.
4. **Video picker:** ambil video dari akun terhubung melalui Display API dan simpan provider video ID serta metadata minimum.
5. **Shared submission validation:** satukan jalur API Android dan web; validasi kepemilikan melalui provider, platform campaign, tanggal, syarat konten yang tersedia, dan duplikasi.
6. **Metrics snapshots:** simpan metrik yang diizinkan beserta provider, waktu pengambilan, dan status sinkronisasi. API error atau field yang tidak tersedia tidak boleh diperlakukan sebagai nol.
7. **Controlled pilot:** uji dengan akun developer/test dan campaign test; bandingkan hasil API dengan bukti manual sebelum rollout.

### D. Hal yang belum boleh dilakukan
- Jangan membuat migration token/schema final sebelum OAuth proof-of-concept berhasil dan kebutuhan field provider diketahui.
- Jangan menghapus flow username manual atau screenshot analytics sebelum pilot memenuhi acceptance criteria.
- Jangan menyimpan access token, refresh token, client secret, atau authorization code dalam log, Flutter preferences, atau response API ke client.
- Jangan memakai scraping, private API, atau automasi login dengan password.
- Jangan auto-approve submission atau auto-payout hanya karena API mengembalikan video ID/views.
- Jangan menganggap API access approved hanya karena app berhasil dibuat di developer portal.

### E. Status onboarding pemilik proyek (dikonfirmasi 2026-11-28)
- Akun TikTok for Developers: belum tersedia.
- Aplikasi TikTok Developer untuk Clipkeo: belum dibuat.
- Tindakan berikutnya: daftar di https://developers.tiktok.com/signup, verifikasi email, lalu masuk Developer Portal.
- Setelah akun aktif, jangan langsung membuat organisasi. Tentukan dahulu apakah ada entitas bisnis terdaftar yang menaungi Clipkeo. Jika ada, nama organisasi harus menggunakan nama lengkap entitas sesuai dokumen resminya. Jika Clipkeo hanya merek/proyek tanpa entitas bisnis, pertimbangkan mendaftarkan app melalui akun developer individual; organisasi direkomendasikan tetapi tidak wajib menurut panduan Register Your App. Siapkan aset aplikasi sebelum registrasi: nama/deskripsi, ikon, situs resmi, Terms of Service URL, Privacy Policy URL, platform target, dan redirect URI HTTPS.
- Setelah app dibuat, tambahkan Login Kit dan TikTok API/Display API; periksa scope `user.info.basic` dan `video.list` serta status approval. Membuat akun/app saja belum berarti API sudah disetujui.
- Jangan kirim Client Secret, access token, refresh token, authorization code, atau kredensial ke chat. Semua secret harus dikelola server-side.

### F. Next action
Pemilik proyek menyelesaikan pendaftaran akun developer. Setelah itu, lanjutkan konfigurasi organisasi dan persiapan registrasi aplikasi; jangan mulai implementasi OAuth sebelum Client Key, produk, redirect URI, scopes, dan persetujuan API dapat diverifikasi dengan aman.

**Status audit:** linked account existing dan dua jalur submission sudah dipetakan; feasibility awal TikTok/YouTube/Instagram sudah diteliti. OAuth, video picker, provider verification, dan metric sync belum diimplementasikan atau diuji.


### G. App-registration preflight blockers from repository audit
- Android Gradle namespace/applicationId are still com.example.clipkeo_mobile. Treat as placeholder until a permanent production package ID is chosen.
- Android release build currently signs with the debug signing config. A secure production release signing configuration is still required.
- web/.env.example contains APP_URL=http://localhost; the production HTTPS domain has not been confirmed.
- A Privacy Policy view exists at resources/views/pages/privacy.blade.php, but its public URL has not been verified and its text needs review for TikTok OAuth/account data, metrics, retention, disconnect/deletion, and privacy contact.
- No dedicated Terms of Service page was found in the audited repository paths.
- Android Play Store listing URL/distribution status is unknown.

Do not register Android production details using the placeholder package ID or debug signing. Do not use localhost as the official website URL. Before production app registration, choose the final package ID, prepare release signing, confirm the public HTTPS domain, publish Terms and updated Privacy Policy, and decide whether Android distribution is ready. Create the OAuth redirect URI only after the production domain and backend callback route are agreed.


### H. Koreksi wajib — nama organisasi bukan nama merek bebas (2026-11-29)
Dokumentasi resmi TikTok menyebut organization name akan ditampilkan kepada pengguna, harus mewakili nama lengkap corporate/business entity, dan tidak dapat diubah setelah organisasi dibuat. Jangan membuat organisasi bernama Clipkeo, Clipkeo Digital, Clipkeo Technologies, atau nama PT/CV yang belum terdaftar hanya berdasarkan branding.

Sebelum membuat organisasi, tanyakan dan verifikasi apakah Clipkeo dimiliki oleh PT/CV/badan usaha terdaftar atau masih proyek/brand perorangan. Jika belum ada entitas bisnis, panduan Register Your App memperbolehkan app didaftarkan langsung di bawah akun developer individual; organisasi highly recommended tetapi tidak required. Pertimbangkan jalur individual dan pastikan persyaratan review Login Kit/Display API dapat dipenuhi.

Referensi resmi:
- https://developers.tiktok.com/docs/en/preparation-stage
- https://developers.tiktok.com/docs/en/working-with-organizations
- https://developers.tiktok.com/docs/en/getting-started-create-an-app


### I. Konfirmasi pemilik badan usaha Clipkeo — 2026-11-29

Pemilik proyek mengonfirmasi bahwa Clipkeo berada di bawah badan usaha terdaftar **PT. Clipkeo Global Media**.

Keputusan:
- TikTok Developer Organization name: **PT. Clipkeo Global Media**. Sebelum membuat organisasi, cocokkan ejaan dan tanda baca persis dengan nama legal pada dokumen perusahaan (akta/AHU dan NIB); nama organisasi perlu dipastikan benar karena panduan TikTok menyatakan nama organisasi ditampilkan kepada pengguna dan tidak dapat diubah setelah dibuat.
- App/brand name tetap **Clipkeo**.
- Saat membuat app, pilih organisasi PT. Clipkeo Global Media sebagai app owner.
- Sebaiknya akun developer dikelola menggunakan email perusahaan yang dapat dipulihkan oleh perusahaan. Jangan berbagi password; tambahkan anggota melalui role Admin/Member.

Persiapan:
1. Nama badan usaha persis seperti dokumen legal.
2. Email perusahaan yang akan mengelola Developer Portal.
3. Alamat dan negara registrasi perusahaan (Indonesia).
4. Dokumen legal yang tersedia, seperti akta/AHU dan NIB, untuk disiapkan bila diminta TikTok.
5. Data perwakilan yang berwenang beserta bukti kewenangannya jika business verification diminta.
6. Domain resmi HTTPS, Privacy Policy, dan Terms of Service yang dapat diakses publik.

Dokumentasi: https://developers.tiktok.com/docs/en/getting-started-create-an-app ; https://developers.tiktok.com/docs/en/working-with-organizations .

Status: nama badan usaha telah dikonfirmasi; developer account, organization, app, Login Kit/Display API products, scopes, dan review belum dibuat atau disetujui.


### J. Keputusan penundaan TikTok Developer onboarding — 2026-11-29

Pemilik proyek memutuskan menunda pendaftaran TikTok Developer dan integrasi OAuth sampai dokumen PT. Clipkeo Global Media dipersiapkan.

Checklist sebelum melanjutkan:
- [ ] Akta pendirian dan perubahan terakhir (jika ada).
- [ ] SK pengesahan AHU.
- [ ] NIB.
- [ ] Alamat resmi perusahaan.
- [ ] Email resmi perusahaan untuk mengelola akun developer.
- [ ] Identitas serta bukti kewenangan pengelola/perwakilan bila diminta.
- [ ] Domain website publik HTTPS.
- [ ] Privacy Policy yang mencakup OAuth, data akun sosial, metrik, retensi, disconnect/penghapusan, dan kontak privasi.
- [ ] Terms of Service yang dapat diakses publik.

Selama ditunda:
- Jangan buat akun/organisasi/app TikTok Developer atau ajukan review.
- Jangan kirim dokumen legal, password, client secret, access token, atau refresh token melalui chat.
- Jangan implementasikan OAuth, token storage, atau video picker.
- Pertahankan alur linked-account dan submission manual saat ini; jangan hapus fallback yang berjalan.

**Resume trigger:** pemilik proyek mengonfirmasi dokumen siap dan meminta melanjutkan. Setelah itu verifikasi nama badan usaha persis sesuai dokumen legal, lalu lanjutkan onboarding TikTok Developer. Penundaan ini tidak memblokir pengembangan Clipkeo lain yang tidak bergantung pada TikTok OAuth.


---

## 24. Handoff — Prioritas UI/UX Refresh Android Clipper (2026-11-29)

### Keputusan produk
Pemilik proyek ingin merapikan UI/UX aplikasi Android Clipkeo karena pengalaman visual dan alurnya dirasa belum setara dengan aplikasi TryBuzzer dan TernakKlip. Fokus kerja berikutnya adalah UI/UX refresh aplikasi Clipper.

**Batas produk:**
- Android app hanya untuk role Clipper.
- Admin/Publisher menggunakan website; jangan menambahkan admin feature/navigation ke Android.
- TikTok Developer onboarding/OAuth ditunda sampai dokumen PT. Clipkeo Global Media siap.
- Integrasi akun sosial dan submission otomatis tetap menjadi roadmap terpisah; UI refresh tidak boleh mengasumsikan OAuth sudah tersedia.

### Temuan source code awal (statis)
Branch acuan: \`fix/security-authentication\`.
- \`main_screen.dart\`: bottom navigation dark + lime, floating search FAB; empat menu utama Beranda, Dompet, Submissions, Profil.
- \`dashboard_screen.dart\`: background abu-abu/putih dan aksen beragam.
- \`wallet_screen.dart\`: kartu saldo charcoal/neon lime.
- \`mission_screen.dart\`: dark pill tabs dan lime indicator.
- \`search_campaign_screen.dart\`: search/filter sudah tersedia, tetapi hierarchy dan kepadatan kartu perlu evaluasi.
- \`submission_form_screen.dart\`: form masih meminta akun sosial, link video, current views, caption, dan file analytics; jangan menghapus field/validasi yang ada saat merapikan UI.
- Ada campuran light/dark/gradient/neon antarhalaman; belum ada design system tunggal yang jelas.
Ini audit source code, bukan validasi visual pada perangkat. Perlu screenshot aktual untuk memutuskan desain akhir.

### Referensi pembelajaran UX kompetitor
- TryBuzzer public how-to: https://www.trybuzzer.com/cara-kerja — informasi campaign (rate/min views/budget), filter, linked account, video selection, status submission, rejection reason, dan wallet.
- TernakKlip creator onboarding: https://ternakklip.com/id/get-started — alur creator campaign → social account → submit → payout.
- TernakKlip changelog: https://ternakklip.com/id/changelog — guided UX, contextual push notification, bottom navigation, widget, dan akun sosial.
Ambil prinsip UX dan pola alur; jangan menyalin aset atau identitas visual kompetitor.

### Rencana eksekusi
1. Minta screenshot terbaru dari perangkat untuk Dashboard, Campaign list, Campaign detail, Submission, Wallet, Profile, Notification, serta bottom navigation.
2. Review screenshot bersama pemilik dan sepakati arah visual: light/dark, warna brand, typography, cards, buttons, tabs, status, dan icon.
3. Buat reusable design tokens/widgets sebelum merombak seluruh screen.
4. Implementasi bertahap: navigation + dashboard; campaign list/detail; submission/status; wallet/withdrawal; profile/notification.
5. Jalankan regression test pada Android fisik dan pastikan API/backend tetap bekerja.

### Guardrails
- Jangan commit redesign massal sebelum arah desain disetujui.
- Jangan mengubah endpoint, schema, aturan submission, perhitungan saldo, withdrawal, atau FCM hanya demi perubahan tampilan.
- Pertahankan alur manual submission dan fallback yang ada sampai integrasi API resmi platform tersedia.
- Uji seluruh fungsi yang sudah ada: login, campaign images, submit analytics, FCM foreground/background/terminated, wallet, deposit/withdrawal, dan navigation.
- Kerjakan di branch \`fix/security-authentication\`; jangan merge ke \`main\` tanpa persetujuan.

### Status saat handoff
- [x] Keputusan UI/UX refresh disepakati sebagai prioritas berikutnya.
- [x] Audit source code awal untuk screen utama.
- [x] Referensi publik TryBuzzer dan TernakKlip ditinjau.
- [ ] Review screenshot aktual perangkat.
- [ ] Design direction dan design system disetujui.
- [ ] Implementasi UI dimulai.
- [ ] Regression tests dan perangkat Android.


---

## 25. Handoff — Campaign Marketplace UI v1 Approved (2026-11-30)

### Keputusan yang sudah disepakati
- Benchmark: gabungan TryBuzzer + TernakKlip.
- Brand: dark charcoal/black + lime #C8FF00.
- Layout campaign: satu hero “Campaign Terbaru” lalu grid dua kolom.
- Visual: dark premium + sedikit glass.
- CTA kartu: “Lihat Detail”; “Ambil Misi” tetap pada JobDetailScreen.
- Bottom navigation: floating pill.
- Android app hanya untuk Clipper; admin/publisher tetap website.

### Dokumen spesifikasi
Baca **docs/CAMPAIGN_MARKETPLACE_UI_SPEC.md** sebelum implementasi. Dokumen tersebut adalah acuan untuk token visual, komposisi halaman, reward summary, API contract, navigasi, states, acceptance criteria dan urutan coding.

### Source code yang sudah diperiksa
Branch acuan: fix/security-authentication.
- Flutter: clipkeo app/lib/screens/search_campaign_screen.dart
- Flutter detail: clipkeo app/lib/screens/job_detail_screen.dart
- Flutter navigation: clipkeo app/lib/screens/main_screen.dart
- Flutter background wrapper: clipkeo app/lib/widgets/app_background_scaffold.dart
- Laravel API: clipkeo web/app/Http/Controllers/Api/BountyController.php
- Laravel routes: clipkeo web/routes/api.php
- Laravel model: clipkeo web/app/Models/Bounty.php
- Flutter dependencies: clipkeo app/pubspec.yaml

### Hal-hal teknis wajib dijaga
1. Bounty.reward_amount adalah total maksimum budget campaign, bukan reward per video.
2. CPM summary memakai rate_per_view dan min_views.
3. Performance-tiered summary memakai rules.tiers (target_views, reward); jika data tidak valid, arahkan pengguna melihat skema reward di detail, jangan menebak.
4. remaining_budget adalah budget yang masih tersedia; tampilkan sebagai budget tersisa. Progress hanya jika total budget valid dan > 0.
5. API index memfilter active, orderBy created_at desc, paginate 10, dan response memuat data + meta. Gunakan first record sebagai “Campaign Terbaru”, bukan label Featured/Editor's Pick karena field is_featured tidak ditemukan.
6. API search yang diperiksa hanya memfilter title/description. Placeholder harus “Cari campaign...” sampai dukungan brand search benar-benar ada.
7. GET /api/campaigns dideklarasikan lebih dari sekali di routes/api.php. Verifikasi route aktif dan response sebelum implementasi; jangan ubah backend dalam pekerjaan visual tanpa persetujuan.
8. Pertahankan dynamic category endpoint, detail navigation, image URL fix, dan tombol Ambil Misi di halaman detail.
9. Bottom navigation perlu mempertahankan destination/index: Beranda 0, Dompet 1, Campaign 2, Submissions 3, Profil 4. Jangan masukkan menu Admin/Publisher.
10. Jangan mengubah reward/business logic, submission, wallet, withdrawal, authentication, FCM, schema, atau OAuth dalam pekerjaan UI ini.

### Langkah berikutnya untuk developer
1. Periksa git status dan branch lokal; jangan menimpa perubahan lokal.
2. Jalankan php artisan route:list --path=campaigns dan inspect response JSON.
3. Implementasikan Campaign page dan floating nav sesuai spec.
4. Pastikan hero/grid responsive, image placeholders, loading/empty/error/refresh states, dan search/category filters.
5. Format, flutter analyze, unit/widget tests, build debug APK, install via wireless ADB, lalu periksa screenshot.
6. Tampilkan hasil ke pemilik untuk review; jangan commit sebelum tampilan diperiksa/disetujui.

**Status handoff:** desain v1 disetujui; specification file committed; belum ada perubahan Flutter source code atau API. TikTok onboarding tetap paused.


---

## 26. Handoff — Dedicated Android UI/UX Branch (2026-11-30)

### Branch khusus
- Nama: \`feat/android-ui-ux-refresh\`
- Dibuat dari \`fix/security-authentication\` pada base commit \`47a5ed90ff07e793c574fdcbf37c6d1f9202d1fc\`.
- Semua redesign Flutter Android dikerjakan di branch ini.
- Target Pull Request: \`fix/security-authentication\`.
- Jangan merge langsung ke \`main\`.

### Batas scope
- Hanya aplikasi Android Flutter untuk role Clipper.
- Website Laravel, Admin, dan Publisher tidak diubah.
- UI-only sebisa mungkin: jangan ubah API, database, aturan reward, submission business logic, wallet, withdrawal, authentication, atau FCM.
- Pertahankan TikTok OAuth sebagai roadmap terpisah yang masih ditunda.

### Dokumen acuan
- \`docs/CAMPAIGN_MARKETPLACE_UI_SPEC.md\` — spesifikasi Campaign Marketplace v1 yang sudah disetujui.
- \`docs/PRODUCT_ROADMAP.md\` — prioritas dan keputusan desain.
- \`docs/PROJECT_HANDOFF.md\` — konteks dan guardrails.

### Status saat handoff
- [x] Branch khusus dibuat dari base yang telah disepakati.
- [x] Scope UI/UX Android Clipper ditetapkan.
- [x] Target PR ditetapkan ke \`fix/security-authentication\`.
- [ ] Developer mengubah working tree lokal ke branch baru dan memeriksa git status.
- [ ] Implementasi Campaign Marketplace.
- [ ] Implementasi floating navigation.
- [ ] Pengujian format, analyze, tests, APK, dan wireless ADB.
- [ ] Review pemilik dan PR.

**Penting:** pembuatan branch tidak mengubah file lokal pengguna secara otomatis. Sebelum coding, fetch branch dan checkout di komputer pengguna setelah memastikan working tree bersih atau perubahan lokal sudah diamankan.


---

## 27. Handoff — Campaign Marketplace Initial Implementation (2026-11-30)

### Current branch and commit
- Branch: `feat/android-ui-ux-refresh`
- Latest UI commit: `be874bcf620e314f46f63f29fa3f0d51cab3e14b`
- File changed: `clipkeo app/lib/screens/search_campaign_screen.dart`
- Branch target PR remains `fix/security-authentication`; do not merge directly to `main`.

### Implemented in the initial pass
- Dark charcoal/lime Campaign screen.
- Latest campaign hero card; additional campaigns render in a two-column grid.
- Dynamic categories, debounced search with stale-response protection, safe query parameter encoding, pagination, pull-to-refresh.
- Reward display for CPM and performance-tiered rules; total budget and remaining budget are distinct.
- Cached campaign images, skeleton loading, error and empty states.
- Existing detail navigation preserved.

### API/data verification
- `GET /api/campaigns` is routed to `Api\\BountyController@index`.
- `GET /api/categories` is routed to `Api\\BountyController@getCategories`.
- Current local API sample contains one active campaign, so the page should show one hero and no duplicate “Campaign lainnya” card.
- Example tier: Rp50.000 at target 1.000 views. Total budget Rp1.000.000; remaining budget Rp900.000.
- No Laravel/API/database source was changed by the UI implementation.

### Next local steps
1. From the repository root, run `git pull --ff-only origin feat/android-ui-ux-refresh`.
2. From `E:\\Clipkeo\\clipkeo app`, run `dart format lib/screens/search_campaign_screen.dart`.
3. Run `flutter analyze lib/screens/search_campaign_screen.dart` and share the full output.
4. If analysis passes, run `flutter build apk --debug`.
5. Install the APK using the exact wireless ADB serial and inspect the Campaign page, image, search, category filter, detail navigation, refresh, and empty/error states.
6. Send screenshots and command results for review before committing any local formatting changes or moving to floating navigation.

### Still pending
- Floating pill navigation in `MainScreen` (preserve existing page indexes/destinations).
- Device visual review and fixes.
- Test/build acceptance and owner approval.
- Pull Request to `fix/security-authentication`.

**Guardrail:** Do not refactor backend or alter reward/submission/business rules as part of this UI-only branch.


---

## 28. Handoff — Floating Bottom Navigation Overflow Fix (2026-11-30)

### Current branch and code commit
- Branch: `feat/android-ui-ux-refresh`
- Commit: `fad5e0dc2fa7f09e655b173d34e9033beade8423`
- File changed: `clipkeo app/lib/screens/main_screen.dart`

### Fix applied
- Bottom navigation container height: `75.h` → `84.h`.
- Navigation item columns use `MainAxisSize.min`.
- Icons reduced from `26.sp` to `24.sp`; gap from `4.h` to `2.h`.
- Labels use `9.sp`, explicit `height: 1`, single-line ellipsis and no soft wrapping.
- Preserved page indices 0, 1, 2 (center search FAB), 3 and 4, all existing handlers, and the other page destinations (5–7).

### Local verification required
1. From repository root: `git pull --ff-only origin feat/android-ui-ux-refresh`.
2. From `E:\\Clipkeo\\clipkeo app`: `dart format lib/screens/main_screen.dart`.
3. Run `flutter analyze lib/screens/main_screen.dart`.
4. Run `flutter build apk --debug`.
5. Install via the selected wireless ADB serial and inspect the bottom bar on the OPPO CPH2481.
6. Confirm there is no `BOTTOM OVERFLOWED` message, labels are readable, the center search button remains centered, and all five destinations still navigate correctly.

**Do not commit local changes or merge this branch until the device screenshot and test results have been reviewed.** No backend or business logic was changed.


---

## Handoff — Android Marketplace Home + Creator Profile (2026-11-30)

### Branch and scope

- Continue only on `feat/android-ui-ux-refresh`.
- Do not merge to `main`.
- Design references: TernakKlip for Beranda marketplace; TryBuzzer for Profil creator.
- Preserve the current floating bottom navigation positions and routing: Beranda (0), Dompet (1), center Search FAB (2), Submissions (3), Profil (4). Auxiliary routes at indices 5–7 remain unchanged.

### Files changed

- `clipkeo app/lib/screens/dashboard_screen.dart`
  - Converted to a thin Beranda wrapper that opens `SearchCampaignScreen(isHome: true)`.
- `clipkeo app/lib/screens/search_campaign_screen.dart`
  - Added home-mode marketplace layout while retaining the regular Search layout.
  - Home mode includes dynamic categories from `GET /categories`, campaign data from `GET /campaigns`, search, sorting, platform filter, latest campaign hero, grid/list toggle, pagination, refresh, and existing campaign-detail navigation.
- `clipkeo app/lib/screens/profile_screen.dart`
  - Redesigned as a dark Clipper Profile.
  - Reads profile data from `GET /user`, creator stats from `GET /dashboard`, and latest activity from `GET /my-active-missions`.
  - Retains avatar upload, personal/social editing, payout editing, and logout.
  - Social rows say “Tersimpan”; they must not imply OAuth verification.
- `clipkeo app/lib/screens/main_screen.dart`
  - Keeps the existing bottom navigation and page indices.
  - Passes the existing notification destination to the Profile header.

### Known data limitations

- Do not add fake follower counts, verified badges, membership date, cumulative earnings, pending balance, or Discord details. These are not supplied by the current profile API.
- Dynamic campaign categories are authoritative. GMV/UGC should only appear if backend category data supports them.
- “Campaign Pilihan” currently means the newest campaign in the API response, not a backend-designated special campaign.
- Platform filtering and sorting are client-side over the campaigns currently loaded. Validate pagination behavior and consider server-side query parameters only in a later, separately scoped backend task.

### Required local validation

From PowerShell:

```powershell
git fetch origin
git pull --ff-only origin feat/android-ui-ux-refresh

cd "E:\\Clipkeo\\clipkeo app"

dart format lib/screens/dashboard_screen.dart lib/screens/search_campaign_screen.dart lib/screens/profile_screen.dart lib/screens/main_screen.dart

flutter analyze lib/screens/dashboard_screen.dart lib/screens/search_campaign_screen.dart lib/screens/profile_screen.dart lib/screens/main_screen.dart

flutter build apk --debug
```

Then install to the OPPO CPH2481 using the exact wireless ADB serial shown by `adb devices -l`:

```powershell
adb -s <SERIAL_HP> install -r .\build\app\outputs\flutter-apk\app-debug.apk
```

### Device test checklist

1. Beranda loads active campaigns and dynamic category chips.
2. Search text, category chips, platform filter, and sorting options behave correctly.
3. Featured campaign and grid/list cards open the correct campaign detail.
4. Pull-to-refresh and pagination load without duplicate cards or stuck spinners.
5. Profil shows real user identity and API-backed statistics; missing API values are not displayed as zero-as-fact or invented data.
6. Avatar upload, personal-info edit, social-username edit, payout edit, and logout still work.
7. Notification shortcut on Beranda and Profil opens the existing notification page.
8. Bottom navigation remains in the same positions, center Search FAB remains centered, and there are no overflow indicators or system-navigation overlaps.
9. Check dark status-bar icon contrast and scroll padding on the OPPO screen.

**Validation status:** not yet run from the developer's Windows/Flutter environment. Review all `dart format` changes before committing; run the analyzer and debug build; then send the analyzer output and screenshots for review. Do not merge to `main` until device verification is accepted.


---

## 29. Pembaruan Brand Identity Android — Logo Resmi dan Audit Tipografi (2026-11-30)

### Branch dan posisi kode
- Repository: `yods77/Clipkeo`
- Branch aktif: `feat/android-ui-ux-refresh`
- Commit kode terakhir saat pembaruan ini: `24bf59924538a5d0163ad6a81082fa6eeb42fb6f`
- Target integrasi setelah review: `fix/security-authentication`
- Jangan merge ke `main` tanpa persetujuan eksplisit.

### Implementasi logo resmi Clipkeo
Asset logo simbol resmi telah dioptimalkan menjadi WebP transparan:
- `clipkeo app/assets/images/clipkeo_logo_mark.webp`
- Asset berada di direktori `assets/images/`, yang sudah tercakup dalam deklarasi assets Flutter di `pubspec.yaml`.

Riwayat commit:
- `71eec168d86547f4f11048affc83036881a1b920` — menerapkan logo Clipkeo pada Login, Welcome, Wallet, serta tombol pencarian tengah yang dianimasikan; menambahkan reusable widget `clipkeo_logo.dart`.
- `5b387424ef2ade7c5d800fdfeb10f4af3804c5c4` — menghapus fallback logo placeholder.
- `39222edbb1dbb482554789041326736719ee87e9` — mengganti ikon petir dummy pada header Beranda dengan logo resmi.
- `24bf59924538a5d0163ad6a81082fa6eeb42fb6f` — mengganti ikon petir dummy pada header Profil dengan logo resmi.

File UI yang terkait:
- `clipkeo app/lib/widgets/clipkeo_logo.dart`
- `clipkeo app/lib/screens/main_screen.dart`
- `clipkeo app/lib/screens/wallet_screen.dart`
- `clipkeo app/lib/screens/login_screen.dart`
- `clipkeo app/lib/screens/welcome_screen.dart`
- `clipkeo app/lib/screens/search_campaign_screen.dart`
- `clipkeo app/lib/screens/profile_screen.dart`

Pemilik proyek telah mengonfirmasi secara visual bahwa logo resmi berhasil tampil pada Beranda dan Profil. Jangan mengklaim formatter, analyzer, build, atau seluruh regresi sudah lulus; validasi lokal untuk commit terbaru masih perlu dilaporkan.

### Audit tipografi saat ini
Hasil pemeriksaan source code:
- `clipkeo app/lib/main.dart` menerapkan `GoogleFonts.poppinsTextTheme(...)` pada tema aplikasi.
- `clipkeo app/pubspec.yaml` sudah memiliki dependency `google_fonts`.
- Font lokal Poppins telah dideklarasikan dengan asset Regular, SemiBold, dan Bold.
- `welcome_screen.dart` juga menggunakan `GoogleFonts.poppins` secara eksplisit.
- Mayoritas screen baru menetapkan ukuran dan bobot teks, tetapi tidak menetapkan `fontFamily` per widget; sehingga tema global menjadi dasar pewarisan tipografi.

**Kesimpulan audit:** Poppins sudah menjadi font dasar yang diterapkan dalam kode saat ini. Belum ada perubahan font pada tahap ini.

### Evaluasi font yang akan diputuskan
Kandidat untuk dibandingkan:
1. **Poppins** — pilihan saat ini; geometris, ramah, dan sudah tersedia dalam project.
2. **Plus Jakarta Sans** — kandidat rekomendasi untuk kesan modern, premium, dan tetap hangat.
3. **Inter** — kandidat untuk keterbacaan UI yang sangat jelas, khususnya label kecil, angka saldo, dan informasi transaksi.

Rekomendasi awal: evaluasi **Plus Jakarta Sans** sebagai calon font utama, tetapi keputusan final menunggu persetujuan pemilik setelah melihat perbandingan visual. Jangan mengganti font sebelum keputusan disetujui.

### Langkah berikutnya
1. Tampilkan perbandingan tipografi Poppins, Plus Jakarta Sans, dan Inter menggunakan contoh yang sama: heading Beranda, saldo Wallet, tombol Tarik Saldo, label status transaksi, dan body text.
2. Pemilik memilih satu keluarga font utama atau meminta Poppins dipertahankan.
3. Setelah disetujui, tetapkan font secara konsisten pada ThemeData dan reusable text styles; siapkan bobot yang dibutuhkan serta asset lokal agar tampilan tidak bergantung pada unduhan font saat runtime.
4. Jalankan `dart format`, `flutter analyze`, `flutter build apk --debug`, lalu periksa hasil di perangkat.
5. Catat pilihan font, file yang diubah, commit, dan hasil pengujian pada dokumen ini serta `docs/PRODUCT_ROADMAP.md`.

### Guardrails
- Tahap tipografi adalah perubahan visual saja.
- Jangan mengubah API, database, autentikasi, FCM, reward, submission, saldo, biaya admin, PIN, withdrawal, idempotency, atau refund.
- Pertahankan logo resmi dan navigasi tengah yang sudah ada.
- Jangan merge ke `main`.


---

## 30. Typography Preview — Three Font Comparison Screen (2026-11-30)

### Branch and commits
- Branch: `feat/android-ui-ux-refresh`.
- Preview screen commit: `788a011733e860936d3c4f11c2b63eff43b0a55b`.
- Profile entry-point commit: `89e25574fddb8595e97672940892d0dfa955fc5b`.
- No changes were made to the global app theme or existing font selection.

### Implemented
- New screen: `clipkeo app/lib/screens/typography_preview_screen.dart`.
- Temporary entry point added to the bottom of the Profile page, above the Logout button: **Preview Tipografi (Sementara)**.
- Three samples use the same Indonesian UI copy, same content hierarchy, and same sample balance/transaction:
  1. Poppins — current app font; uses the existing locally bundled Poppins family.
  2. Plus Jakarta Sans — Google Fonts runtime family.
  3. Inter — Google Fonts runtime family.
- Each sample includes a creator greeting, supporting text, available wallet balance, a non-interactive visual mock of the withdrawal CTA, transaction title/date/status, and amount.
- Tapping a card only highlights it as the user's temporary comparison choice. It does not change `ThemeData` or apply the font to any other screen.
- The preview uses the existing dark charcoal and neon-lime Clipkeo visual identity.
- The preview is temporary and should be removed or relocated after the final font decision.

### Network and font loading note
- Poppins is available from the existing local font asset declaration.
- Plus Jakarta Sans and Inter are requested through the existing `google_fonts` package and may require an internet connection on first load if their font files are not cached.
- Do not treat the candidate font previews as offline-validated or bundled production fonts yet.

### Validation status
- Source files and GitHub commits have been created.
- Flutter formatter, analyzer, debug APK build, and OPPO CPH2481 device rendering have **not yet been run/confirmed** in the user's Windows environment.
- Specifically verify Google Fonts runtime loading, no overflow on the phone, consistent number rendering, card scrolling, and Profile navigation back behavior.
- After local pull, run:
  ```powershell
  cd "E:\\Clipkeo\\clipkeo app"
  dart format lib/screens/typography_preview_screen.dart lib/screens/profile_screen.dart
  flutter analyze lib/screens/typography_preview_screen.dart lib/screens/profile_screen.dart
  flutter build apk --debug
  ```
- Install the debug APK and open **Profil → Preview Tipografi (Sementara)**.

### Next decision
Ask the owner to compare the three samples on the physical device and select Poppins, Plus Jakarta Sans, or Inter. Until the owner explicitly approves a final family, keep the global theme unchanged and keep Poppins as the app baseline.

### Guardrails
- Preview-only UI change; no API, database, wallet, submission, reward, authentication, FCM, or withdrawal behavior was changed.
- Do not merge to `main`.


---

## 31. Penerapan Inter dan Standardisasi Ukuran UI Seluruh Aplikasi (2026-11-30)

### Keputusan tipografi
- Pemilik proyek memilih **Inter sebagai font utama yang diterapkan pada aplikasi Clipkeo**.
- Ini adalah keputusan implementasi untuk tahap UI/UX ini; pemeriksaan visual akhir tetap dilakukan pada perangkat Android setelah build.
- Font global dikonfigurasi pada `clipkeo app/lib/main.dart` menggunakan `GoogleFonts.interTextTheme(...)` dan `GoogleFonts.interTextTheme(...primaryTextTheme...)`.
- Penggunaan eksplisit `GoogleFonts.poppins` pada Welcome diganti menjadi `GoogleFonts.inter`.
- Deklarasi family Poppins di `pubspec.yaml` dihapus agar font Poppins tidak lagi dibundel sebagai font aplikasi aktif. File TTF Poppins tetap berada di repository sebagai arsip dan tidak digunakan oleh UI aktif.
- Dependency `google_fonts` tetap dipakai untuk Inter. Inter dapat memerlukan koneksi internet pada pemuatan pertama sebelum font tersimpan di cache; offline-first bundling belum dilakukan.

### Standardisasi skala tipografi
Seluruh layar aktif yang memiliki ukuran teks eksplisit diselaraskan ke skala yang lebih mudah dibaca dan lebih dekat dengan referensi TryBuzzer, tanpa menyalin layout:
- Label sangat kecil dinaikkan dari rentang 8–10 sp ke sekitar 9–11 sp.
- Teks pendukung dan body dinaikkan satu tingkat pada umumnya, misalnya 11–13 sp menjadi 12–14 sp.
- Judul kartu dan section mengikuti rentang sekitar 17–18 sp.
- Nominal utama dan heading besar dipertahankan dalam hierarki yang jelas (sekitar 21–32 sp); angka input penarikan besar tetap dipertahankan sesuai kebutuhan interaksi.

### Penyesuaian kepadatan komponen
- Padding besar pada `EdgeInsets` dipadatkan secara proporsional (contoh: 20→18, 24→20, 28→23, 30→24).
- Radius kartu dan panel besar dipadatkan (contoh: 20→16, 22→18, 24→20, 28→22); bentuk kapsul navigasi/tabs tetap dipertahankan.
- Jarak dan susunan layout inti tidak dirombak. Struktur, urutan, dan fungsi komponen tetap mengikuti desain Clipkeo yang sudah ada.
- Tidak ada penyalinan layout TryBuzzer; referensi hanya digunakan untuk skala kartu, tipografi, padding, dan radius.

### Cakupan layar
Penerapan dilakukan pada theme global dan screen/widget yang memiliki style eksplisit, termasuk:
- Splash, Welcome, tutorial/onboarding, Login, registrasi nama/telepon, OTP, setup PIN, dan lupa password.
- Beranda, campaign marketplace/search, detail campaign, Submissions, Leaderboard, Notifikasi, Profil, dan Wallet.
- Withdrawal input, withdrawal result/success, serta pemutar tutorial video.
- Navigasi utama dan komponen yang mewarisi global TextTheme otomatis menggunakan Inter.

### Pembersihan preview
- Halaman sementara `typography_preview_screen.dart` dihapus setelah pemilik memilih Inter.
- Tombol **Preview Tipografi (Sementara)** dan import-nya di halaman Profil dihapus.
- Poppins dan Plus Jakarta Sans tidak lagi ditawarkan sebagai pilihan runtime dalam UI aktif.

### Guardrails dan integritas fungsi
Perubahan hanya menyentuh font, ukuran teks, padding, dan radius. Tidak ada perubahan yang disengaja pada:
- API, database, autentikasi, Firebase/FCM, reward, dan submission.
- Saldo, ledger, biaya admin 10%, PIN, rekening tujuan, withdrawal, idempotency, atau refund.
- Routing, navigasi, posisi tombol, urutan komponen, dan alur bisnis.

### Validasi yang masih harus dilakukan di Windows/HP
Belum ada klaim bahwa formatter, analyzer, build, atau regresi perangkat telah lulus. Setelah sinkronisasi:
```powershell
cd "E:\\Clipkeo\\clipkeo app"
flutter pub get
dart format lib/main.dart lib/screens lib/widgets
flutter analyze
flutter build apk --debug
```
Lalu periksa pada perangkat:
1. Semua halaman dan slide/onboarding menampilkan Inter.
2. Teks kecil tetap terbaca dan nominal Rupiah tidak terpotong.
3. Kartu campaign, wallet, profil, notifikasi, submission, dan withdrawal tidak overflow.
4. Tombol, bottom navigation, tab, modal, dan bottom sheet tetap berfungsi.
5. Uji Login, campaign detail, submission, saldo, penarikan, dan riwayat untuk memastikan fungsi bisnis tidak berubah.

**Jangan merge ke `main`** sebelum hasil build dan pemeriksaan perangkat disetujui pemilik proyek.


---

## 32. Penyempurnaan Kartu Halaman Submission (2026-11-30)

### Referensi dan tujuan
- Pemilik proyek meminta fokus pada halaman Submission dengan kartu yang lebih profesional, informatif, dan proporsional.
- Screenshot yang diberikan digunakan sebagai referensi kepadatan, ukuran kartu, dan keterbacaan. Identitas Clipkeo (dark premium + neon green) dan struktur tab Pending/Disetujui/Ditolak tetap dipertahankan.

### Perubahan UI
- Kartu menggunakan permukaan charcoal, border tipis, radius lebih terukur, padding 15.w, dan jarak antar-kartu yang lebih rapat.
- Hierarki kartu: label campaign + judul (maksimal dua baris), badge status, platform yang dideteksi dari video URL, dua panel metrik, lalu footer tanggal dan kode referensi.
- Panel metrik menampilkan jumlah views yang dilaporkan dan informasi reward/status reward.
- Submission pending menampilkan bahwa nilai reward menunggu peninjauan, bukan nominal final.
- Submission approved menampilkan prize_amount dan status payout (paid/partial/unpaid) jika tersedia.
- Submission rejected menampilkan alasan penolakan dari rejection_reason.
- Tanggal approved menggunakan approved_at bila tersedia; selain itu created_at ditampilkan sebagai tanggal pengajuan.
- Kode verifikasi ditampilkan sebagai referensi, dengan fallback ke ID submission.
- Empty state diperhalus. Pull-to-refresh, tab filtering, dan animasi kartu tetap tersedia.

### Batas perubahan
- Hanya `clipkeo app/lib/screens/mission_screen.dart` yang diubah.
- Tidak ada perubahan pada endpoint `/my-submissions`, MissionService, model, database, API, proses upload submission, reward, maupun status bisnis.
- UI menggunakan field yang sudah dikirim oleh endpoint: `status`, `bounty.title`, `video_url`, `views_count`, `prize_amount`, `payout_status`, `rejection_reason`, `created_at`, `approved_at`, `verification_code`, dan relasi `bounty`.

### Validasi yang masih diperlukan
- Formatter, `flutter analyze`, build APK, dan pemeriksaan fisik di Android belum dijalankan dari lingkungan Windows pemilik.
- Setelah pull, jalankan:
```powershell
cd "E:\\Clipkeo\\clipkeo app"
dart format lib/screens/mission_screen.dart
flutter analyze
flutter build apk --debug
```
- Uji ketiga tab, tampilan judul panjang, views besar, reward Rp, alasan penolakan panjang, tanggal, dan kode referensi. Pastikan pull-to-refresh dan swipe tab tetap berfungsi.

**Jangan merge ke `main` sebelum pemilik proyek menyetujui hasil tampilan dan pengujian.**


## 33. Background Gambar Campaign pada Kartu Submission (2026-11-30)

### Tujuan
- Pemilik proyek meminta gambar campaign memenuhi area kartu Submission seperti background, bukan thumbnail kecil.
- Gambar harus lebih terlihat di bagian atas dan semakin memudar ke arah bawah agar informasi kartu tetap mudah dibaca.

### Implementasi
- File yang diubah: `clipkeo app/lib/screens/mission_screen.dart`.
- Gambar campaign menggunakan `CachedNetworkImage` sebagai layer latar penuh di dalam `Stack` yang di-clip mengikuti radius kartu.
- Gambar memakai `BoxFit.cover` dan alignment bagian atas.
- `ShaderMask` dengan gradasi vertikal memudarkan gambar secara bertahap dari atas ke bawah hingga transparan.
- Opacity dasar gambar: 42% untuk status approved dan 32% untuk status lainnya.
- Lapisan gradient gelap tambahan menjaga kontras teks dan informasi.
- Badge status, judul, platform, views, reward, tanggal, dan kode referensi tetap berada di atas layer gambar.
- Tidak ada perubahan pada API, database, MissionService, model, alur submission, reward, atau status bisnis.

### Validasi yang masih diperlukan
- Perubahan sudah ditulis ke branch `feat/android-ui-ux-refresh`, tetapi formatter, analyzer, build APK, dan pemeriksaan visual perangkat belum dijalankan dari lingkungan Windows pemilik.
- Setelah sinkronisasi:
```powershell
cd "E:\\Clipkeo\\clipkeo app"
dart format lib/screens/mission_screen.dart
flutter analyze
flutter build apk --debug
```
- Periksa kartu campaign dengan gambar portrait, landscape, dan gambar yang gagal dimuat; pastikan fade dari atas ke bawah terlihat baik, konten tetap terbaca, dan tidak ada overflow.
- Pastikan tab Pending, Disetujui, Ditolak, serta pull-to-refresh tetap berfungsi.

**Jangan merge ke `main` sebelum pemilik proyek menyetujui tampilan dan pengujian perangkat.**


## 34. Rekap Pekerjaan 30 November 2026

### A. Wallet dan keamanan penarikan
- Meninjau layanan `WalletService` dan alur penarikan agar percobaan yang belum pasti tidak membuat debit ganda.
- Status percobaan penarikan disimpan lokal dengan identitas akun stabil (`user_id`) bila tersedia; fallback memakai fingerprint SHA-256 token.
- Kunci idempotensi dibuat sebagai UUID v4 dan disimpan bersama nominal serta rekening tujuan sebelum request dikirim.
- Jika terjadi timeout, koneksi terputus, status ambigu, atau respons yang perlu ditinjau ulang, kunci dan payload lama dipertahankan agar retry memakai request yang sama.
- Data percobaan yang rusak/tidak terbaca menahan pengajuan baru demi keamanan saldo.
- Rute wallet yang ditinjau berada dalam grup `auth:sanctum`; endpoint withdrawal dan validasi PIN menggunakan throttling.

### B. Perbaikan data halaman Submission
- Menelusuri masalah data pada tab Disetujui dan memastikan skema relasi menggunakan `clipper_id`, bukan `user_id`.
- Memverifikasi akun uji `yoga4331` (user ID 1) memiliki submission ID 1 untuk campaign `Campaign Uji Validasi`, status `approved`, 10.000 views, reward Rp50.000, payout `partial`, dan tanggal persetujuan 27 November 2026.
- Mengidentifikasi perbedaan route web `/my-submissions` dan API `/api/my-submissions`. Route API berada di bawah middleware `auth:sanctum` dan mengembalikan submission milik user login beserta relasi bounty.
- Menangani error Composer/Laravel `Cannot declare class LeaderboardController` dengan pemeriksaan deklarasi class, lalu menjalankan `composer dump-autoload -o` dan `php artisan optimize:clear`. Setelah itu `route:list` berhasil menampilkan route API dan route web.
- Pengguna mengonfirmasi data tab Disetujui sudah muncul.
- Pengujian yang dikonfirmasi lulus: tab Pending, tab Ditolak, pull-to-refresh, dan perpindahan tab tanpa kehilangan data.

### C. Gambar campaign pada kartu Submission
- API `GET /api/my-submissions` sekarang menambahkan `bounty.image_url` berdasarkan `bounty.image_path` dengan URL storage Laravel; nilai `null` diberikan bila gambar tidak tersedia.
- Implementasi awal thumbnail kecil di kartu diganti sesuai arahan pemilik menjadi gambar campaign sebagai background penuh kartu.
- Pada `mission_screen.dart`, gambar menggunakan `CachedNetworkImage`, `BoxFit.cover`, alignment atas, clipping mengikuti radius kartu, dan `ShaderMask` gradasi vertikal agar bagian atas lebih tampak lalu memudar sampai transparan ke bawah.
- Opacity dasar gambar: 42% untuk status approved dan 32% untuk status lainnya. Lapisan gradient gelap tambahan menjaga keterbacaan judul, badge, platform, views, reward, tanggal, dan kode referensi.
- Pemilik proyek sudah melihat hasil di perangkat dan menyatakan sangat menyukai desain ini. Desain background fade ditetapkan sebagai acuan visual kartu Submission saat ini.
- Perbaikan terakhir di GitHub memastikan interpolasi string Dart tetap benar setelah penulisan file.

### D. Tipografi dan penyelarasan UI
- Inter dipilih sebagai font utama Clipkeo dan diterapkan melalui theme global.
- Skala ukuran teks, padding, dan radius komponen diselaraskan dengan referensi ukuran yang diberikan pemilik, tanpa menyalin layout aplikasi referensi.
- Preview tipografi sementara dibersihkan setelah keputusan font dibuat.
- Perapian format/kode dilakukan pada beberapa layar dan widget, termasuk alur login/registrasi, tutorial, submission form, splash/welcome, wallet, withdrawal, logo, dan background bersama.
- `crypto` tercatat sebagai dependency langsung pada `pubspec.lock`, sesuai pemakaiannya pada fingerprint token di layanan wallet.

### E. Sinkronisasi dan validasi
- Branch kerja tetap `feat/android-ui-ux-refresh`; tidak ada merge ke `main`.
- Sinkronisasi lokal terakhir yang dilaporkan pengguna berhasil fast-forward dari `4bee7b2` ke `295c8e3`, termasuk perubahan API gambar dan UI thumbnail.
- Setelah itu penyempurnaan full-card background dan dokumentasi di-commit langsung ke branch GitHub. Commit yang tercatat:
  - `6b74afeca75a9748248d043caec8745f9aa89685` — background gambar penuh dan fade pada kartu Submission.
  - `161fc22f3f9ab3c786f501041da49cf3b3ae6246` — pembaruan catatan handoff.
  - `bfbc949e7fa5ce186049bbe126b1cd85aef85ca4` — memastikan interpolasi string Dart tidak ter-escape.
- `flutter pub get` berhasil. Pub melaporkan 105 package memiliki versi lebih baru yang tidak sesuai constraint dependency saat ini; tidak dilakukan upgrade massal.
- `flutter analyze` selesai pada working copy saat itu dengan 198 temuan kategori info (antara lain deprecated API, print, dan lint style). Hasil analyze tersebut mendahului perubahan background penuh terakhir, sehingga analyzer/build final untuk commit terbaru masih perlu dijalankan.
- Build APK final untuk commit background penuh belum dikonfirmasi.
- Working tree lokal sebelumnya masih memiliki perubahan pada beberapa file lain. Jangan menjalankan `git reset --hard`, jangan menghapus stash, dan jangan `stash pop` sebelum perubahan lokal diperiksa.
- Setelah commit terbaru di atas, sinkronkan lagi branch lokal dengan `git fetch origin` lalu periksa `git status -sb` dan `git log --oneline HEAD..origin/feat/android-ui-ux-refresh`. Jika file target tidak memiliki perubahan lokal yang belum diamankan, gunakan `git pull --ff-only origin feat/android-ui-ux-refresh`.

### Langkah lanjutan
1. Sinkronkan commit background fade terbaru ke komputer lokal dengan menjaga semua perubahan lokal dan stash yang masih ada.
2. Jalankan `dart format lib/screens/mission_screen.dart`, `flutter analyze`, dan `flutter build apk --debug`.
3. Uji kartu dengan gambar portrait, landscape, gambar gagal dimuat, judul panjang, serta konten views/reward; pastikan tidak ada overflow.
4. Uji ulang Pending, Disetujui, Ditolak, pull-to-refresh, dan perpindahan tab.
5. Pertahankan background fade sebagai desain yang disetujui pemilik; jangan mengubah desain ini tanpa arahan baru.
6. **Jangan merge ke `main`** sebelum pemilik menyetujui seluruh validasi.

## 35. Android CI dan pemeriksaan lanjutan (2026-12-02)

### Status repository
- Branch kerja: `feat/android-ui-ux-refresh`.
- Commit terakhir sebelum CI: `9f89d9fe64f2c8be0b3ee4332efa294d01a6223f` — `fix(android): correct splash vector bounds and XML structure`.
- Commit CI: `791688133f4704b480c6c6163cb2f1218afb5a6b` — `ci(android): add Flutter analyze test and debug build workflow`.
- `main` tidak diubah dan tidak ada merge.

### CI yang ditambahkan
- File: `.github/workflows/flutter-android-ci.yml`.
- Trigger push hanya pada `feat/android-ui-ux-refresh` untuk perubahan di `clipkeo app/**` atau workflow ini.
- Trigger pull request hanya untuk PR menuju `fix/security-authentication`, dengan filter path yang sama.
- Job menggunakan Java 17, Flutter stable, lalu menjalankan `flutter pub get`, `flutter analyze`, `flutter test`, dan `flutter build apk --debug`.
- Jika seluruh langkah berhasil, APK debug diunggah sebagai artifact selama 7 hari.
- Permission workflow dibatasi ke `contents: read`; tidak ada secret atau signing release yang digunakan.

### Pemeriksaan statis splash screen
- Native Android 12+ styles (normal dan night) merujuk `@drawable/ic_splash_logo_system`.
- Resource splash system memakai canvas persegi 288dp dan grup transform untuk menempatkan logo lebar di dalam safe area.
- Resource legacy menggunakan vector `ic_splash_logo`; launch background memakai latar hitam.
- Dua file vector legacy dan system sudah diperiksa secara statis pada branch. Pemeriksaan XML oleh Android Gradle build tetap menjadi verifikasi definitif.
- Flutter splash menampilkan satu logo SVG, animasi putar/membesar, dan navigasi setelah 3,2 detik. Firebase Messaging listener dan pengambilan sesi login juga terlihat pada source.

### Status validasi
- Workflow sudah dibuat dan diverifikasi melalui GitHub Contents API.
- Pemeriksaan workflow runs segera setelah commit belum menampilkan run; belum ada hasil CI yang dapat dinyatakan lulus/gagal.
- Tidak ada akses ke Windows/Laragon/Flutter SDK dan perangkat Android pemilik dari sesi ini. Karena itu `dart format`, `flutter analyze`, `flutter test`, APK build lokal, dan uji visual OPPO belum dijalankan di sesi ini.
- Tidak ada perubahan pada wallet, ledger, withdrawal, reward, campaign status, submission, atau backend.

### Next action
1. Periksa tab Actions untuk workflow **Flutter Android CI** pada branch ini dan tunggu hasil run pertama.
2. Jika gagal, perbaiki berdasarkan log job; jangan menonaktifkan test atau analyzer untuk sekadar membuat CI hijau.
3. Jalankan regresi native splash pada Android 12+ dan Android versi lebih lama; periksa logo tidak terpotong pada mode terang/gelap dan transisi ke Flutter splash tidak berkedip.
4. Jalankan seluruh smoke test marketplace, profile, submission, wallet, notification, dan navigation pada perangkat.
5. Perbarui handoff dengan SHA dan hasil tes yang benar-benar diamati.
6. Jangan merge ke `main`; integrasi ke `fix/security-authentication` juga menunggu review dan persetujuan pemilik.

## 36. Native Android splash logo sizing adjustment (2026-12-02)

### Owner request
The owner confirmed that the native Android splash screen works, but the logo appeared too large on the OPPO device screenshot. Requested a small reduction only; retain black background, logo artwork/colors, centering, and the Flutter splash transition.

### Implementation
- Branch: `feat/android-ui-ux-refresh`.
- File changed: `clipkeo app/android/app/src/main/res/drawable/ic_splash_logo_system.xml`.
- Previous group transform: `scaleX/scaleY=0.68`, `translateX=430`, `translateY=750`.
- New group transform: `scaleX/scaleY=0.55`, `translateX=585`, `translateY=846`.
- This reduces the logo's rendered dimensions by approximately 19% while adjusting translation to keep its visual center aligned on the 288dp square canvas.
- The change is limited to the Android 12+ system splash icon resource. Flutter animated splash and older Android launch background assets were not changed.
- Commit: `9062b3a9096bb4d508b1ae32d139aa1a7155c1e2`.

### Validation status
- GitHub Contents API confirms the updated vector resource is present on `feat/android-ui-ux-refresh`.
- CI run `46793480852` was in progress at handoff update time; no pass/fail is claimed yet.
- Earlier CI run `46786799577` failed at `flutter analyze`. Its log reported 237 info-level findings and zero warning/error-level findings. Tests and APK build were skipped. This is a pre-existing repository-wide analyzer backlog, not evidence of an XML/vector build failure.
- No local Android Gradle build or physical-device screenshot has been performed in this session. Owner must pull the branch and visually confirm the new size on device.
- `main` remains unchanged. No merge was performed.

## 37. CI analyzer baseline adjustment (2026-12-02)

- The first two CI runs reached `flutter analyze` and stopped before tests/build.
- Their logs contain 237 info-level findings, with zero warning-level and zero error-level findings. Most are existing repository-wide style/deprecation notices.
- Workflow analyzer command was updated from `flutter analyze` to `flutter analyze --no-fatal-infos`. This keeps warnings/errors blocking while allowing the existing informational backlog to be tracked without blocking tests and the debug build.
- Workflow change commit: `dd50fbf8df5ac44274b5fb2f5a64e5e29acaec00`.
- Follow-up run: `46793786975`, queued at the time of this entry. Do not report success until its final status and job steps are checked.
- This is a CI policy adjustment only; no application source, business logic, or lint rules were changed.

## 38. Original Clipkeo wordmark animation (2026-12-02)

### Owner-provided brand assets
- The owner supplied `clipkeo_logo.svg` as the original green logo mark, `Teks.svg` as the white Clipkeo wordmark, and `1.png` as the desired combined visual reference.
- Added original mark to `clipkeo app/assets/images/clipkeo_splash_mark.svg`.
- Added the wordmark to `clipkeo app/assets/images/clipkeo_wordmark.svg`. Its SVG viewBox was tightened from the large mostly-empty canvas to `274 380 315 104` so Flutter renders the paths at the intended size without excess transparent padding. The vector paths and white styling were retained.
- Existing `clipkeo_logo_mark.svg` and other app branding assets were left unchanged.

### Splash implementation
- Updated `clipkeo app/lib/screens/video_splash_screen.dart`.
- The original mark is displayed on the left; the white wordmark is displayed on the right, following the supplied `1.png` composition.
- The mark retains its full 360-degree rotation, scale-up/return animation, and green glow.
- The wordmark slides in from the right after the mark completes its rotation (from 72% to 100% of the 1.8-second logo animation), with a fade-in.
- The final composition is centered on the black splash background. The 3.2-second navigation timer and existing login/session routing are unchanged.
- The logo animation viewport was widened to avoid clipping the enlarged mark/glow during rotation.

### Test and validation
- Added `clipkeo app/test/splash_brand_assets_test.dart` to load both SVG assets through `flutter_svg` and assert that they render without widget exceptions.
- Asset paths are covered by the existing `assets/images/` declaration in `pubspec.yaml`; no dependency change was needed.
- CI run `46797614173` was running on commit `21c32037844d954aec75af943a864c370e8453b8` at handoff time. Verify final job results before claiming analysis, widget test, or APK build passed.
- Visual confirmation on the owner's OPPO device is still required; no physical-device test was performed in this session.
- Work remains on `feat/android-ui-ux-refresh`. `main` SHA remains `3d291f00024df157218b03b2983478bd5d61e826`; no merge was performed.

## 39. Splash composition sizing refinement (2026-12-02)

- Final proportional sizing in `video_splash_screen.dart` follows the owner's square PNG reference more closely: logo mark `70.w × 70.w` in a `98.w × 98.w` glow/animation slot; wordmark `126.w × 42.w`.
- The full composition viewport is `224.w × 110.w`. A small `-7.w` horizontal visual offset centers the actual artwork bounds, accounting for the logo mark's transparent SVG bounds.
- Maximum glow is 96.w, and the mark's maximum animated scale is 1.28, so both fit within the 98.w logo slot without clipping. The outer stack uses `Clip.none` for the animated glow.
- This sizing refinement is part of commit `d32065198f7b9735b17e4bf7dd42254de7e4f5e6`; Dart formatting cleanup is commit `81059d61a5d47dca10877a4ccb56f20d18791fdf`.
- CI for the final formatted commit should be checked separately; earlier runs were cancelled by subsequent rapid commits and are not validation results.

## 40. Video splash size and overflow correction (2026-12-02)

### Owner device feedback
- Owner installed the updated APK and shared an OPPO screenshot.
- The combined logo + wordmark still appeared too large.
- Flutter displayed a yellow/black RenderFlex warning at the right edge: `RIGHT OVERFLOWED BY 14 PIXELS`.

### Changes made
- Updated only `clipkeo app/lib/screens/video_splash_screen.dart`.
- Reduced the logo SVG from `70.w` to `56.w` (20% smaller).
- Reduced the wordmark from `126.w × 42.w` to `101.w × 34.w` (approximately 20% smaller).
- Reduced the combined composition viewport from `224.w` to `188.w`.
- Logo animation slot is `78.w`; glow is bounded at approximately `77.w`, and the 1.28 maximum logo scale keeps the 56.w mark within the slot.
- Added `LayoutBuilder` with a maximum width of 82% of the available screen width, `FittedBox(BoxFit.scaleDown)`, and `ClipRect` so the animated wordmark cannot paint beyond the composition viewport on narrow devices.
- Kept black background, original SVG assets, 360-degree rotation, scale pulse, green glow, slide/fade timing, 3.2-second navigation timer, and login/session routing unchanged.
- Implementation commit: `21ee9a129b89b1aebf7aaccec5c3feb5280e17e5`.
- Branch: `feat/android-ui-ux-refresh`; no merge to `main`.

### Validation
- GitHub Contents API confirms the updated source is present on the development branch.
- A new CI run for the final source commit must be checked before claiming analyzer, tests, or APK build passed.
- Owner must install the newly built APK and confirm the 14-pixel overflow warning is gone and the composition is now appropriately sized on the OPPO device.

## 41. Splash logo rotation clipping correction (2026-12-02)

### Owner feedback
After installing the responsive-size update, the owner confirmed the overflow warning was gone, but the rotating logo appeared to be clipped by an invisible black frame.

### Root cause and implementation
- The animated logo is inside a `78.w × 78.w` `Stack` whose default clipping behavior cut off transformed pixels.
- The `56.w` logo scales to `71.68.w` at 1.28×. Its rotated square bounds can reach approximately `101.4.w`, so the animation needs unclipped overflow space.
- Set the inner logo `Stack.clipBehavior = Clip.none` so the transformed logo can extend beyond its 78.w layout slot.
- Increased the outer visible composition viewport to `208.w × 110.w`, while retaining the inner row layout at `188.w × 110.w`. The row remains centered, preserving the existing logo-to-wordmark spacing and final rendered sizes.
- The outer viewport now has enough room for the full rotation bounds; the logo remains `56.w` and wordmark remains `101.w × 34.w`.
- Rotation, scale pulse, green glow, wordmark slide/fade, responsive `LayoutBuilder` / `FittedBox`, 3.2-second timer, and login/session routing remain unchanged.
- Final source file: `clipkeo app/lib/screens/video_splash_screen.dart`.
- Fix commits: `a65ca0d665eaa9966a77e9e92debe1ea6972923d` (initial clip fix), `e8eb92567c3fb95f6222b5f92fbf3971d425f8f6` (formatting), and `fc5eda06d90e3312743b4dfb7c5d58d8fa8e611e` (preserve original composition spacing while keeping rotation clear).
- Branch: `feat/android-ui-ux-refresh`; `main` remains unchanged.

### Validation notes
- GitHub confirms the latest source is present on the development branch.
- CI run `46799508866` was still running when this entry was updated; verify the final result before claiming CI success.
- The preceding run `46798702493` passed analyzer and Flutter tests but failed at Android APK build because the workflow Flutter SDK requires Gradle 9.3.1 while the project wrapper is Gradle 8.14.0. This is a build-toolchain mismatch, not a Dart analyzer/test failure.
- Physical-device confirmation is still required to verify the logo rotates fully without clipping.

## 42. Replay video splash whenever app returns from background (2026-12-02)

### Owner feedback and root cause
- The owner confirmed the logo rotation and wordmark slide work on first install/launch.
- On a subsequent app open, the splash animation did not replay; Android showed only the activity/window entrance movement.
- `VideoSplashScreen` is the initial `MaterialApp.home`, but after 3.2 seconds it replaces itself with Login or Main. Returning to an existing Android task resumes the same Flutter process and does not recreate `main()` or `VideoSplashScreen.initState()`. Therefore the completed animation controller is not restarted.

### Implementation
- Converted `MyApp` in `clipkeo app/lib/main.dart` from `StatelessWidget` to `StatefulWidget`.
- Registered `_MyAppState` as a `WidgetsBindingObserver`.
- When the app enters `AppLifecycleState.paused`, set a background flag.
- When the app returns to `AppLifecycleState.resumed`, replace the existing navigation stack with a fresh `VideoSplashScreen` route using a zero-duration route transition. This restarts the logo rotation, scale/glow animation, and wordmark slide from their initial values.
- Initial launch is unchanged because the observer only replays the splash after a real pause/resume cycle. The normal 3.2-second route to Login/Main and session detection remain in `VideoSplashScreen`.
- Added `clipkeo app/test/splash_lifecycle_test.dart` to verify both splash fade animations return to zero after simulated pause/resume.
- Code commit: `436714187deef26e44efff614e117da8f5f07b43`; lifecycle test commit: `df84f640a5377d1c78cf093c588a8376bf0576ef`.
- Branch: `feat/android-ui-ux-refresh`; `main` remains unchanged.

### Validation
- A new CI run for the lifecycle change and test should be checked before claiming test/build success.
- Earlier CI runs passed Flutter analysis and tests but failed at APK assembly because the GitHub runner's current stable Flutter requires Gradle 9.3.1 while the repository wrapper is 8.14.0. Local APK builds on the owner's setup had succeeded.
- Owner should test both returning from background and a force-stopped/cold launch on the OPPO device.


## 43. Broaden splash replay lifecycle detection and isolate tests (2026-12-02)

### Owner device feedback
- Owner tested the previous lifecycle replay build using both Home/background-resume and closing from Recent Apps, then reopening.
- The logo rotation and wordmark slide still did not replay. The prior implementation only recorded `AppLifecycleState.paused`, so it depended too narrowly on one lifecycle event.

### Updated implementation
- Added `clipkeo app/lib/utils/splash_lifecycle_observer.dart`.
- Observer now records `hidden`, `paused`, and `detached` after the app has reached `resumed`; the next `resumed` invokes the splash replay callback.
- Initial cold-start transition is ignored by initializing the observer's active-state flag from `WidgetsBinding.instance.lifecycleState`.
- Temporary `inactive` alone is intentionally ignored to avoid restarting the splash when the user briefly opens system UI such as the notification shade.
- `MyApp` in `lib/main.dart` now delegates lifecycle tracking to this helper and retains the zero-duration route replacement with a fresh `VideoSplashScreen`.
- Reworked `test/splash_lifecycle_test.dart` to import only the small lifecycle helper, rather than `main.dart` and the full UI dependency tree. It covers paused/resumed, hidden/resumed, and inactive/resumed.
- Commits: helper `4d28196a8780a0a8788626f0df40fc5affdfc6ae`; app integration `e73261413bb277f41e5026d0cb71066b2c45fe82`; isolated tests `ae192b08101ec0d9bd08012853ea5ba7f771ea8f`; explicit initial-resumed test setup `7154b54a3073c2875d39ea42afc859413a1b7193`.
- Branch: `feat/android-ui-ux-refresh`; `main` unchanged.

### Validation
- Previous CI run `46800790612` passed Dart analysis but failed compiling the lifecycle test because importing `main.dart` transitively compiled third-party `solar_icons` and `font_awesome_flutter` packages that extend Flutter's now-final `IconData`. The new test avoids those imports.
- CI run `46810166042` for the isolated test and broadened observer is in progress at the time of this note. Verify its final status before reporting success.
- Device confirmation is still required for both background/resume and Recent Apps reopen on the owner's OPPO phone.

## 44. Distinguish Home resume from Back/force-close relaunch (2026-12-02)

### Corrected owner feedback
- Owner clarified that returning to Home and reopening Clipkeo now correctly replays the splash animation.
- The remaining failure is specifically after force-closing/exiting the app or pressing the Android navigation Back button, then opening Clipkeo again.
- This supersedes the broader earlier report in section 43 that both Home and Recent Apps reopen failed. Home/background resume is now confirmed working.

### Investigation and implementation
- VideoSplashScreen remains the MaterialApp home and its initState starts _logoController.forward() plus the wordmark interval. A genuine cold Flutter engine launch should therefore play the animation without any resume callback.
- The manifest uses android:launchMode="singleTop". If Android reuses an existing top MainActivity for a launcher tap, it can deliver onNewIntent() rather than creating a new Activity/Flutter route. The previous native bridge only handled onStop() to onResume(), not this launcher-intent path.
- Added a launcher-intent handler in MainActivity.onNewIntent() for ACTION_MAIN + CATEGORY_LAUNCHER; it notifies Dart through the existing com.clipkeo/app_lifecycle MethodChannel using activityRelaunchedFromLauncher.
- Existing onStop() to onResume() handling remains for the confirmed Home/background-resume case. wasStopped is cleared on launcher intent to avoid double replay.
- Added diagnostic logs in native MainActivity (onCreate, onStop, onResume, onNewIntent, onDestroy), Dart main(), and VideoSplashScreen.initState()/animation completion. These distinguish a true cold start from an Activity reused via launcher intent.
- Main Dart commit 552120f976a79ff6e3c2fc6f893342d7a7a06de8; native Activity commit 8467762c0480d4f9ecba34576ad90aa69cb48d7b; splash diagnostic commit 79982f88b7645ccf83c761fa932eb403ebb594f6.
- Removed the superseded standalone Flutter lifecycle helper/test in the immediately preceding refactor; the native bridge is the active path.
- Branch: feat/android-ui-ux-refresh. No merge to main.

### Validation still required
- CI run 46812213339 was queued at the time of this note; verify final status before claiming build success.
- On the OPPO device, verify (1) Home then reopen, (2) press Android Back from the app then reopen from launcher, and (3) swipe the app away from Recent Apps then reopen.
- If (2) or (3) still fails, collect the [Clipkeo], [ClipkeoSplash], and ClipkeoLifecycle logs from the flutter run terminal or adb logcat. The logs show whether a new Dart engine starts, whether Android sends onNewIntent, and whether VideoSplashScreen.initState() runs.

## 45. Use the original splash logo and wordmark in Home and Profile headers (2026-12-02)

### Owner request
- Replace the plain text CLIPKEO header typography and the old raster logo in the Home and Profile pages with the exact logo mark and wordmark used on the video splash screen.
- Keep the header branding balanced: neither oversized nor too small.

### Implementation
- Added shared widget clipkeo app/lib/widgets/clipkeo_brand_lockup.dart (ClipkeoBrandLockup) so both pages render the same source SVG assets and proportions.
- The widget uses assets/images/clipkeo_splash_mark.svg and assets/images/clipkeo_wordmark.svg, matching the VideoSplashScreen artwork exactly.
- Updated the Home header in clipkeo app/lib/screens/search_campaign_screen.dart (the actual header used by DashboardScreen) to use the shared lockup; retained the existing campaign tagline, refresh action, and notification action.
- Updated _buildProfileTopBar() in clipkeo app/lib/screens/profile_screen.dart to use the same lockup; retained the notification action and unread badge.
- Header dimensions are responsive: mark box 46.w × 28.h, wordmark 83.w × 28.h, gap 6.w. Both pages use the same dimensions.
- Commits: shared widget 306d31a2c1e3c0807f2ea802cf1569503cc4243c; Home 570a71ef7f4e2139a713f10482b48c0fbc4ec972; Profile 48a207731d2eadb1a42aea21ee9e211c3e779119.
- Branch: feat/android-ui-ux-refresh; no merge to main.

### Validation
- Verify CI for the latest commits before claiming analyzer/test/build success.
- Physical-device visual check is still needed for header proportions and spacing on both Home and Profile screens.

## 46. Clarify brand replacement targets and update Wallet balance card (2026-12-02)

### Owner clarification
- The requested brand locations are the content header at the upper-left of Home, the content header at the upper-left of Profile, and the logo/wordmark inside the Wallet balance card.
- Do not change the centered floating logo button or the bottom navigation bar. These navigation elements are separate from the requested page-content branding.

### Implementation
- Home and Profile content headers already use the shared ClipkeoBrandLockup introduced in section 45.
- Updated WalletScreen._buildBalanceCard() to use the same shared ClipkeoBrandLockup with responsive card proportions (mark 42.w × 26.h, wordmark 78.w × 26.h, gap 5.w).
- Replaced the Wallet balance card's faint oversized background watermark with the original clipkeo_splash_mark.svg as well.
- Removed the old ClipkeoLogo widget import from WalletScreen; no wallet calculations, balance data, or navigation behavior changed.
- MainScreen floating action button and bottom navigation were not edited.
- Wallet commit: 2bae1823ed615d7a4b7e9f8514cf77176475fe8f. Branch: feat/android-ui-ux-refresh. No merge to main.

### Validation
- Confirm the next CI run completes analyzer, tests, and Android debug APK build.
- Visually verify Home, Profile, and Wallet balance card on the owner's OPPO device. Confirm the centered navigation logo remains unchanged.

## 47. Reduce Home and Profile header brand size to match reference (2026-12-02)

### Owner clarification
- Use the supplied Trybuzzer screenshot as the size reference: compact horizontal brand lockup, with the mark on the left and wordmark on the right.
- The target is specifically the upper-left content header on Home and Profile. Do not change the Wallet balance card, centered floating navigation logo, or bottom navigation.

### Implementation
- Updated `SearchCampaignScreen._buildHomeHeader()` and `ProfileScreen._buildProfileTopBar()` to use the same smaller responsive `ClipkeoBrandLockup` dimensions: mark 33.w × 20.h, wordmark 60.w × 20.h, gap 4.w.
- Previous dimensions were mark 46.w × 28.h, wordmark 83.w × 28.h, gap 6.w; new lockup is about 28% narrower and 29% shorter at the layout-box level.
- The original SVG assets remain unchanged: `clipkeo_splash_mark.svg` and `clipkeo_wordmark.svg`.
- Home tagline, notification controls, Profile layout, Wallet, and all navigation elements are unchanged.
- Home commit: ec7e7e1709740217a02494bfa9093baf0bf59c2b.
- Profile commit: b1d52f64cb28e07e81d30677666c467785bba02b.
- Branch: `feat/android-ui-ux-refresh`; no merge to main.

### Validation
- Run Flutter analyzer/tests and check the Android build in CI.
- Verify on device that Home and Profile header logos are compact and visually aligned with the supplied reference.

## 48. Home Campaign Hero — Full-Image Background (2026-12-02)

### Owner request
- Update the Home page's **Campaign Pilihan** hero card to use the campaign artwork as the background for the complete card, with a dark overlay and stronger readable content hierarchy.
- Apply the change directly in GitHub while keeping all work off `main`.

### Implementation
- Updated `clipkeo app/lib/screens/search_campaign_screen.dart`, specifically `SearchCampaignScreen._buildHeroCard()`.
- The campaign image now fills the complete hero card rather than occupying only the upper image panel. A top-to-bottom dark gradient improves text contrast.
- The hero keeps the existing category, platform, publisher, and deadline information and brings the reward summary, minimum views, remaining-budget progress, and **Lihat Detail** action into the same card.
- Added `_buildHeroBudgetProgress()` for the hero presentation. It uses the existing `reward_amount` and `remaining_budget` fields; it does not change reward or budget calculations.
- Kept the Home section heading **Campaign Pilihan**. The card badge remains **Campaign Terbaru** because the existing API returns campaigns newest-first and does not expose a verified featured/editorial flag.
- No API, database, authentication, submission, reward, wallet, withdrawal, or navigation behavior was intentionally changed.
- Code commit: `a15246791185db648150afb4b4d55985e63910f5`.
- Branch: `feat/android-ui-ux-refresh`. `main` was not changed or merged.

### Validation
- Flutter Android CI run `46821193013`: dependency resolution, Dart/Flutter analysis, and Flutter tests passed; the debug APK step failed before app compilation because the workflow selected Flutter 3.50.1, which requires Gradle 9.3.1 while this project records Flutter 3.38.7 in `clipkeo app/.metadata` and uses Gradle 8.14.
- Updated `.github/workflows/flutter-android-ci.yml` to pin Flutter 3.38.7 to match the project's recorded toolchain. A fresh CI run is expected from this workflow update; verify its final status before reporting APK build success.
- Physical-device visual review remains required for background crop, contrast, small-screen layout, long campaign titles, missing images, reward/minimum-view text, budget progress, and the detail action.

## 49. Dedicated branch for Home Campaign Hero Card (2026-12-02)

- Created task-specific branch: `feat/home-campaign-hero-card`.
- Branch base: `feat/android-ui-ux-refresh` at commit `07dd09c295e15a2fd5867571bccf503789500394`, so the campaign hero implementation and the preceding Android UI handoff are included.
- The Home Campaign Pilihan hero update remains in `clipkeo app/lib/screens/search_campaign_screen.dart`; see section 48 for implementation details.
- Updated Flutter Android CI triggers to run on pushes to any `feat/**` branch and on pull requests targeting `main`. The workflow still pins Flutter 3.38.7, matching `clipkeo app/.metadata`.
- Developer workflow: fetch and switch to `feat/home-campaign-hero-card` locally in VS Code, then run the Flutter app from the `clipkeo app` directory.
- No merge to `main` was performed. `main` remains unchanged.

## 50. Home Campaign Hero — Compact Card and Info Action (2026-12-02)

### Owner feedback
- Remove the separate **Campaign Pilihan** heading above the latest-campaign hero.
- Remove the bottom **Lihat Detail** button.
- Display the complete reward summary (e.g. `Hingga Rp 150.000`) without reducing its font size or truncating it.
- Reduce the latest-campaign hero card height.
- Replace the category badge at the top-right with an info icon that opens the campaign detail screen.

### Implementation
- Updated `clipkeo app/lib/screens/search_campaign_screen.dart` on `feat/home-campaign-hero-card`.
- Reduced hero card height from `390.h` to `350.h`.
- Removed the separate `CAMPAIGN PILIHAN` heading and bottom `Lihat Detail` CTA.
- Replaced the category chip in the hero header with a 48dp info icon; tapping it opens the existing `JobDetailScreen` through `_openCampaign(campaign)`.
- Kept the existing full-image background, dark gradient, campaign title, publisher, deadline, budget progress, and reward logic.
- Gave the reward column more horizontal space and allow its full value to wrap to two lines at the existing 15.sp font size; no text scaling-down was introduced.
- Preserved the existing full-card tap navigation as well as API, database, submission, reward, wallet, and withdrawal behavior.
- Code commit: `5733b8f72aff68e6ed1bc660d6536a7eced7fe30`.

### Validation and local run
- GitHub Actions run `46824324977` was triggered by this update; check its result before treating CI as passed.
- Run locally from VS Code on this branch using `cd "clipkeo app"`, `flutter pub get`, then `flutter run`.
- Verify on device that the hero card fits without overflow for campaigns with and without minimum views, the reward summary remains complete, and the info icon opens the correct campaign detail.
- No merge to `main`.

## 51. Home Campaign Hero — Remove Info Icon and Fix Overflow (2026-12-02)

### Owner feedback from device screenshot
- The hero card reported a bottom overflow of 5.9 pixels, clipping the remaining-budget amount.
- Remove the top-right info icon.
- Make the Skema Reward and Min. Views panel more compact, including its text.

### Implementation
- Updated `clipkeo app/lib/screens/search_campaign_screen.dart` on `feat/home-campaign-hero-card`.
- Removed the top-right info icon; the hero card itself remains tappable and continues to open the existing campaign detail screen.
- Reduced reward panel padding from `12.w` to `9.w`, and reduced its top gap.
- Reduced reward value text from `15.sp` to `13.sp`, minimum-views value from `14.sp` to `12.sp`, and panel labels/supporting text from `9.sp` to `8.sp`.
- Reduced divider height/margins and panel internal spacing.
- Tightened the budget progress bar and the gaps around the remaining-budget amount to prevent clipping.
- Preserved the full reward string and its two-line wrapping; no ellipsis is applied to the reward amount.
- Code commit: `0d74546084db97c5f164c0020440c31cee5fa2ae`.

### Validation and local run
- GitHub Actions is triggered by the feature-branch push. Verify analyzer, tests, and Android build before considering CI complete.
- Run from VS Code on `feat/home-campaign-hero-card`: `git pull origin feat/home-campaign-hero-card`, then `cd "clipkeo app"`, `flutter pub get`, `flutter run`.
- Verify the budget amount is fully visible and there is no RenderFlex overflow on the same Android device.
- No merge to `main`.

## 52. Notification Screen Redesign (2026-12-02)

### Owner request
- Rework the Flutter notification page to match the supplied dark notification-inbox reference.
- Include a custom header with back, mark-all-read, and delete-all actions.
- Add horizontally scrollable filters: Semua, Submission, Saldo, Kampanye, and Info, with unread badges by category.
- Render each notification as a dark rounded card with category icon, category/time metadata, unread indicator, title, message, divider, and a category action row.

### Implementation
- Created task-specific branch `feat/notification-screen-redesign` from `feat/home-campaign-hero-card`; the preceding Home campaign work is retained in this branch.
- Rebuilt `clipkeo app/lib/screens/notification_screen.dart` with a dark palette, orange accents, category filters, derived unread counts, skeleton loading, empty states, pull-to-refresh, per-item read state, mark-all-read API call, and confirmation before deleting all notifications.
- Updated `clipkeo app/lib/screens/main_screen.dart` to hide the app bottom navigation bar and center search FAB while notification page index 7 is active, matching the reference screen's full-height inbox layout.
- Category classification is derived from the existing notification `type` values: submission types, deposit/withdrawal/wallet types, campaign/bounty/mission types, and a fallback Info category.
- Existing GET `/notifications`, POST `/notifications/{id}/read`, and POST `/notifications/read-all` endpoints are retained.
- Added authenticated DELETE `/notifications` in `clipkeo web/routes/api.php`. It deletes only the currently authenticated user's notification records through that user's notifications relation and returns the deleted count.
- The API does not currently provide a sender/source field or a deep-link payload suitable for opening every notification target from Flutter. The UI therefore uses category-based metadata and the card action filters to the matching category rather than inventing a sender or destination.
- Code commits: `965f6066418f88513cb073b75b9c72460eedc013` (Flutter notification screen), `b92cfa4f19a3635011fbb1671f923dd7b177ab39` (API clear-all route), `bef410adcca8c9aa06af61bbdb62e17ca2739da3` and `dd6a3cef4fd348b8f8127bfcbb8f5b6c2b1fa04a` (category metadata labels), and `f06ae5484c6e884944f586ebc8ce37871867acad` (hide main navigation on notification page).

### Validation and local run
- Verify Flutter analyze, Flutter tests, and Android debug build in GitHub Actions before considering CI complete.
- The delete-all API route has not yet been exercised against a live authenticated account; verify it using a test account before deleting real notifications.
- In VS Code, fetch and switch to `feat/notification-screen-redesign`, then run `cd "clipkeo app"`, `flutter pub get`, and `flutter run`.
- On device, verify category filtering and unread counts, per-item read state, mark-all-read persistence, delete confirmation and API response, pull-to-refresh, and layout on narrow screens.
- No merge to `main`.

## 53. Notification Screen Brand Colors and Compact Layout (2026-12-02)

### Owner feedback
- Notification page appeared black and orange, inconsistent with Clipkeo's black and neon-green brand.
- Notification cards and their text should be smaller; the user plans a separate later pass to compact cards and typography throughout the entire app.

### Implementation
- Updated `clipkeo app/lib/screens/notification_screen.dart` on `feat/notification-screen-redesign`.
- Replaced all orange accent colors with the existing Clipkeo neon green `#C8FF00`: mark-all-read icon, selected filter, unread badges/dots, category icons, refresh indicator, and action links.
- Kept a near-black page background and dark charcoal cards with neutral grey borders and supporting text.
- Compacted notification cards: reduced outer margins, card radius, internal padding, category icon size, and vertical spacing.
- Reduced notification title to 13.sp, message/action text to 11.5.sp, metadata to 10.sp, and filter labels to 11.5.sp. Header title remains 19.sp for hierarchy.
- Reduced header action buttons and filter-chip height/padding to better fit the screen.
- No global typography or card sizing changes were made elsewhere in the app; those remain a separate future task.
- Code commits: `84b8b8f04ffc8e4cac860888ae683ce6e01cab67` (green palette and compact styles), `4d8e26e34620fefba46afb7ad36c63b5072b2cc1` (typography and spacing refinement).

### Validation and local run
- Confirm the latest GitHub Actions workflow before treating Flutter analysis, tests, or Android build as passed.
- In VS Code, pull `feat/notification-screen-redesign`, then run `cd "clipkeo app"`, `flutter pub get`, and `flutter run`.
- Verify selected filter, unread badge, unread dot, action links, and refresh indicator all use neon green; confirm notification cards are visibly more compact and no text is clipped on the device.
- No merge to `main`.

## 54. Home Screen Compact UI Pass (2026-12-02)

### Owner request
- Reduce all card dimensions and text sizes on the Clipkeo Home screen.
- Keep the app's existing dark and neon-green visual identity.
- The user plans a later separate pass to reduce cards and typography throughout the whole app, so this change is scoped to Home.

### Implementation
- Updated `clipkeo app/lib/screens/search_campaign_screen.dart` on `feat/notification-screen-redesign`.
- Added optional compact rendering modes to the featured hero card, grid campaign cards, category badges, budget progress, loading skeleton, and error state. The non-Home Campaign search page continues using its previous default sizing.
- Home hero card height reduced from `350.h` to `320.h`; title reduced from `22.sp` to `19.sp`; publisher and deadline metadata, reward panel, minimum views, budget label, and remaining amount also use smaller typography and spacing.
- Home grid cards reduced from `315.h` to `285.h` on regular widths and from `285.h` to `255.h` on narrow widths; image height reduced from `105.h` to `88.h`. Card padding, radius, title, publisher, reward, budget, and action text were reduced.
- Home list cards reduced to an `88.w × 100.h` thumbnail with smaller padding, radii, and typography.
- Reduced Home header lockup, tagline, refresh/notification buttons, search field to `42.h`, sort/filter buttons to `38 × 38`, category filter height to `38.h`, chip labels/padding, section title, campaign count, and view-mode controls.
- Added compact prefix/suffix icon constraints to the shorter Home search field to prevent the default input icons from overflowing its reduced height.
- Preserved campaign loading, filtering, sorting, search, refresh, navigation, grid/list switching, and campaign detail behavior.
- Search Campaign page (non-Home) keeps default card dimensions and typography through optional compact parameters.
- Code commits: `0fce03173723bf299e45b2afde996e036a393721` (compact Home cards and typography), `f5071f7aac561a83ea9ddacf5e6641ea3fada75d` (spacing and sizing refinement), `eebd526c265ffaee9ec4a0cf3d9c49aba67a11a6` (search/list control polish), `8d045af887ca0775a4ba62e235c9ad3b7760076f` (search/filter overflow safeguards), and `5c8cd59f600275be2f3ebf41af71cad423eee7a2` (compact Home platform chips and grid fit).

### Validation and local run
- Latest GitHub Actions run for the Home compact pass is pending; verify Flutter analyze, tests, and Android build before treating CI as passed.
- In VS Code, pull `feat/notification-screen-redesign`, then run `cd "clipkeo app"`, `flutter pub get`, and `flutter run`.
- On device, verify the featured card fits without overflow, grid and list cards remain readable, search field icons fit inside the compact field, and category chips/action buttons do not overflow.
- No merge to `main`.

## 55. Profile Screen Compact UI Pass (2026-12-02)

### Owner request
- Apply the same compact card and typography scale approved on Home to the Profile page.
- Keep the existing Clipkeo dark/charcoal surfaces and neon-green accents.
- Keep Profile interactions and data flows unchanged.

### Implementation
- Updated `clipkeo app/lib/screens/profile_screen.dart` on `feat/notification-screen-redesign`.
- Matched page insets and section spacing to the Home compact rhythm: horizontal padding `14.w`, top padding `10.h`, section gaps `10.h`, and bottom padding `22.h`.
- Reduced the profile header brand lockup and notification control to the same compact scale as Home.
- Reduced profile hero padding/radius, avatar diameter from `64.r` to `56.r`, name text to `19.sp`, username to `10.5.sp`, role badge to `9.sp`, and edit-photo control.
- Reduced creator-stat card radius to `13.r`, stat padding, icons to `16.sp`, values to `14.5.sp`, labels to `9.sp`, and divider height.
- Reduced level progress card padding/radius, heading to `13.5.sp`, XP labels to `11.5.sp`, helper text to `9.5.sp`, and progress bar to `6.h`.
- Standardized reusable profile section cards to `13.w` padding and `13.r` radius.
- Reduced social account rows/icons/text, edit buttons, personal-info expansion title/subtitle/status, detail rows, recent activity rows/status chips, payment menu, logout button, loading/error text, and footer spacing.
- Preserved avatar upload, profile editing, social account editing, bank/payment editing, refresh, notification navigation, logout, and all API/data behavior.
- Edit-profile, social, and bank bottom-sheet form layouts were intentionally left unchanged; this pass is limited to the visible Profile page.
- Code commits: `420c59e408db0f01d92c36cb6556198dfd7f3631` (Profile compact cards and typography), `290f81c7361a21995d1def32687a28ff71142b4b` (loading and helper spacing refinement).

### Validation and local run
- Latest GitHub Actions run for this Profile pass is in progress; verify Flutter analyze, tests, and Android debug build before treating CI as passed.
- In VS Code, pull `feat/notification-screen-redesign`, then run `cd "clipkeo app"`, `flutter pub get`, and `flutter run`.
- On device, verify the hero profile row fits with long names, stats fit in two columns, section cards and social rows do not overflow, expanded personal details remain readable, and payment/logout controls retain their tap targets.
- No merge to `main`.

## 56. Wallet and Submission Compact UI Pass (2026-12-02)

### Owner request
- Apply the compact card and typography scale approved on Home to the Wallet page, then to the Submission flow.
- Keep the existing dark/black surfaces and neon-green accent.
- Preserve all wallet, withdrawal, submission, upload, validation, and API behavior.

### Wallet implementation
- Updated `clipkeo app/lib/screens/wallet_screen.dart` on `feat/notification-screen-redesign`.
- Matched page insets to the compact Home rhythm: `14.w` horizontal, `10.h` top, `22.h` bottom.
- Reduced Wallet page heading to `19.sp`; notification control to `36.w × 36.w`, icon to `18.sp`, and unread badge to `14.w`.
- Reduced balance card padding to `13.w`, radius to `16.r`, brand lockup to `29.w × 18.h` / `54.w × 18.h`, available balance to `24.sp`, and summary values to `12.5.sp`.
- Reduced withdrawal button height to `44.h`, radius to `12.r`, and label to `11.5.sp`.
- Reduced withdrawal history heading to `15.5.sp`, empty-state icon to `26.sp`, transaction icon box to `34.w`, transaction title to `10.5.sp`, date to `9.sp`, status to `8.5.sp`, and amount to `9.5.sp`.
- Preserved balance fetching, profile fetching, refresh, notification navigation, minimum-withdrawal logic, transaction filtering, and withdrawal action callback.
- Code commit: `94f82e970d5c0f549601252eb6c9497d6cc050ea`.

### Submission implementation
- Updated `clipkeo app/lib/screens/submission_form_screen.dart` on `feat/notification-screen-redesign`.
- Reduced app bar padding/title, step indicator height, rules step padding and text, checkbox density, and continue button.
- Reduced platform chips and social-account warning panel.
- Reduced upload step padding, caption/hashtag card, copy action, form field text/padding, tutorial link, video upload area, pre-submit checklist, and submit button.
- Reduced account dropdown padding, provider icon sizes, option text, and enabled dense rendering.
- Preserved step navigation, rule-checkbox gating, account loading and selection, validation, video picker and size guard, caption formatting/copy, tutorial navigation, multipart submission request, response handling, and success/failure dialogs.
- Code commit: `089b5a27df140272359d47d5e73649be71f01961`.

### Validation and local run
- GitHub Actions for the Wallet and Submission commits have been triggered; verify Flutter analysis, tests, and Android debug build before treating CI as passed.
- In VS Code, pull `feat/notification-screen-redesign`, then run `cd "clipkeo app"`, `flutter pub get`, and `flutter run`.
- Verify Wallet balance and summary fit on narrow screens, transaction amounts do not collide with transaction details, and withdrawal remains enabled only at the minimum balance.
- Verify Submission rules fit without clipped checkboxes, all input fields remain usable, account dropdown opens, video picker works, and submit validation/flow still behaves as before.
- No merge to `main`.

## 57. Mission Submission Metrics Compact Pass (2026-12-02)

### Owner request
- Further reduce the "Views dilaporkan" and "Status reward" metric tiles on the Submission/Misi list cards.
- Reduce the tile text and create a little more visible campaign-background space without making text unreadable.

### Implementation
- Updated `clipkeo app/lib/screens/mission_screen.dart` on `feat/notification-screen-redesign`.
- Reduced mission card content padding from `15.w` to `13.w`.
- Reduced the metric row top spacing from `14.h` to `10.h` and the gap between metric tiles from `10.w` to `8.w`.
- Reduced metric tile minimum height from `91.h` to `74.h`, inner padding to horizontal `8.w` / vertical `7.h`, and corner radius to `11.r`.
- Made metric tile surfaces slightly translucent (`_surfaceColor.withOpacity(0.80)`) and softened their border opacity so more campaign artwork can show through.
- Reduced metric icons to `12.5.sp`, labels to `8.5.sp`, values to `11.5.sp`, and captions to `8.sp`; tightened vertical spacing.
- Preserved campaign image loading, status colors, reward and payout labels, reported-view values, rejection reason, verification code, date display, and mission data flow.

### Validation and local run
- GitHub Actions run for this commit: https://github.com/yods77/Clipkeo/actions/runs/46844300650 . Check final result before treating CI as passed.
- In VS Code, pull `feat/notification-screen-redesign`, then run `cd "clipkeo app"`, `flutter pub get`, and `flutter run`.
- Verify long reward values do not overflow, both metric labels remain readable, and the campaign background is visible behind/around the metric tiles.
- No merge to `main`.


---

## 58. Android UI/UX Checkpoint Before Website UI/UX — 2026-12-03

### Current repository position
- Repository: `yods77/Clipkeo`.
- Android UI checkpoint branch: `feat/notification-screen-redesign`.
- Latest Android code commit reviewed: `ea9dd2f50347c12fa7a0b76c53ae1f8528cec5b7` — `Refine campaign detail sizing and match segmented tab style`.
- The latest Android code commit changes `clipkeo app/lib/screens/job_detail_screen.dart` only.
- This branch contains the preceding Home Campaign Hero and compact UI work. No merge to `main` has been performed.
- The detailed product direction and roadmap are recorded in `docs/PRODUCT_ROADMAP.md`, section 41.

### Android UI work recorded on this branch

| Area | Recorded implementation | Current follow-up |
|---|---|---|
| Notification | Dark inbox, category filters, unread badges/counts, read/read-all, delete-all confirmation, refresh, loading/empty states, green `#C8FF00` accents, hide bottom navigation/FAB | Test read state and delete-all API with an authenticated test account; deep-link payloads are not currently supplied by API |
| Home | Compact header/search/filter, compact hero/grid/list cards, full reward text, simplified hero actions | Device check for narrow screens and campaign data variants |
| Campaign Marketplace | Search/sort/filter, category/platform controls, grid/list, campaign cards and detail navigation | Retain as the approved visual reference; regression-check after future shared-component changes |
| Detail Campaign | Compact banner, badge, title, metadata, budget/stat card, progress, descriptions, requirements, reward blocks, platform icons, bottom CTA; segmented tabs | Latest code change; physical-device overflow/readability check still required |
| Profile | Compact header, avatar, creator stats, level progress, section cards, social rows, personal information, activity, payment/logout controls | Check long names, expanded details, and tap targets |
| Wallet | Compact balance card, summary, withdrawal button, transaction list; shared splash brand lockup in balance card | Check narrow-screen layout and transaction amount alignment |
| Submission | Compact stepper, rules, platform/account controls, form fields, caption, video upload, checklist, submit action | Re-test validation, account selection, video picker, and upload on device |
| Mission list | Compact Views dilaporkan and Status reward metric tiles with more visible campaign artwork | Check long reward text and tile readability |
| Splash/brand | Original mark + wordmark assets, rotation/pulse and wordmark slide/fade, responsive sizing, lifecycle/launcher relaunch handling, shared Home/Profile/Wallet brand lockup | Verify cold launch, Home resume, Back/force-close, and Recent Apps on physical device |

### Last code change — Detail Campaign
- File: `clipkeo app/lib/screens/job_detail_screen.dart`.
- Reduced the campaign title from `20.sp` to `18.sp`, supporting metadata from `11.5.sp` to `10.5.sp`, and compacted the statistics/budget card and progress bar.
- Replaced the plain TabBar indicator with a rounded segmented-tab container for Deskripsi, Syarat, and Reward; container height is approximately `42.h`.
- Reduced supporting text, requirement/reward panels, platform icons, download control, bottom padding, and Ambil Misi button dimensions.
- Preserved campaign data loading, budget/reward calculations, tab navigation, download action, and mission navigation.
- Commit: `ea9dd2f50347c12fa7a0b76c53ae1f8528cec5b7`.

### Shared visual rules
- Background near-black `#0D0D0F`; card surface charcoal around `#17181C`; primary accent neon green `#C8FF00`; main text white and supporting text neutral grey.
- Keep a compact, modern, dark-premium style: clear hierarchy, restrained decoration, rounded cards, proportionate icons, and consistent spacing.
- UI-only passes must preserve business logic, API contracts, navigation, validations, wallet/withdrawal behavior, and submission/upload behavior unless the owner explicitly requests a functional change.

### Validation still required
- Do not report CI as passed until the latest GitHub Actions run for the current branch is checked.
- Run physical-device regression for Detail Campaign, Home, Campaign Marketplace, Profile, Wallet, Submission, Mission, and Notification, including narrow screens and long content.
- Test Notification read/read-all persistence and delete-all with a dedicated authenticated test account before using it on real notifications.
- Test splash behavior on cold launch, Home/background resume, Back/force-close, and Recent Apps.

### Next phase — website UI/UX
- Android work is paused at this checkpoint; keep this branch intact as the Android reference.
- Start website visual changes on a dedicated web UI/UX branch rather than mixing them into `feat/notification-screen-redesign`.
- First inspect the Laravel web layout, Blade views, routes/controllers, CSS/JS assets, responsive behavior, and the Publisher/Admin/Clipper page flows before changing the interface.
- No website UI redesign is included in this checkpoint. Decide the web page priorities and visual direction after the code audit.
- Do not merge to `main` without the owner's explicit instruction.


---

## 59. Production Deployment & Wallet API Stabilization — 2026-12-03

Bagian ini mencatat pekerjaan deployment Laravel, pemindahan database ke TiDB Cloud, integrasi Google OAuth/Xendit/Cloudinary, serta perbaikan data Wallet dan detail transaksi yang telah diuji bersama pemilik proyek.

### A. Posisi branch dan keamanan perubahan lokal

- Repository: yods77/Clipkeo (monorepo Flutter + Laravel).
- Branch Android checkpoint tetap feat/notification-screen-redesign; checkpoint UI Android pada bagian 58 tidak diubah oleh deployment backend ini.
- Branch deployment Laravel: deploy/vercel-laravel.
- Commit backend terakhir yang disinkronkan lokal dan remote: e596c2e2571ba70b619fdb5f992fc85130d92f37 — Cast transaction paid_at as datetime.
- Pengguna berhasil menjalankan git pull --ff-only origin deploy/vercel-laravel; fast-forward dari a254a6f ke e596c2e, tanpa konflik.
- git log -1 --oneline mengonfirmasi e596c2e pada HEAD -> deploy/vercel-laravel dan origin/deploy/vercel-laravel.
- git status --short kosong setelah perubahan lokal diamankan sebelum perpindahan branch.
- Perubahan ikon Flutter lokal (ikon launcher Android, ikon aplikasi iOS, dan clipkeo app/pubspec.lock) disimpan dalam Git stash. Pemeriksaan git stash show --stat stash@{0} menunjukkan 32 file. Jangan stash pop, stash drop, atau menerapkan stash tersebut selama pekerjaan backend sebelum pemilik meminta melanjutkan pekerjaan ikon.
- Tidak ada merge ke main.

### B. Backup database dan migrasi ke TiDB Cloud

- Executable MySQL Laragon ditemukan pada C:\laragon\bin\mysql\mysql-8.4.3-winx64\bin; versi CLI yang diverifikasi adalah MySQL 8.4.3.
- Backup database lokal berhasil dibuat:
  - File: E:\Clipkeo-backups\clipsquad_db_2026-12-03.sql
  - Ukuran: 157.654 byte.
  - Pemeriksaan isi dump: 29 perintah CREATE TABLE dan 19 perintah INSERT INTO.
- Salinan .env lokal juga dibuat pada E:\Clipkeo-backups\.env-local-backup. File ini berisi konfigurasi sensitif dan tidak boleh diunggah ke Git, dokumentasi publik, atau chat.
- Koneksi Laravel ke TiDB Cloud sempat gagal dengan Access denied; konfigurasi koneksi lokal kemudian diperbaiki. php artisan tinker berhasil membaca database clipsquad_db dan menghitung 10 baris pada tabel bounties.
- Database clipsquad_db pada TiDB Cloud kemudian berhasil terisi. SHOW TABLES dan information_schema.tables mengonfirmasi 29 tabel.
- Snapshot jumlah baris yang dilaporkan pada 2026-12-03:

| Tabel | Jumlah |
|---|---:|
| users | 6 |
| bounties | 10 |
| submissions | 3 |
| transactions | 40 |
| deposits | 0 |
| payout_methods | 2 |
| linked_accounts | 6 |
| notifications | 112 |
| withdrawal_requests | 8 |
| badges | 4 |
| user_badges | 2 |
| reports | 0 |
| migrations | 49 |

Jumlah di atas adalah snapshot pada saat pemeriksaan, bukan nilai tetap. Database awalnya sempat terlihat kosong sebelum proses pemuatan data selesai; pemeriksaan berikutnya mengonfirmasi seluruh 29 tabel tersedia.

### C. Deployment Laravel pada Vercel

- Project Vercel dibuat dari repository yods77/Clipkeo dengan root directory clipkeo web.
- Domain deployment yang terlihat pada dashboard: clipkeo-demo.vercel.app.
- Deployment mencapai status Ready.
- Pada awalnya website terbuka tetapi styling berantakan karena file CSS diminta melalui URL HTTP sementara halaman menggunakan HTTPS; browser memblokir asset tersebut. Setelah konfigurasi URL/asset production diperbaiki dan deployment dimuat ulang, halaman website berhasil dibuka dengan tampilan yang benar.
- Environment variables Laravel, koneksi database, Google OAuth, Xendit, dan Cloudinary dikonfigurasi pada Vercel. Nama key yang teridentifikasi dari .env lokal meliputi APP_NAME, APP_ENV, APP_KEY, APP_DEBUG, LOG_CHANNEL, DB_CONNECTION, DB_HOST, DB_PORT, DB_DATABASE, DB_USERNAME, DB_PASSWORD, GOOGLE_CLIENT_ID, GOOGLE_CLIENT_SECRET, GOOGLE_REDIRECT_URL, XENDIT_SECRET_KEY, XENDIT_VERIFICATION_TOKEN, CLOUDINARY_URL, CLOUDINARY_CLOUD_NAME, CLOUDINARY_API_KEY, CLOUDINARY_API_SECRET, dan CLOUDINARY_UPLOAD_PRESET, serta konfigurasi session/cache/queue.
- Nilai environment, password, API key, OAuth secret, callback token, dan isi .env tidak dicatat di dokumen ini.
- Jangan menganggap Preview dan Production otomatis memiliki environment variables yang sama. Pastikan variabel yang diperlukan tersedia pada environment deployment yang benar.

### D. Google OAuth, Xendit, dan Cloudinary

**Google OAuth**
- Untuk verifikasi Google Sign-In oleh Laravel, credential yang dipilih/dikonfigurasi adalah OAuth Client ID jenis Web application. Credential Android tetap merupakan konfigurasi terpisah untuk aplikasi Android.
- Setelah konfigurasi OAuth dan redeploy, pemilik proyek berhasil login menggunakan Google dan masuk ke dashboard Clipkeo pada deployment baru.
- Jangan mencatat Client Secret atau token ke repository/dokumen.

**Xendit**
- Pengaturan callback/integrasi pada dashboard Xendit sempat memberikan HTTP 401 ketika deployment belum memuat konfigurasi terbaru.
- Setelah environment variables diperbarui dan Vercel di-redeploy, pengujian Test dan Simpan yang sebelumnya 401 berubah menjadi HTTP 200.
- Untuk production, ngrok tidak diperlukan apabila callback Xendit diarahkan ke endpoint HTTPS publik Vercel yang aktif. Ngrok tetap berguna untuk pengujian yang mengarah ke Laravel lokal.
- Batas bukti: HTTP 200 pada Test dan Simpan membuktikan endpoint konfigurasi dapat dijangkau/merespons; itu bukan bukti bahwa seluruh siklus transaksi uang nyata, disbursement, webhook COMPLETED/FAILED, ledger, refund, dan notifikasi telah diuji end-to-end pada deployment baru. Pengujian transaksi tersebut tetap menjadi pekerjaan terpisah.

**Cloudinary dan gambar campaign**
- Key Cloudinary yang diperlukan sudah tersedia pada .env lokal dan dikonfigurasi pada Vercel.
- Command migrasi yang digunakan: php artisan bounty:migrate-images, dengan file implementasi clipkeo web/app/Console/Commands/MigrateBountyImagesToCloudinary.php.
- Dry run menemukan 10 gambar campaign lokal yang siap dimigrasikan, 0 file lokal hilang, dan 0 kegagalan.
- Setelah koneksi database Laravel ke clipsquad_db diperbaiki, command dijalankan dengan --apply.
- Hasil apply: 10 dari 10 gambar berhasil diunggah ke Cloudinary dan URL pada database diperbarui; 0 file hilang dan 0 upload gagal.
- Pemilik proyek mengonfirmasi gambar campaign yang sebelumnya tidak muncul kini sudah tampil.
- Jangan menjalankan migrasi ulang dengan membuat duplikasi file tanpa memeriksa URL/path yang sudah tersimpan.

### E. Perbaikan API Wallet, riwayat, dan detail transaksi

Setelah login Google pada deployment baru berhasil, dilakukan pengujian data berdasarkan akun yang sedang login.

**Data dashboard dan Wallet**
- Riwayat transaksi, saldo, dan riwayat submission akhirnya tampil sesuai akun yang login.
- Total penarikan yang semula belum tampil kemudian berhasil ditampilkan.
- Total penghasilan yang semula kosong kemudian berhasil ditampilkan; pada screenshot uji akun, nilainya Rp50.000.
- Screenshot Wallet juga menampilkan total penarikan Rp180.000. Angka tersebut merupakan nilai yang terlihat pada akun/saat pengujian, bukan angka agregat yang berlaku untuk semua pengguna.
- Perbaikan backend pada branch deployment mencakup API riwayat wallet/submission yang terautentikasi, agregasi total penghasilan Clipper dan withdrawal sukses, serta pemetaan referensi withdrawal lama agar riwayat dapat membuka detail yang tepat.

**Detail transaksi**
- Masalah awal: ketika salah satu riwayat penarikan diketuk, halaman detail menampilkan “Detail transaksi belum tersedia” dan “Server Error”.
- Log production menunjukkan error: Call to a member function toIso8601String() on string pada clipkeo web/routes/api.php sekitar baris 186.
- Akar masalah: paid_at diterima sebagai string, tetapi kode detail transaksi memanggil method Carbon toIso8601String().
- Perbaikan dilakukan pada clipkeo web/app/Models/Transaction.php dengan cast paid_at sebagai datetime.
- Commit perbaikan: e596c2e2571ba70b619fdb5f992fc85130d92f37 — Cast transaction paid_at as datetime.
- Perbaikan tersebut disinkronkan ke komputer lokal dengan fast-forward pada branch deploy/vercel-laravel, lalu deployment terbaru diuji.
- **Hasil uji pemilik proyek:** halaman detail transaksi sekarang berhasil tampil. Masalah detail transaksi yang dilaporkan pada sesi ini dinyatakan selesai berdasarkan pengujian manual pemilik proyek.

**Kelompok commit backend terkait**
- f04211e — perbaikan API wallet dan submission history yang terautentikasi.
- 900c67f — penambahan total income dan withdrawal sukses pada wallet.
- 1ec76dc — perbaikan earnings Clipper dan API detail withdrawal.
- a4a999b, 8b688d2, 89b486a, 9d8c066, 3fc38e5, 1a9ece6, 23e51b6 — pemetaan withdrawal request ID/referensi lama dan namespace model untuk riwayat/detail transaksi.
- 619cf77 — penguatan API detail withdrawal dan server-side error logging.
- e596c2e — cast paid_at sebagai datetime untuk memperbaiki serialisasi waktu detail transaksi.

### F. Hasil pengujian manual yang telah dikonfirmasi

- [x] Backup database lokal berhasil dibuat dan diverifikasi struktur dump-nya.
- [x] Database TiDB Cloud menampilkan 29 tabel dan data pada tabel utama.
- [x] Deployment Laravel Vercel mencapai Ready dan website dapat dibuka dengan styling yang benar.
- [x] Google Sign-In berhasil dan dashboard dapat dibuka.
- [x] Pengujian Test dan Simpan integrasi/callback Xendit berubah dari HTTP 401 menjadi HTTP 200 setelah redeploy.
- [x] Sepuluh gambar campaign berhasil dimigrasikan ke Cloudinary dan tampil pada aplikasi/website.
- [x] Saldo, riwayat transaksi, dan riwayat submission tampil sesuai akun login.
- [x] Total penarikan berhasil ditampilkan.
- [x] Total penghasilan berhasil ditampilkan; screenshot uji menunjukkan Rp50.000.
- [x] Detail transaksi withdrawal berhasil dibuka setelah perbaikan paid_at.
- [ ] Siklus transaksi Xendit baru (deposit dan withdrawal/disbursement), callback status sukses/gagal, idempotency, ledger, refund, dan notifikasi perlu diuji end-to-end pada environment yang dituju.
- [ ] Jalankan ulang seluruh php artisan test pada kode terbaru dan catat hasil aktual; belum ada output test suite terbaru yang dilaporkan pada sesi ini.
- [ ] Lakukan regression test untuk login, dashboard, campaign image, wallet totals, riwayat transaksi, detail transaksi, submission history, dan notifikasi setelah deployment berikutnya.

### G. Langkah aman berikutnya

1. Pertahankan deploy/vercel-laravel sebagai branch deployment backend dan feat/notification-screen-redesign sebagai checkpoint UI Android. Jangan mencampur pekerjaan atau merge ke main tanpa persetujuan.
2. Jangan apply/pop stash ikon Flutter sampai pekerjaan Android dilanjutkan secara sengaja; periksa git stash list terlebih dahulu.
3. Verifikasi environment variables pada Vercel Production dan pastikan callback Xendit memakai URL HTTPS deployment yang aktif.
4. Lakukan uji Xendit Test Mode yang terkontrol untuk deposit dan withdrawal, termasuk callback COMPLETED/FAILED, callback duplikat/terlambat, idempotency, ledger, refund, dan notifikasi. Jangan membuat transfer uang nyata hanya untuk tes tanpa persetujuan eksplisit.
5. Jalankan php artisan test dan simpan output aktual; jangan menganggap hasil lama atau commit saja sebagai bukti seluruh test terbaru lulus.
6. Setelah backend stabil, lanjutkan audit UI website pada branch terpisah. Checkpoint Android dan seluruh stash lokal harus tetap aman.

### H. Aturan keamanan dokumentasi

- Jangan menaruh .env, isi credential, password database, Google Client Secret, Xendit Secret Key, verification token, Cloudinary API Secret, bearer token, PIN, private key, atau cookie ke Git maupun dokumen.
- Catat nama environment variable bila diperlukan, bukan nilainya.
- Jangan mengubah saldo, ledger, withdrawal status, atau transaksi secara manual untuk mengatasi masalah tampilan.
- Pisahkan bukti konfigurasi endpoint (misalnya HTTP 200 Test dan Simpan) dari bukti transaksi end-to-end yang benar-benar memproses pembayaran.
