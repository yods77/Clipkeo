# Clipkeo — Product Vision, UX Strategy & Development Roadmap

> Dokumen strategi produk dan backlog pengembangan jangka menengah/panjang. Dokumen ini melengkapi `docs/PROJECT_HANDOFF.md` yang menyimpan posisi teknis terakhir.
>
> **Tanggal baseline:** 2026-11-27  
> **Repository:** https://github.com/yods77/Clipkeo  
> **Branch acuan untuk pembaruan Android UI/UX:** `feat/notification-screen-redesign` (checkpoint Android UI/UX terbaru; tidak di-merge ke `main`)  
> **Branch backend production/deployment:** `deploy/vercel-laravel`  
> **Branch security historis:** `fix/security-authentication`  
> **Pembaruan terakhir:** 2026-12-03 — checkpoint UI/UX Android tetap dipertahankan; backend Laravel berhasil dideploy melalui `deploy/vercel-laravel` ke Vercel dengan TiDB Cloud, Google OAuth, Cloudinary, dan perbaikan Wallet/detail transaksi; tahap berikutnya tetap audit UI website pada branch terpisah
> **Baseline kode Android terakhir yang ditinjau:** commit `ea9dd2f50347c12fa7a0b76c53ae1f8528cec5b7` — Refine campaign detail sizing and match segmented tab style
> **Penting:** item roadmap adalah rekomendasi/temuan audit, bukan klaim bahwa fitur sudah tersedia atau sudah diuji. Verifikasi ulang kode dan perilaku aktual sebelum implementasi.

---

## 1. Arah produk

Clipkeo dapat diposisikan sebagai marketplace campaign video pendek yang mempertemukan:

- **Publisher/Brand:** membuat campaign, menetapkan anggaran, platform, target/peraturan, dan hadiah; memantau submission serta hasil campaign.
- **Clipper/Creator:** menemukan campaign, membuat konten video, mengirim tautan dan bukti analytics, memperoleh hadiah, serta menarik saldo.
- **Administrator/Operations:** menjaga kualitas campaign dan submission, memproses deposit/withdrawal, menangani laporan, menjaga keamanan, dan memastikan keuangan dapat direkonsiliasi.

Tujuan produk bukan hanya membuat semua menu tersedia. Pengguna harus selalu memahami:
1. Apa langkah berikutnya?
2. Apa syarat dan konsekuensinya?
3. Apakah tindakan berhasil?
4. Kapan status akan berubah?
5. Siapa yang harus dihubungi jika ada masalah?

**Prinsip utama:** sederhana bagi pengguna, terukur bagi Publisher, efisien bagi Admin, dan dapat diaudit untuk seluruh proses yang menyentuh uang atau moderasi.

## 2. Peta kemampuan yang terlihat pada kode saat ini

Daftar berikut berasal dari pemeriksaan kode branch acuan. Keberadaan kode tidak otomatis berarti setiap alur sudah lulus pengujian end-to-end.

### Flutter mobile app
File/screen yang terlihat:
- Onboarding, welcome, login, register, OTP, lupa password, setup PIN.
- Dashboard, pencarian campaign, detail campaign.
- Form submission dengan tautan video dan upload bukti analytics.
- Riwayat misi dengan tab pending/approved/rejected.
- Wallet, metode payout, input dan hasil withdrawal.
- Profile, linked social account, notification, leaderboard.

### Laravel web/backend
Route dan controller yang terlihat:
- Landing page, login Google, profile, linked accounts, dashboard.
- Publisher campaign/bounty, daftar submission, approval/rejection, analytics.
- Deposit, withdrawal, payout methods, wallet/transactions, invoice, notification.
- Admin dashboard, manajemen user, moderasi campaign, monitoring submission, admin takeover, deposit/withdrawal approval, analytics.
- API autentikasi, campaign, profile, wallet, notification, leaderboard, submission.
- Xendit webhook dan upload bukti analytics ke layanan penyimpanan eksternal.

### Integrasi yang terlihat
- Google Sign-In.
- Laravel Sanctum untuk API mobile.
- Xendit untuk proses pembayaran/penarikan.
- Cloudinary untuk media/bukti analytics.
- Firebase Cloud Messaging untuk notifikasi push.
- Platform konten yang dikenali oleh alur submission: TikTok, Instagram, dan YouTube.

## 3. Temuan audit awal yang perlu diprioritaskan

Temuan ini adalah pembacaan kode branch acuan, bukan hasil eksploitasi atau pengujian produksi. Konfirmasi ulang pada branch dan working tree terbaru sebelum mengubah kode.

### P0 — Integritas saldo dan transaksi
1. Database memiliki ENUM transaksi: `deposit`, `withdrawal`, `bounty_hold`, `bounty_prize`, `bounty_refund`, `platform_fee`. Beberapa controller dan wallet view masih memakai istilah lama seperti `reward`, `payout`, dan `refund`. Seluruh pencatatan, filter, label, dan arah nominal perlu distandarkan.
2. Alur withdrawal dari Flutter API dan website memakai controller yang berbeda. API wallet mencatat transaksi ketika request diajukan; website mencatat transaksi lain ketika admin memproses pencairan. Telusuri apakah terjadi dua baris ledger untuk satu withdrawal, pastikan satu lifecycle dan satu sumber kebenaran.
3. API wallet dashboard mengirim `service_fee_pct = 0.05`, sedangkan controller withdrawal yang diperiksa menghitung fee 10%. Pastikan fee yang ditampilkan, disetujui secara bisnis, dan benar-benar dipotong selalu sama. Jangan mengubah tarif tanpa keputusan pemilik produk.
4. Withdrawal dan perubahan saldo harus atomik, menggunakan database transaction dan row locking yang tepat agar dua request bersamaan tidak menyebabkan saldo negatif atau pencairan ganda.
5. Webhook Xendit harus idempotent untuk setiap status/event. Verifikasi signature/token, transisi status yang sah, pencocokan reference, dan refund satu kali. Deposit sudah memiliki pemeriksaan status sukses; withdrawal perlu pengujian duplikasi dan transisi status yang setara.
6. Buat satu lifecycle transaksi yang jelas: requested → processing → success/failed/reversed (sesuaikan domain). Jangan mengubah status final secara sembarang.
7. Pertahankan unique reference ID yang sudah ditambahkan melalui migration. Tambahkan idempotency key untuk aksi yang dapat dikirim ulang, terutama deposit, withdrawal, approval, dan payout.
8. Uji konsistensi wallet balance terhadap ledger dan saldo dana campaign yang di-hold. Rencanakan ledger debit/kredit yang immutable sebagai evolusi terkontrol; jangan mengganti skema finansial tanpa rekonsiliasi dan migration plan.

### P0 — Security dan kontrol akses
1. Audit semua route admin dengan `php artisan route:list`: setiap aksi approve/reject, takeover, moderasi, manajemen user, dan transaksi harus berada di middleware/Policy admin yang tepat. Kode route yang diperiksa memiliki deklarasi approval/rejection withdrawal berulang; pastikan tidak ada route yang efektif tanpa middleware admin dan hapus duplikasi setelah test.
2. Audit endpoint API berdasarkan role dan ownership. Pengguna hanya boleh membaca/mengubah resource miliknya; admin-only action harus memiliki role/policy server-side, bukan sekadar menyembunyikan tombol UI.
3. Endpoint submission menerima URL video dari pengguna dan melakukan resolusi redirect untuk link pendek. Terapkan allowlist domain, pembatasan redirect, blokir IP privat/loopback/link-local pada setiap hop, timeout, serta perlindungan SSRF/DNS rebinding.
4. Validasi file analytics berdasarkan MIME/content, ukuran, ekstensi, dan izin file. Pertimbangkan private object storage dan signed URL untuk bukti yang tidak boleh publik.
5. Pastikan PIN memiliki throttling, lockout bertahap, audit event, dan tidak pernah masuk log. Terapkan rate limit pada autentikasi, reset OTP, upload, dan aksi keuangan.
6. Verifikasi webhook dengan secret yang benar dan jangan mencatat token, credential, data rekening lengkap, atau informasi sensitif ke log.
7. Audit penggunaan environment/configuration: tidak ada secret di repository atau client app. URL API dan Google client configuration harus memakai environment/build flavor, bukan IP lokal hard-coded untuk build produksi.

### P1 — Kualitas pengalaman pengguna
1. Flutter NotificationScreen memiliki aksi “tandai semua dibaca” yang pada kode acuan hanya mengubah state lokal; sambungkan ke endpoint read-all dan sinkronkan unread count.
2. Beberapa service Flutter mengembalikan list/map kosong saat request gagal. Bedakan kondisi loading, data kosong, gagal jaringan, sesi habis, dan server error agar saldo Rp0 tidak disalahartikan sebagai kegagalan API.
3. Samakan istilah status antara aplikasi, website, API, dan database. Contoh: campaign pending review, active, rejected, completed; submission pending, approved/partial/paid, rejected; withdrawal pending, processing, completed, rejected.
4. Tambahkan pagination/infinite scroll dan filter yang konsisten untuk daftar besar. API BountyController sudah memakai pagination 10 item; pertahankan kontrak pagination untuk layar campaign.
5. Pastikan seluruh form memberi validasi dekat dengan field, ringkasan biaya/fee sebelum konfirmasi, progress upload, retry yang aman, dan pencegahan double-tap/double-submit.

### P1 — Konsistensi API
- `GET /api/campaigns` terlihat dideklarasikan lebih dari sekali (closure dan controller). Pastikan route aktif yang dimaksud, hapus definisi duplikat, dan lindungi kontrak API dengan tests.
- Dokumentasikan request/response, status code, pagination, error format, dan versi API. Hindari mengubah response Flutter tanpa migrasi client yang terencana.

## 4. Pengalaman ideal per peran

### A. Clipper / Creator — mobile-first
**Alur ideal:** daftar/login → onboarding singkat → lengkapi profil dan akun sosial → temukan campaign → pahami aturan/hadiah → submit → pantau status dan views → terima reward → tarik saldo.

Rekomendasi:
- Home yang langsung menampilkan campaign relevan, saldo/reward, status submission terakhir, dan satu CTA utama.
- Pencarian dengan kategori, platform (TikTok/Instagram/YouTube), jenis reward, deadline, budget tersisa, dan kata kunci.
- Campaign card memperlihatkan brand, platform, estimasi reward/range, deadline, sisa budget, dan syarat penting tanpa membuka detail.
- Detail campaign memiliki ringkasan “cara ikut”, aturan, contoh konten, target views/tier, estimasi reward, deadline, dan peringatan kelayakan.
- Checklist sebelum submit: akun sosial yang tepat, tautan valid, video milik sendiri, bukti analytics, dan campaign masih aktif.
- Upload dengan progress, retry, dan draft sementara jika jaringan putus.
- Timeline submission: terkirim → sedang ditinjau → disetujui/ditolak → pembayaran/akumulasi reward. Sertakan alasan penolakan yang spesifik dan jalur banding jika kebijakan produk mengizinkan.
- Wallet memisahkan saldo tersedia, saldo tertahan, pendapatan, biaya, withdrawal, dan status pencairan.
- Tampilkan fee, nominal bersih diterima, rekening tujuan, dan estimasi waktu sebelum PIN/konfirmasi akhir.
- Riwayat transaksi dapat difilter dan setiap item punya detail/reference yang bisa disalin.
- Notifikasi yang dapat diatur per kategori; deep link langsung ke campaign/submission/transaksi terkait.
- Pusat bantuan dengan FAQ, panduan bukti analytics, dan tiket bantuan.

### B. Publisher / Brand — web-first, mobile-friendly
**Alur ideal:** onboarding brand → isi profil → buat campaign → lihat simulasi biaya/budget → deposit/hold dana → moderasi campaign → terima submission → approve/reject dengan alasan → pantau performa → campaign selesai dan laporan.

Rekomendasi:
- Campaign creation wizard bertahap: tujuan, platform, brief, syarat, budget, strategi reward, deadline, jumlah pemenang.
- Preview campaign seperti yang akan dilihat Clipper sebelum publish.
- Kalkulator budget: estimasi jumlah creator/hasil, tier payout, biaya platform, saldo yang akan di-hold, dan sisa dana.
- Template campaign agar Publisher tidak mengisi brief dari nol setiap kali.
- Dashboard campaign: views, submission, approval rate, spend, cost per result, remaining budget, deadline, dan performa per platform.
- Submission inbox dengan filter status, platform, views, waktu, dan risiko; bulk approve hanya untuk kasus yang aman dan harus memiliki preview serta konfirmasi.
- Alasan reject terstruktur agar Clipper mendapat feedback yang jelas.
- Notifikasi ketika campaign disetujui, submission masuk, budget hampir habis, atau campaign selesai.
- Export laporan CSV/PDF untuk rekonsiliasi internal.
- Riwayat deposit, invoice, dan penggunaan budget per campaign.

### C. Administrator / Operations — efisiensi dan audit
Modul yang terlihat saat ini sudah mencakup dashboard, user management, campaign moderation, monitoring submission, takeover, dan operasi deposit/withdrawal. Pengembangan berikutnya harus membuat semuanya menjadi satu alur kerja yang dapat diprioritaskan.

Rekomendasi:
- **Unified Operations Inbox:** satu antrean untuk campaign review, submission dispute/flag, deposit, withdrawal, laporan user, dan tiket bantuan.
- Filter cepat: status, umur antrean, nominal, campaign, platform, user, risiko, dan penanggung jawab.
- SLA/aging indicator: item yang paling lama menunggu dan yang mendekati batas layanan.
- Detail case dengan semua bukti, riwayat perubahan, percakapan, saldo/ledger terkait, dan keputusan sebelumnya dalam satu layar.
- Bulk actions untuk operasi non-finansial yang risikonya rendah; tampilkan preview, jumlah item, alasan, dan hasil per item. Untuk transfer/keputusan finansial besar, gunakan maker-checker (pembuat dan penyetuju berbeda).
- Role-based access control: Super Admin, Finance, Moderator, Support, Analyst. Batasi data dan aksi sesuai kebutuhan kerja.
- Audit log yang append-only: siapa melakukan apa, kapan, dari mana, alasan, nilai sebelum/sesudah, dan correlation/reference ID.
- User 360: profil, status verifikasi, campaign, submission, transaksi, laporan, riwayat tindakan, catatan support, dan status banding.
- Alat suspend/unsuspend dengan alasan, durasi, dan notifikasi. Hindari hard delete untuk data yang berkaitan dengan keuangan/audit.
- Rekonsiliasi harian: saldo wallet, dana hold campaign, deposit gateway, withdrawal gateway, fee, refund, dan selisih.
- Export terbatas berdasarkan role, dengan masking data rekening dan jejak unduhan.
- Dashboard kesehatan sistem: error API, antrean gagal, webhook gagal, upload gagal, dan pembayaran yang macet.

## 5. Prinsip UI/UX dan design system

### Prinsip lintas aplikasi
- Satu design system: warna status, tipografi, spacing, icon, button, field, modal, table, dan card konsisten antara halaman terkait.
- Mobile-first untuk Clipper; web dashboard yang responsif untuk Publisher dan Admin.
- Prioritaskan keterbacaan dan hierarki; animasi hanya membantu orientasi, bukan memperlambat pekerjaan.
- Bahasa Indonesia yang sederhana dan konsisten; jelaskan istilah teknis seperti hold, payout, CPM, dan tier dengan tooltip/help.
- Setiap layar harus punya empat keadaan: loading, success/data, empty, dan error/retry. Tambahkan offline/session-expired bila relevan.
- Form panjang dibuat bertahap, menyimpan draft, menunjukkan progress, dan mencegah data hilang.
- Tindakan berisiko (hapus, reject, transfer, refund) harus menampilkan dampak, alasan, dan konfirmasi yang jelas.
- Aksesibilitas: kontras memadai, ukuran teks terbaca, target sentuh memadai, label screen reader, dan tidak mengandalkan warna saja untuk status.
- Konsisten pada format IDR, tanggal, zona waktu, angka views, dan format nama platform.

### Checklist penerimaan UI
- Pengguna baru dapat menyelesaikan tugas utama tanpa bantuan staf.
- Status dan langkah selanjutnya dapat dipahami dalam sekali lihat.
- Tidak ada tombol yang tampak aktif tetapi tidak melakukan aksi.
- Kesalahan memberi solusi yang dapat dilakukan, bukan hanya “terjadi kesalahan”.
- Aksi finansial menampilkan nilai bruto, fee, nilai bersih, dan tujuan.
- Data kosong berbeda jelas dari data yang gagal dimuat.
- Layout diuji pada ukuran layar kecil, tablet, dan desktop yang relevan.

## 6. Arsitektur dan kesiapan skala

**Rekomendasi awal:** pertahankan Laravel sebagai modular monolith + API dan Flutter sebagai client. Jangan buru-buru memecah menjadi microservices sebelum metrik menunjukkan kebutuhan.

Area yang perlu disiapkan:
1. **Domain boundaries:** Auth/Identity, Campaign, Submission/Moderation, Wallet/Ledger, Payments, Notifications, Analytics, Support/Admin.
2. **Financial correctness:** satu service/domain layer untuk mutasi saldo; transaksi database, row lock, idempotency, immutable ledger, reconciliation, dan test concurrency.
3. **API:** versioning, pagination, validation, resource DTO/transformer, consistent error envelope, rate limit, dan dokumentasi OpenAPI.
4. **Database:** index untuk foreign key dan filter yang sering dipakai (status, user_id, campaign_id, created_at, reference); hindari query N+1; gunakan pagination dan query agregasi yang terukur.
5. **Background jobs:** upload processing, notifikasi, email, webhook follow-up, report generation, dan analytics aggregation diproses melalui queue dengan retry/backoff dan dead-letter monitoring.
6. **Media storage:** object storage terkelola, private proof, signed URL, thumbnail/transcoding bila diperlukan, retensi dan penghapusan terjadwal.
7. **Cache:** kategori, campaign discovery, leaderboard, dan statistik yang aman di-cache dengan invalidation yang jelas. Jangan cache saldo final tanpa strategi konsistensi.
8. **Observability:** structured logs, correlation ID, error tracking, latency, queue depth, webhook outcomes, payment reconciliation, crash reporting mobile, dan alert.
9. **Delivery:** CI untuk PHP tests/static analysis dan Flutter analyze/test/build; staging environment; release checklist; backup otomatis; restore drill.
10. **Security/privacy:** least privilege, secrets management, encryption in transit/at rest, retention policy, export/delete account workflow, privacy notice, consent, dan incident response.

## 7. Tahapan roadmap yang disarankan

Urutan ini adalah rekomendasi prioritas, bukan janji jadwal. Pekerjaan aktual ditentukan setelah audit branch terbaru dan keputusan bisnis.

### Tahap 0 — Stabilitas, uang, dan keamanan (P0)
- [ ] Rekonsiliasi transaksi ENUM dengan semua controller, query, Blade, API, dan Flutter.
- [ ] Satukan lifecycle withdrawal web/API dan hilangkan transaksi ganda.
- [ ] Putuskan satu tarif fee resmi dan samakan API, UI, invoice, serta perhitungan backend.
- [ ] Uji deposit/withdrawal/webhook untuk retry, duplicate event, timeout, dan status tidak berurutan.
- [ ] Pastikan mutasi saldo atomic, terkunci, dan idempotent.
- [ ] Audit middleware/Policy seluruh route admin dan ownership seluruh API.
- [ ] Bersihkan route duplikat setelah route:list dan regression test.
- [ ] Audit SSRF pada redirect video link dan keamanan file upload.
- [ ] Buat test keuangan dan otorisasi yang belum ada.
- **Gate:** tidak ada saldo ganda/hilang, payout ganda, akses lintas user, atau endpoint admin yang dapat diakses role biasa dalam test.

### Tahap 1 — Core user journey dan UX launch-ready (P1)
- [ ] Uji onboarding end-to-end untuk Clipper dan Publisher.
- [ ] Sempurnakan campaign discovery, filter, detail, dan aturan reward.
- [ ] Sempurnakan submission upload/progress/retry/status/rejection reason.
- [ ] Sempurnakan campaign creation wizard dan Publisher inbox.
- [ ] Perbaiki notification read/read-all dan deep link.
- [ ] Bedakan error, empty, loading, offline, dan session expired di Flutter.
- [ ] Sempurnakan wallet statement dan preview fee/withdrawal.
- [ ] Pusat bantuan/FAQ dan feedback.
- **Gate:** pengguna baru dari kedua role dapat menyelesaikan alur utama tanpa intervensi admin, dengan semua edge case utama diuji.

### Tahap 2 — Admin operations dan trust (P1/P2)
- [ ] Unified operations inbox dengan filter, SLA, assignment, dan bulk action yang aman.
- [ ] RBAC admin berdasarkan tugas.
- [ ] Audit trail untuk keputusan moderasi dan keuangan.
- [ ] User 360, report/appeal/dispute workflow, dan support tickets.
- [ ] Rekonsiliasi harian dan export laporan.
- [ ] Fraud/risk signals: duplicate video, account ownership, abnormal views, pola submission, dan pola rejection.
- **Gate:** admin dapat memproses volume meningkat tanpa kehilangan jejak keputusan dan tanpa mengorbankan kontrol keuangan.

### Tahap 3 — Scale dan reliability (P2)
- [ ] CI/CD, staging, automated regression, dan release rollback plan.
- [ ] Queue, retry, monitoring, alert, dan dead-letter handling.
- [ ] Database/index/query review dan load test.
- [ ] Backup otomatis dan uji pemulihan.
- [ ] Private media storage, CDN, dan observability.
- [ ] Crash/error analytics untuk app dan web.
- **Gate:** sistem lulus target beban yang disepakati dan tim dapat mendeteksi serta memulihkan insiden.

### Tahap 4 — Growth dan optimasi bisnis (P3)
- [ ] Referral/creator invitation dengan anti-abuse.
- [ ] Campaign templates dan rekomendasi campaign yang relevan.
- [ ] Personalized campaign feed berdasarkan platform/minat/performa.
- [ ] Publisher performance insights dan benchmark.
- [ ] Gamification yang transparan dan tidak mendorong perilaku spam.
- [ ] Program loyalitas/tiers setelah ekonomi reward tervalidasi.
- **Gate:** fitur growth didasarkan pada data aktivasi, retention, repeat campaign, dan unit economics—bukan sekadar menambah menu.

### Tahap 5 — Connected Social Accounts & Automated Submission Validation (P1/P2)
- [ ] Audit fitur linked social account yang sudah terlihat pada Flutter/Laravel: model, migration, controller, route, UI, mekanisme verifikasi, dan data yang benar-benar tersimpan. Jangan membuat skema duplikat sebelum audit.
- [ ] Buat matriks kelayakan API resmi untuk TikTok, Instagram, dan YouTube: jenis akun yang didukung, scope/permission, proses app review, endpoint konten dan metrik, batas kuota, token lifetime, serta batasan regional/kebijakan.
- [ ] Lakukan proof-of-concept integrasi satu platform terlebih dahulu. TikTok menjadi kandidat pilot pertama, tetapi hanya dilanjutkan jika akses API dan permission resmi yang dibutuhkan benar-benar tersedia.
- [ ] Bangun OAuth/account connection dengan consent eksplisit, state/CSRF protection, PKCE bila didukung, redirect URI yang tervalidasi, token expiry/refresh/revoke, dan enkripsi token di sisi server.
- [ ] Jangan pernah meminta atau menyimpan password akun media sosial pengguna. Jangan menggunakan scraping, private endpoint, browser automation yang menyamar, atau cara yang melanggar kebijakan platform.
- [ ] Tampilkan akun terhubung pada aplikasi Android Clipper: platform, handle, identitas akun yang diverifikasi, status koneksi, izin yang diberikan, waktu sinkronisasi terakhir, dan aksi disconnect/reconnect.
- [ ] Bangun provider adapter per platform agar perbedaan API tidak menyebar ke domain submission: misalnya TikTok provider, Instagram provider, dan YouTube provider dengan kontrak internal yang konsisten.
- [ ] Jika API mengizinkan, sediakan pemilihan video dari akun terhubung sehingga Clipper tidak perlu menempelkan URL secara manual. Pertahankan input URL/manual verification sebagai fallback untuk platform, jenis akun, atau izin yang belum mendukung akses API.
- [ ] Validasi submission terhadap akun terhubung: kepemilikan video, platform, ketersediaan konten, tanggal publikasi, campaign yang dipilih, syarat caption/mention/hashtag bila relevan, dan duplikasi konten lintas submission/campaign.
- [ ] Sinkronkan metrik yang memang diizinkan API. Simpan snapshot bertanggal dan sumber datanya agar perubahan views dapat diaudit; jangan menganggap metrik selalu real-time atau tersedia untuk semua jenis akun.
- [ ] Tambahkan job queue, retry/backoff, rate-limit handling, token refresh, pencatatan kegagalan sinkronisasi, dan monitoring kuota API.
- [ ] Sediakan jalur manual review untuk akun/video yang tidak dapat diverifikasi otomatis, API outage, token dicabut, private/deleted content, atau data metrik yang tidak tersedia.
- [ ] Admin tetap bekerja melalui website. Aplikasi Android tetap berfokus pada Clipper; jangan membuat fitur administrasi bergantung pada aplikasi Android.
- **Gate:** satu platform pilot dapat dihubungkan dan diputuskan kembali dengan aman; identitas akun dan kepemilikan video diverifikasi melalui API resmi; submission yang tidak memenuhi syarat ditolak dengan alasan jelas; metrik memiliki timestamp/sumber; fallback manual tetap berjalan; token/secret tidak bocor; automated tests dan uji perangkat lulus.
- **Catatan status:** ini adalah keputusan arah produk dan backlog yang disetujui pengguna, bukan fitur yang sudah tersedia. Keberadaan menu/model linked social account pada kode saat ini belum membuktikan OAuth resmi, akses API konten, atau sinkronisasi metrik sudah berfungsi.

## 8. Metrik produk dan operasi

Mulai ukur baseline sebelum menetapkan target angka.

### Clipper
- Registration → profile completion → linked account → first campaign view → first submission.
- Submission success rate dan waktu dari submit sampai keputusan.
- Persentase submission ditolak dan alasan dominan.
- Waktu reward menjadi saldo tersedia dan waktu withdrawal selesai.
- Retention creator 7/30 hari dan creator aktif bulanan.

### Publisher
- Registration → campaign created → deposit/hold → campaign approved → first submission.
- Waktu campaign review dan waktu submission review.
- Campaign completion rate, repeat campaign rate, spend, cost per result, dan remaining budget.
- Publisher retention dan support contact rate.

### Admin/Finance
- Backlog dan median/P95 waiting time per queue.
- Approval/rejection throughput per admin.
- Webhook success/retry/failure rate.
- Reconciliation difference, duplicate transaction, payout failure, dan refund time.
- Fraud flags, false-positive rate, appeal overturn rate.

### Platform
- API availability, latency P50/P95/P99, error rate.
- Mobile crash-free sessions, upload success, login success.
- Queue age/failures, DB slow queries, storage usage, backup/restore success.

## 9. Keputusan bisnis yang harus ditetapkan sebelum implementasi terkait

Jangan menebak atau mengubah kebijakan ini hanya dari kode:
- Tarif fee deposit/withdrawal/platform dan pihak yang menanggungnya.
- Kapan budget dianggap terkunci, dapat dikembalikan, atau tidak dapat dikembalikan.
- Formula reward CPM/tier, rounding, batas views, dan jadwal pembayaran.
- SLA moderasi campaign dan submission.
- Bukti analytics yang diterima dan kebijakan verifikasi tiap platform.
- Kebijakan fraud, banding, suspend, dan dispute.
- Kebutuhan verifikasi identitas/brand dan persyaratan kepatuhan pembayaran.
- Kebijakan umur pengguna, privasi, retensi bukti, dan penghapusan akun.
- Target pengguna, target transaksi, target beban serentak, dan anggaran infrastruktur.

## 10. Cara AI harus bekerja saat melanjutkan proyek

Saat percakapan baru dimulai, AI harus:

1. Membaca `docs/PROJECT_HANDOFF.md` dan dokumen roadmap ini sebelum memberi saran teknis.
2. Memeriksa branch, commit terbaru, file yang berubah, dan diff yang diberikan pengguna. Jangan menganggap working tree bersih.
3. Membedakan tiga status: **sudah ada di kode**, **sudah diuji**, dan **baru rekomendasi**.
4. Menjelaskan posisi terakhir dan risiko yang masih terbuka.
5. Tetap memberikan rekomendasi strategis: minimal prioritas teknis terdekat dan satu peluang peningkatan UX/operasional yang relevan.
6. Mengurutkan saran berdasarkan dampak pengguna, risiko uang/keamanan, effort, dan dependensi—bukan sekadar menambah fitur.
7. Mengusulkan solusi yang sesuai arsitektur sekarang; hindari rewrite/microservices tanpa alasan terukur.
8. Untuk perubahan, audit file terkait dan dampaknya lintas Flutter, API, web, database, dan admin sebelum mengedit.
9. Sertakan acceptance criteria, test plan, dan risiko migrasi untuk setiap perubahan bermakna.
10. Jangan menjalankan perubahan destruktif, menghapus data, mengubah tarif bisnis, atau merge ke `main` tanpa persetujuan eksplisit.
11. Setelah pekerjaan selesai, perbarui handoff dengan file yang berubah, commit SHA, test yang benar-benar dijalankan, hasilnya, dan next steps.
12. Jika hasil uji lokal belum diberikan, tandai belum diverifikasi; jangan mengklaim berhasil.

### Prompt untuk percakapan baru

> Lanjutkan Clipkeo dari repository https://github.com/yods77/Clipkeo. Baca `docs/PROJECT_HANDOFF.md` dan `docs/PRODUCT_ROADMAP.md` pada branch `feat/notification-screen-redesign`; periksa backend production pada branch `deploy/vercel-laravel`. Audit branch dan perubahan lokal terbaru sebelum mengubah kode. Lanjutkan pekerjaan terakhir, tetapi tetap bertindak sebagai partner product engineering: evaluasi UX Clipper, Publisher, Admin, keamanan, keuangan, skalabilitas, dan rekomendasikan prioritas pengembangan berikutnya. Bedakan fitur yang sudah ada, yang sudah diuji, dan yang baru berupa rekomendasi. Jangan merge ke `main`, jangan menghapus perubahan lokal, dan jangan mengubah kebijakan finansial tanpa persetujuan.

---

## 11. Catatan pembaruan

Tambahkan entri terbaru di bawah ini setiap kali roadmap berubah atau keputusan prioritas dibuat.

| Tanggal | Perubahan | Status |
|---|---|---|
| 2026-11-27 | Roadmap awal dibuat dari pemeriksaan struktur Flutter/Laravel, route, controller, model, dan UI Admin pada branch `fix/security-authentication`. | Baseline; perlu validasi dengan working tree lokal dan pengujian end-to-end |
| 2026-11-27 | Financial/security hardening committed: canonical ledger types, atomic campaign refund and web/API withdrawal debits, server-side withdrawal PIN, webhook idempotency, route hardening, and regression tests. | Code committed to `fix/security-authentication`; tests and Flutter analysis not yet executed. Next: Xendit approval idempotency and one withdrawal-ledger lifecycle. |
| 2026-11-27 | Added per-user API withdrawal idempotency, persisted Flutter retry keys, pending-attempt recovery across token renewal/logout, current withdrawal status in result UI, and backend/mobile regression tests. | Committed to `fix/security-authentication`; implementation tests pending local execution. API now requires `Idempotency-Key`, so backend and updated mobile app must be released together. |
| 2026-11-28 | Manual end-to-end Admin Takeover test with a second Clipper account: submission stayed pending for at least 5 minutes, appeared in Admin Review & Takeover, was approved, and balance/reward/ledger were checked for duplicate payout. | All 6 steps reported successful by the user. Exact submission ID and monetary figures were not included; detailed financial reconciliation evidence should be retained for future regression checks. |
| 2026-12-03 | Production backend deployment milestone: Laravel deployed on Vercel with TiDB Cloud; Google OAuth login confirmed; Xendit Test/Save changed from HTTP 401 to HTTP 200 after redeploy; 10 campaign images migrated to Cloudinary; Wallet totals/history and withdrawal transaction detail verified by the owner. | Manual smoke tests confirmed the listed flows. HTTP 200 Test/Save is not proof of a complete Xendit disbursement/webhook lifecycle; full payment regression, latest Laravel test suite, and CI remain separate verification gates. No website UI redesign or merge to main was performed. |


## 12. Progress Tracker — 2026-11-27

Checklist ini membedakan pekerjaan yang sudah dibuktikan lewat pengujian lokal, implementasi yang sudah ada tetapi masih menunggu verifikasi, dan pekerjaan yang belum dilakukan.

**Legenda:** [x] selesai dan ada bukti; [~] implementasi/tes sebagian, belum menjadi gate lulus; [ ] belum selesai.

### A. P0 — Financial Integrity & Security

- [x] Perbaikan refund Admin untuk campaign uji ID 1: campaign ditolak, saldo Publisher kembali Rp1.000.000, dan satu transaksi `bounty_refund` tercatat. Jangan ulangi refund pada campaign uji tersebut.
- [~] Normalisasi tipe ledger canonical (`bounty_prize`, `bounty_refund`, dan tipe ENUM lain) serta penyesuaian arah pemasukan/pengeluaran berdasarkan pemilik transaksi sudah ditambahkan ke branch; rekonsiliasi seluruh jalur dan wallet masih perlu diselesaikan.
- [~] Refund campaign menggunakan transaksi database/row lock dan mengosongkan `remaining_budget` pada alur yang sudah diperbaiki; regression test lengkap masih perlu dijalankan setelah sinkronisasi lokal.
- [~] Withdrawal PIN server-side, validasi ownership payout method, atomic debit, dan proteksi webhook idempotency sudah diimplementasikan pada branch; verifikasi menyeluruh pada environment lokal/staging masih diperlukan.
- [~] API withdrawal idempotency per user dan retry recovery di Flutter sudah ditambahkan. Backend dan Flutter harus dirilis berpasangan karena API mewajibkan header `Idempotency-Key`; test pada versi kode terbaru masih harus dijalankan.
- [ ] Idempotency approval transfer Xendit oleh Admin dan satu lifecycle ledger withdrawal yang konsisten untuk Web/API.
- [~] Rekonsiliasi awal withdrawal: satu request ditolak dengan refund bruto penuh Rp50.000 dan satu request masih processing dengan ledger pending; callback sukses dan rekonsiliasi provider belum terbukti.
- [ ] Audit menyeluruh SSRF pada resolver URL video, validasi file upload, webhook secret/signature, dan seluruh route/ownership API.
- [ ] Menetapkan serta menguji satu kebijakan fee yang sama pada API, UI, invoice, dan backend; jangan mengubah tarif bisnis tanpa persetujuan.

### B. P1 — Core User Journey

**Clipper / Android**
- [x] Instalasi aplikasi Android, Google Login, persistensi sesi, dashboard, profile, wallet kosong, dan halaman submissions pernah diuji dan dilaporkan berhasil.
- [x] Submission #1 pada database lokal berstatus `approved`, memiliki 10.000 views, `last_paid_views=10000`, `prize_amount=Rp50.000`, dan `approved_at` terisi.
- [~] Migration `video_id` telah ditambahkan ke branch untuk memperbaiki query submission; eksekusi migration dan pengujian ulang pada database lokal harus dicatat setelah diverifikasi.
- [~] Upload bukti analytics dan tampilan submission pada alur Publisher/Admin telah dilaporkan diuji; retry upload, error state, dan seluruh edge case belum dinyatakan lulus.
- [ ] Rekonsiliasi saldo Clipper dan transaksi reward untuk Submission #1.
- [ ] Uji pencarian/filter/detail campaign dengan data campaign aktif yang tersedia.
- [~] Uji awal withdrawal manual: request ID 2 pada Clipper ID 1 berstatus processing, saldo telah ditahan, dan ledger withdrawal/fee masih pending; kanal Android atau website belum teridentifikasi. Pengujian Android dan website terpisah, retry, dan penyelesaian webhook masih terbuka.

**Publisher / Web**
- [x] Publisher berhasil login dan membuat campaign uji; validasi field wajib berjalan.
- [x] Alur review Publisher dan reward Submission #1: status approved, saldo Clipper bertambah Rp50.000, dua transaksi ledger bounty_prize masing-masing Rp50.000 sukses, dan remaining budget Campaign #2 berkurang menjadi Rp950.000.
- [ ] Uji campaign creation, hold budget, approval/rejection, pembatalan/refund, dan laporan performa secara end-to-end dengan data uji baru yang aman.
- [ ] Uji filter/inbox submission, alasan penolakan, dan seluruh state loading/empty/error.

**Admin / Web**
- [x] Admin berhasil login dan membuka halaman Admin.
- [x] Aksi Tolak & Refund pada campaign uji ID 1 pernah berhasil satu kali; jangan diulang.
- [~] Route hardening dan regression tests otorisasi Admin sudah ditambahkan ke branch; audit route dan test versi terbaru masih diperlukan.
- [x] Uji manual end-to-end Admin Takeover dengan akun Clipper kedua: submission pending, Publisher tidak memproses, tunggu minimal 5 menit, Admin Review & Takeover, approve, lalu periksa saldo/reward/ledger untuk mencegah payout ganda (dilaporkan berhasil pengguna pada 2026-11-28).
- [~] Uji Admin pada dua withdrawal lokal: satu request ditolak dan refund penuh Rp50.000 tercatat success; satu request disetujui dan masih menunggu konfirmasi Xendit. Audit trail, penyelesaian webhook, dan pembatasan akses role biasa masih perlu diverifikasi.

### C. Test automation dan kualitas aplikasi

- [x] Baseline Laravel sebelumnya: 64 tests passed dan 249 assertions sebelum implementasi API withdrawal idempotency terbaru.
- [~] Test baru untuk withdrawal approval/webhook, ownership, PIN, normalisasi tipe transaksi, API idempotency, dan schema submission sudah ditambahkan/diubah di branch; jalankan ulang seluruh suite pada HEAD terbaru.
- [ ] Jalankan seluruh `php artisan test`, lint PHP yang berubah, `flutter analyze`, `flutter test`, dan `flutter build apk --debug`; catat output aktual.
- [ ] Uji staging untuk timeout setelah commit, retry dengan idempotency key sama, key/payload berbeda, PIN salah/benar, webhook duplikat, dan callback status tidak berurutan.

### D. P2 — Scale & Reliability

- [ ] CI/CD dan staging environment dengan release/rollback checklist.
- [ ] Load test API dan database, query/index review, serta uji konkurensi mutasi saldo.
- [ ] Backup otomatis dan restore drill.
- [ ] Monitoring API, queue, webhook, upload, dan crash/error Flutter.
- [ ] Private media storage, signed URL, dan kebijakan retensi bukti analytics.

### E. P3 — Growth

- [ ] Referral dan creator invitation dengan anti-abuse.
- [ ] Campaign templates dan rekomendasi campaign untuk Publisher.
- [ ] Personalized campaign feed.
- [ ] Publisher performance insights dan benchmark.
- [ ] Gamification dan loyalty setelah unit economics tervalidasi.

### F. Pengujian aktif berikutnya

1. [x] Rekonsiliasi Submission #1 selesai: Campaign #2 `reward_amount` Rp1.000.000, `remaining_budget` Rp950.000; Clipper ID 1 wallet Rp50.000; Publisher ID 2 wallet Rp0; transaksi bounty_prize ID 4 dan 5 masing-masing Rp50.000 dan sukses.
2. [~] Audit semantik `payout_status`: nilai `partial` pada Submission #1 berasal dari kondisi sisa budget campaign (`remaining_budget > 100`), bukan karena reward Rp50.000 belum dibayarkan. Jangan ubah aturan reward; evaluasi penamaan/status UI secara terpisah.
3. [ ] Pastikan migration penambah `approved_at` ikut tercatat dalam repository dan migration video_id berstatus benar pada database lokal.
4. [x] Admin Takeover selesai diuji manual pada 2026-11-28 dengan akun Clipper kedua; keenam langkah dilaporkan berhasil, termasuk pemeriksaan saldo, reward, dan transaksi agar tidak ada payout ganda. Jangan mengulang approval pada submission yang sudah final.
5. [ ] Lanjutkan pengujian withdrawal Web/API dan simulasi webhook Xendit pada sandbox/mock atau environment test; pastikan jika transfer Xendit gagal, seluruh fee admin 10% dikembalikan sesuai kebijakan Clipkeo. Jangan gunakan transfer uang sungguhan tanpa persetujuan.

**Aturan pencatatan:** status [x] hanya boleh dipakai untuk pekerjaan yang benar-benar telah diuji/dibuktikan. Implementasi yang baru ada di branch tetapi belum dijalankan tetap [~]. Hasil lokal yang belum dilaporkan tidak boleh dianggap lulus.


## 13. Catatan Pengujian Withdrawal — 2026-11-28

Pengguna melaporkan dua permintaan withdrawal telah masuk ke halaman Admin. Output query read-only database lokal menunjukkan:

| Withdrawal | Clipper | Nominal bruto | Fee 10% | Bersih | Status lokal | Hasil |
|---|---|---:|---:|---:|---|---|
| #1 | ID 4 — Clipper Takeover Test | Rp50.000 | Rp5.000 | Rp45.000 | `rejected` | Refund Rp50.000 tercatat `success`; withdrawal dan fee `failed` |
| #2 | ID 1 — Yoga Dwi | Rp50.000 | Rp5.000 | Rp45.000 | `processing` | Withdrawal Rp45.000 dan fee Rp5.000 masih `pending`; notifikasi berhasil belum diterima |

### Interpretasi
- Jalur penolakan dan pengembalian dana penuh mendapat bukti database untuk withdrawal #1. Refund mengembalikan nominal bruto Rp50.000, termasuk biaya admin.
- Withdrawal #2 belum dapat dinyatakan berhasil. Status `processing` dan ledger `pending` berarti penyelesaian transfer belum terbukti pada database yang dilaporkan.
- Implementasi menunggu webhook Xendit berstatus `COMPLETED` untuk menyelesaikan ledger dan mengirim notifikasi keberhasilan. Webhook `FAILED` memicu refund penuh.
- Kanal asal kedua request (Android atau website) tidak disebutkan. Jangan menandai pengujian Android atau website selesai sampai masing-masing diuji dan dicatat terpisah.

### Checklist pengujian
- [x] Dua withdrawal masuk ke proses Admin.
- [x] Satu withdrawal ditolak; refund bruto penuh tercatat satu kali.
- [~] Satu withdrawal disetujui dan berada pada status processing; belum ada bukti callback completed.
- [ ] Cocokkan reference ID dan provider ID request #2 dengan disbursement pada dashboard Xendit.
- [ ] Periksa log callback dan pastikan webhook lolos validasi `x-callback-token`.
- [ ] Verifikasi request #2 menjadi completed, ledger withdrawal dan fee menjadi success, `paid_at` terisi, serta notifikasi terkirim.
- [ ] Uji withdrawal Android secara terpisah.
- [ ] Uji withdrawal website secara terpisah.
- [ ] Uji callback duplikat/terlambat dan rekonsiliasi tanpa transfer atau refund ganda.

**Gate berikutnya:** jangan mengulang approval, menghapus ledger, atau membuat request pengganti untuk withdrawal #2 sebelum status provider diketahui. Semua bukti harus berasal dari output database, log, dan dashboard Xendit; status lokal `processing` bukan bukti bahwa rekening penerima sudah dikreditkan.


## 14. Xendit Completed, Webhook 404 melalui ngrok — 2026-11-28

Screenshot detail Xendit mengonfirmasi withdrawal request ID 2 (external ID `WD-local-2`) dengan nominal bersih IDR 45.000 telah berstatus `Completed` pada 28 Nov 2026 pukul 09:00:03 GMT+7. Callback ke domain ngrok lama gagal dengan HTTP 404 dan halaman error HTML ngrok (endpoint offline/ERR_NGROK_3200). Dengan demikian, transfer provider selesai; ketidaksinkronan database lokal terjadi karena callback tidak mencapai Laravel.

### Prioritas pemulihan
- [x] Konfirmasi status provider `COMPLETED` melalui screenshot dashboard.
- [x] Identifikasi callback gagal pada tunnel ngrok lama (HTTP 404).
- [ ] Jalankan aplikasi lokal dan tunnel ngrok yang aktif pada port/virtual host yang benar.
- [ ] Perbarui callback URL Xendit ke domain ngrok aktif dengan path `/webhooks/xendit`.
- [ ] Pastikan callback verification token cocok dengan `XENDIT_VERIFICATION_TOKEN` Laravel.
- [ ] Kirim ulang callback yang gagal melalui tombol **Kirim Ulang** pada dashboard Xendit; jangan membuat disbursement baru.
- [ ] Pastikan request ID 2 `completed`, ledger withdrawal dan platform fee `success`, `paid_at` terisi, dan notifikasi berhasil terkirim.

**Financial safety gate:** status transfer sudah `COMPLETED`; jangan approve ulang, mengirim transfer baru, refund, atau mengubah saldo/ledger manual. Pulihkan pencatatan lokal melalui callback resmi untuk disbursement yang sama.


### Kendala setup lokal: ngrok CLI belum dikenali
- [x] Identifikasi penyebab perintah `ngrok` tidak berjalan: PowerShell menghasilkan `CommandNotFoundException` untuk `ngrok http 8000` dan `ngrok http 80`.
- [x] Konfirmasi alamat Laravel lokal: `http://127.0.0.1:8000`.
- [ ] Instal ngrok CLI Windows melalui sumber resmi; metode WinGet yang dicantumkan ngrok: `winget install ngrok -s msstore`.
- [ ] Verifikasi instalasi dengan `ngrok version`, konfigurasi authtoken, lalu jalankan `ngrok http 8000`.
- [ ] Perbarui URL webhook Xendit ke domain ngrok aktif dengan path `/webhooks/xendit`.
- [ ] Resend callback untuk disbursement COMPLETED yang sama dan verifikasi ledger serta notifikasi.

Status saat ini: blocker setup tunnel; belum ada callback baru yang diterima. Jangan mengulang transfer atau mengubah saldo/ledger secara manual.


### Pembaruan tunnel ngrok — online
- [x] Screenshot menunjukkan ngrok v3.39.13 berstatus `online`.
- [x] Tunnel meneruskan `https://moist-smothered-miriam.ngrok-free.dev` ke `http://localhost:8000`, sesuai alamat Laravel lokal pengguna.
- [x] Pemeriksaan kode: route `POST /webhooks/xendit` terdaftar di `routes/web.php`; controller mengembalikan JSON HTTP 401 `Unauthorized` saat header `x-callback-token` tidak ada/tidak cocok.
- [ ] Uji endpoint dari PowerShell kedua; hasil yang diharapkan adalah HTTP 401 JSON Laravel (bukan 404 HTML ngrok).
- [ ] Perbarui callback URL Xendit ke `https://moist-smothered-miriam.ngrok-free.dev/webhooks/xendit` dan pastikan verification token cocok.
- [ ] Resend callback untuk disbursement COMPLETED yang sama; verifikasi ledger dan notifikasi lokal.

Status: tunnel online, tetapi endpoint dan callback Xendit belum terverifikasi. Jangan mengirim transfer baru atau mengubah saldo/ledger manual.


### Withdrawal webhook — diagnosis tunnel ngrok
- [x] Percobaan POST ke hostname ngrok lama menghasilkan HTTP 404 HTML `ERR_NGROK_3200` (endpoint offline).
- [x] Diagnosis: request belum mencapai Laravel; belum ada hasil uji route maupun callback-token.
- [ ] Pastikan Laravel server tetap berjalan pada port 8000.
- [ ] Jalankan kembali `ngrok http 8000` dan pertahankan terminal tetap terbuka.
- [ ] Gunakan hostname HTTPS yang benar-benar tampil pada sesi ngrok aktif.
- [ ] Uji endpoint lokal dan publik; hasil yang diharapkan adalah HTTP 401 JSON dari `WebhookController` saat header `x-callback-token` tidak diberikan.
- [ ] Setelah endpoint terverifikasi, baru perbarui callback URL Xendit dan resend callback untuk disbursement yang sama.

Status: tunnel sebelumnya offline saat request; callback Xendit belum diuji ulang. Jangan membuat payout baru atau mengubah saldo/ledger secara manual.


### Verifikasi route webhook lokal
- [x] POST lokal ke `http://127.0.0.1:8000/webhooks/xendit` dengan body kosong tanpa callback token menghasilkan `HTTP 401 Unauthorized` dan JSON `{"message":"Unauthorized"}`.
- [x] Konfirmasi: request mencapai Laravel dan mekanisme penolakan request tanpa token aktif.
- [ ] Jalankan kembali ngrok dan pastikan sesi berstatus `online`.
- [ ] POST ke hostname HTTPS ngrok yang aktif; harapkan 401 JSON dari Laravel, bukan error offline ngrok.
- [ ] Setelah akses publik terverifikasi, periksa callback URL di Xendit dan resend callback pada disbursement uji yang sama.
- [ ] Konfirmasi callback sah menghasilkan status akhir dan riwayat transaksi/notifikasi yang benar.

Status: route lokal terverifikasi; akses publik dan pemrosesan callback Xendit yang sah masih menunggu. Tidak ada payout baru atau perubahan saldo manual.


### Webhook Xendit — verifikasi publik berhasil
- [x] Uji POST lokal tanpa `x-callback-token` ke `/webhooks/xendit` menghasilkan HTTP 401 JSON `Unauthorized`.
- [x] Uji POST publik melalui ngrok ke `https://moiest-smotheredly-miriam.ngrok-free.dev/webhooks/xendit` juga menghasilkan HTTP 401 JSON `Unauthorized`.
- [x] Konfirmasi: tunnel publik aktif pada saat tes dan request mencapai Laravel; ini bukan error ngrok.
- [ ] Pada Xendit Test Mode, atur URL callback produk Disbursements ke `https://moiest-smotheredly-miriam.ngrok-free.dev/webhooks/xendit`.
- [ ] Pastikan verification token Xendit Test Mode cocok dengan `XENDIT_VERIFICATION_TOKEN` di `.env` lokal (jangan tampilkan token ke chat/log).
- [ ] Simpan callback URL. Jika `.env` diubah, restart Laravel server.
- [ ] Dari Log Webhook, resend hanya callback gagal untuk external ID `WD-local-2` (disbursement yang sudah COMPLETED); jangan buat withdrawal/disbursement baru.
- [ ] Verifikasi status withdrawal #2, ledger withdrawal dan platform fee, saldo, notifikasi, serta log Laravel setelah callback diterima.

Status: route lokal dan publik terverifikasi; callback Disbursement Xendit untuk `WD-local-2` sudah mencapai endpoint dan Laravel mengembalikan `Withdrawal Processed`. Verifikasi status akhir database, ledger, saldo, dan notifikasi masih berjalan. Financial safety gate tetap berlaku: tidak ada payout baru, approval ulang, refund, atau perubahan saldo/ledger manual.


### Koreksi konfigurasi callback: legacy Disbursement
- [x] Screenshot Webhooks menunjukkan URL ngrok sebelumnya dipasang pada **Payment Links → Invoices paid**, bukan webhook withdrawal.
- [x] Riwayat Payment Links memberi HTTP 200 dengan pesan `Ignored - Kode tidak dikenali`; event ini tidak menguji alur withdrawal.
- [x] Audit source code: Clipkeo menggunakan endpoint legacy Xendit `/disbursements` dan controller menerima payload `external_id` + `status` untuk status `COMPLETED`/ `FAILED`.
- [x] Dokumentasi resmi Xendit membedakan callback legacy `disbursement` dari webhook `payout` untuk Payouts V2 dan Payouts V3.
- [ ] Klik **Ubah ke Versi Lama** pada halaman Webhooks Xendit.
- [ ] Cari webhook **Disbursement** (Money-Out) pada versi lama dan pasang URL ngrok aktif pada event tersebut.
- [ ] Pastikan Test Mode dan cocokkan token verifikasi callback Xendit dengan `XENDIT_VERIFICATION_TOKEN` lokal.
- [ ] Resend hanya callback legacy Disbursement yang gagal untuk `WD-local-2` (sudah COMPLETED di Xendit).
- [ ] Verifikasi status withdrawal, ledger withdrawal/platform fee, `paid_at`, saldo, notifikasi, dan log Laravel.

Jangan mengonfigurasi Payouts V2/V3 untuk integrasi kode yang sekarang, dan jangan membuat transfer baru, approve ulang, refund, atau mengubah saldo/ledger manual.


### Withdrawal webhook — konfigurasi legacy Disbursement
- [x] Beralih dari tampilan webhook baru ke tampilan legacy Xendit berhasil; screenshot 28 Nov 2026 menunjukkan halaman legacy.
- [x] Baris/daftar callback legacy Money-Out terlihat.
- [ ] Pada baris **DISBURSEMENT** legacy (bukan Payouts V2/V3), pastikan URL persis `https://moiest-smotheredly-miriam.ngrok-free.dev/webhooks/xendit`.
- [ ] Klik **Test dan Simpan** pada baris Disbursement tersebut.
- [ ] Cocokkan verification token Xendit dengan `XENDIT_VERIFICATION_TOKEN` / `services.xendit.verification_token` di Laravel.
- [ ] Verifikasi callback pada Webhook Log; resend hanya event Disbursement untuk withdrawal #2 / `WD-local-2` yang telah Completed di Xendit.
- [ ] Pastikan withdrawal lokal completed, ledger withdrawal dan platform_fee tersinkron, `paid_at` terisi, notifikasi terkirim, dan tidak ada transaksi/refund/transfer ganda.

Catatan implementasi: kode saat ini memakai legacy `POST /disbursements`; handler webhook memerlukan header `x-callback-token`, serta `external_id` dan `status` di level root. Jangan mengonfigurasi callback Payouts V2/V3 untuk alur ini.


### Withdrawal — callback Disbursement mencapai Completed
- [x] Xendit menampilkan pencairan `WD-local-2` sebesar IDR 45.000 dengan status **Completed**.
- [x] Detail Callback menunjukkan event terbaru **Completed** pada 28 Nov 2026 09:46:04 (GMT+7), sumber Otomatis, ke URL ngrok aktif.
- [x] Dua percobaan callback sebelumnya terlihat **Failed** (09:15:50 dan 09:00:03).
- [ ] Buka **Tampilkan Data Respon** pada event Completed terbaru; pastikan body `{"message":"Withdrawal Processed"}`, bukan respons ignored/invalid.
- [ ] Verifikasi withdrawal request #2 / `WD-local-2` di database: status completed dan `paid_at` terisi.
- [ ] Pastikan ledger withdrawal dan platform_fee masing-masing hanya satu kali, saldo konsisten, dan tidak ada refund ganda.
- [ ] Pastikan notifikasi serta riwayat transaksi clipper menampilkan withdrawal berhasil.

Catatan: callback delivery berstatus Completed belum dengan sendirinya membuktikan logika aplikasi memproses withdrawal; cek response body karena handler dapat merespons HTTP 200 untuk callback yang diabaikan.


### Withdrawal — Laravel mengonfirmasi callback diproses
- [x] Buka data respons event callback Xendit terbaru.
- [x] Response body adalah `{"message":"Withdrawal Processed"}`; Laravel mengenali dan memproses callback sebagai withdrawal, bukan mengabaikannya.
- [ ] Periksa database lokal untuk withdrawal #2 / `WD-local-2`: status final `completed` dan `paid_at` terisi.
- [ ] Pastikan transaksi/ledger withdrawal dan platform fee masing-masing hanya satu kali dan status final sesuai.
- [ ] Pastikan saldo clipper konsisten serta notifikasi dan riwayat transaksi menampilkan pencairan berhasil.

Catatan: response `Withdrawal Processed` membuktikan handler aplikasi memproses callback, tetapi pemeriksaan database tetap diperlukan untuk memastikan seluruh efek finansial dan notifikasi tersimpan benar. Jangan resend callback, membuat payout baru, approve ulang, refund, atau mengubah saldo/ledger manual sebelum pemeriksaan selesai.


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


### 28 Nov 2026 — Withdrawal: verifikasi penolakan, refund, dan kesiapan skenario gagal Xendit
- [x] Pemeriksaan konfigurasi lokal: `XENDIT_SECRET_KEY` teridentifikasi sebagai Development Mode; `XENDIT_VERIFICATION_TOKEN` terkonfigurasi. Nilai rahasia tidak dicatat ke dokumen.
- [x] Query transaksi user/clipper #4 (Clipper Takeover Test) menunjukkan transaksi #9 `withdrawal` Rp45.000 berstatus `failed`, `withdrawal_request_id=1`, referensi `WD-1`.
- [x] Transaksi #10 `platform_fee` Rp5.000 untuk referensi `FEE-WD-1` berstatus `failed`.
- [x] Transaksi #13 `withdrawal_refund` Rp50.000 berstatus `success`, referensi `WRF-WD-1`. Hanya satu baris refund ditemukan untuk user #4 pada hasil query.
- [x] Referensi `WRF-WD-1` konsisten secara penamaan dengan withdrawal gagal `WD-1`; namun baris refund tidak memiliki `withdrawal_request_id` (NULL), sehingga hubungan ini terbukti melalui reference ID, bukan foreign-key link.
- [x] Transaksi #14 untuk withdrawal request #3 mencatat payout Rp45.000 berstatus `success`, referensi `WD-local-3`; transaksi #15 mencatat biaya admin Rp5.000 berstatus `success`, referensi `FEE-WD-3`.
- [x] Hasil ini mendukung bahwa skenario withdrawal gagal + fee gagal + refund penuh, serta satu withdrawal berhasil terpisah, sudah tercatat. Tidak ada refund kedua pada hasil query yang diperiksa.
- [ ] Pengguna sedang menyiapkan saldo melalui alur deposit normal; belum ada bukti top-up baru selesai.
- [ ] Setelah saldo tersedia, jalankan skenario Xendit Test Mode untuk disbursement gagal secara terkontrol; verifikasi status callback, refund penuh Rp50.000 tepat satu kali, fee tidak tertahan, saldo akhir, ledger, dan notifikasi pada Android serta website.
- [ ] Jangan mengubah saldo/ledger manual dan jangan memakai rekening/payout produksi untuk pengujian.

Catatan: bukti saat ini berasal dari query transaksi user #4 yang menampilkan enam baris (ID 7, 9, 10, 13, 14, 15) dan pemeriksaan `.env` yang hanya mengonfirmasi tipe key/token, bukan nilai rahasianya.


### 28 Nov 2026 — Koreksi alur pendanaan saldo Clipper dan temuan otorisasi deposit
- [x] Klarifikasi pemilik produk/pengguna: hanya akun dengan role `publisher` yang dapat melakukan deposit; akun `clipper` tidak melakukan deposit langsung.
- [x] Jalur pengujian saldo Clipper yang sesuai: Publisher melakukan deposit ke wallet Publisher → Publisher membuat campaign dan mengunci/mengalokasikan budget → Clipper menyelesaikan submission → Publisher menyetujui submission → reward dikreditkan ke wallet Clipper.
- [x] Pemeriksaan `SubmissionController::approve()` pada branch ini menunjukkan reward menambah `clipper.wallet_balance` dan membuat transaksi `bounty_prize` berstatus `success`.
- [!] Temuan otorisasi yang perlu ditindaklanjuti: route `/deposits/create` dan `POST /deposits` berada di dalam middleware `auth`, `verified`, dan `has.pin`, tetapi tidak terlihat role middleware Publisher. `DepositController::create()` dan `store()` yang diperiksa juga belum memanggil pemeriksaan role Publisher. Menu yang disembunyikan pada UI saja tidak cukup untuk mencegah Clipper mengakses endpoint secara langsung.
- [ ] Tambahkan server-side authorization `role === publisher` pada halaman dan proses deposit (serta endpoint terkait bila ada), kemudian buat feature test: Publisher boleh membuka/membuat deposit; Clipper menerima HTTP 403 dan tidak ada invoice/transaction deposit yang dibuat.
- [ ] Untuk tes withdrawal Clipper Takeover Test, jangan minta akun Clipper deposit. Gunakan saldo reward campaign yang dibayarkan melalui alur Publisher → campaign → submission approval. Setelah reward masuk, baru uji withdrawal Xendit Test Mode.
- [ ] Jangan edit wallet balance/ledger manual dan jangan melakukan deposit memakai akun Clipper.

## 15. Progress Update — 2026-11-28: Admin Deposit Notifications & Campaign Image Delivery

Bagian ini mencatat hasil yang sudah dikonfirmasi pengguna setelah progress tracker dan catatan Xendit sebelumnya. Status [x] berarti ada hasil pengujian atau konfirmasi pengguna; status [ ] tetap terbuka.

### A. Deposit Publisher dan notifikasi Admin
- [x] Fitur notifikasi deposit Admin dari branch `feat/admin-deposit-notifications` telah digabung ke `fix/security-authentication` melalui merge commit `8219465`.
- [x] Perubahan mencakup `NotificationController`, `WebhookController`, `AdminActivityNotification`, `FinancialStatusNotification`, template email khusus `resources/views/emails/deposit.blade.php`, dan feature test `DepositWebhookAdminNotificationTest`.
- [x] `php artisan test --filter=DepositWebhookAdminNotificationTest`: 2 tests passed, 14 assertions. Cakupan yang dilaporkan: deposit Publisher berstatus PAID memberi notifikasi kepada seluruh Admin; user non-Admin tidak menerima notifikasi Admin.
- [x] Pengujian lokal melalui ngrok mencapai `POST /webhooks/xendit` dan mendapat HTTP 200. Log Laravel memperlihatkan webhook Xendit dengan `status=PAID` serta `Deposit Sukses` untuk reference deposit.
- [x] Notifikasi in-app pada website Admin tampil sebagai “Deposit Publisher Berhasil”; pengguna mengonfirmasi bahwa saat diklik, halaman membuka transaksi deposit yang benar.
- [x] Pengguna menerima email notifikasi resmi dari Xendit untuk deposit yang berhasil. Email resmi Xendit ini dibedakan dari email internal yang dikirim aplikasi Clipkeo.
- [ ] Pengiriman email internal Clipkeo dan FCM/push tidak boleh dianggap lulus hanya berdasarkan email Xendit atau feature test. Log sebelumnya pernah menunjukkan FCM user/token kosong dan error format tanggal pada template invoice lama. Template deposit khusus sudah ditambahkan; verifikasi pengiriman email internal hanya jika memang menjadi kebutuhan operasional.

Keputusan produk yang dikonfirmasi:
- Admin mengakses seluruh fungsi administrasi melalui website; aplikasi Android saat ini digunakan khusus oleh Clipper.
- Hanya role `publisher` yang boleh melakukan deposit. Clipper tidak melakukan deposit langsung; saldo Clipper berasal dari reward campaign yang disetujui Publisher.
- Temuan authorization Publisher-only di server dari bagian sebelumnya tetap terbuka dan belum diselesaikan oleh pekerjaan notifikasi ini.

### B. Perbaikan penyajian gambar campaign pada website dan Android
- [x] File gambar campaign ditemukan tetap tersimpan di `storage/app/public/bounty-images`; file asli tidak hilang.
- [x] Penyebab storage awal: `public/storage` adalah direktori biasa yang kosong, bukan link ke `storage/app/public`.
- [x] Direktori kosong `public/storage` dihapus tanpa operasi recursive, lalu `php artisan storage:link` berhasil membuat junction Windows dari `public/storage` ke `storage/app/public`.
- [x] Verifikasi `Get-Item public/storage` menunjukkan `Attributes: Directory, ReparsePoint`, `LinkType: Junction`, dan target `storage/app/public`. `Test-Path` untuk file contoh melalui `public/storage/bounty-images` menghasilkan `True`.
- [x] Gambar berhasil disajikan oleh Laravel melalui `http://127.0.0.1:8000/storage/bounty-images/...` dengan HTTP 200; URL ngrok juga mengembalikan HTTP 200.
- [x] `clipsquad.test` mengembalikan HTTP 404 untuk file gambar. Pemeriksaan Apache menunjukkan hanya VirtualHost default Laragon dan DocumentRoot `C:/laragon/www`; tidak ada VirtualHost khusus Clipkeo yang terkonfirmasi. Apache tidak diubah; pengujian lokal dilanjutkan melalui Laravel development server pada port 8000.
- [x] Laravel dijalankan dengan `php artisan serve --host=0.0.0.0 --port=8000`; `netstat` menunjukkan `0.0.0.0:8000` berstatus LISTENING.
- [x] Kegagalan akses awal dari HP disebabkan alamat lama `192.168.1.102` tidak lagi sesuai. `ipconfig` menunjukkan adapter Ethernet laptop menggunakan `192.168.18.3`; setelah HP dan laptop berada pada jaringan yang dapat saling menjangkau dan URL memakai IP terbaru, gambar berhasil dibuka dari Android.
- [x] Flutter `lib/config.dart` diperbarui: IP dev saat ini `192.168.18.3`; `fixImageUrl()` menangani host lokal (`localhost`, `127.0.0.1`, `clipsquad.test`, dan IP lama/aktif), path relatif `storage/...`, serta mempertahankan URL eksternal seperti Cloudinary.
- [x] Flutter `lib/screens/job_detail_screen.dart` diperbaiki agar `image_path` diteruskan sebagai path mentah ke helper `fixImageUrl()`, bukan dibentuk dengan `AppConfig.baseUrl` yang sudah mengandung `/api` (yang dapat menghasilkan `/api/storage/...`). Fallback `image_url`/`thumbnail_url` tetap dipertahankan.
- [x] `dart format` dijalankan pada kedua file. `flutter analyze` dilaporkan tidak memiliki error atau warning; terdapat 224 temuan kategori info.
- [x] APK debug berhasil dipasang ke HP melalui ADB Wireless Debugging. Saat ADB mendeteksi lebih dari satu perangkat, instalasi diarahkan dengan serial perangkat yang dipilih (`adb -s ...`), tanpa USB.
- [x] Pengguna mengonfirmasi seluruh gambar bounty/campaign sudah tampil pada website dan aplikasi Android.
- [x] Perubahan Flutter di-commit dan berhasil di-push ke `fix/security-authentication`: `7d31dd4` — `Fix campaign image URLs on Android`.

### C. Batasan lokal dan pekerjaan lanjutan
- [!] `192.168.18.3` adalah IP LAN laptop pada jaringan saat pengujian, bukan alamat produksi dan dapat berubah ketika jaringan berganti. Jangan gunakan nilai hard-coded ini untuk rilis publik.
- [ ] Pindahkan konfigurasi host/port API dan storage ke konfigurasi build/environment yang terpisah untuk development, staging, dan production (misalnya `--dart-define` atau flavor); uji ulang Google Sign-In dan seluruh API setelah perubahan konfigurasi.
- [ ] Uji upload campaign baru oleh Publisher dari awal sampai gambar tampil pada website dan Android; pengujian yang sudah dikonfirmasi saat ini membuktikan gambar bounty tampil pada kedua platform.
- [ ] Tambahkan/selesaikan server-side authorization Publisher-only pada endpoint deposit dan regression tests Publisher boleh, Clipper 403; temuan pada bagian 14/riwayat sebelumnya masih berlaku.
- [ ] Lanjutkan skenario withdrawal gagal Xendit setelah saldo Clipper diperoleh melalui Publisher → campaign → submission → approval reward. Jangan deposit memakai akun Clipper atau mengubah saldo/ledger manual.
- [ ] Tindak lanjuti bug Flutter `BOTTOM OVERFLOWED BY 7.0 PIXELS` dan pemeriksaan URL aksi notifikasi yang telah dicatat pada bagian sebelumnya.
- [ ] Audit `apiBaseUrl` lama (`$baseUrl/clipsquad/public/api`) secara terpisah terhadap route API aktif sebelum mengubahnya; jangan mencampurkannya dengan perbaikan gambar yang sudah lulus uji.

Kesimpulan: notifikasi in-app deposit Publisher untuk Admin website dan tampilan gambar campaign pada website serta Android telah berhasil dikonfirmasi. Commit terbaru branch kerja adalah `7d31dd4`; branch `main` tidak diubah.


---

## 16. Roadmap Baru — Connected Social Accounts & Automated Submission Validation (2026-11-28)

### A. Keputusan produk
Pengguna menyetujui arah pengembangan agar akun media sosial Clipper dapat dihubungkan langsung ke Clipkeo, sehingga pemilihan konten, pemeriksaan kepemilikan, dan pembacaan metrik yang diizinkan platform dapat dilakukan secara lebih terintegrasi. Tujuannya mengurangi ketergantungan pada input URL dan pemeriksaan manual, bukan menghapus kontrol moderasi yang masih diperlukan.

Pengamatan pengguna terhadap platform sejenis seperti TryBuzzer dan TernakKlip menjadi pemicu eksplorasi. Rincian teknis atau cakupan akses API kompetitor tidak dianggap terverifikasi dan tidak boleh dijadikan asumsi implementasi.

### B. Target pengalaman Clipper
1. Clipper membuka menu akun sosial pada aplikasi Android.
2. Clipper memilih platform dan diarahkan ke proses otorisasi resmi milik platform.
3. Setelah consent berhasil, Clipkeo menampilkan identitas akun yang terhubung dan status verifikasinya.
4. Jika API resmi mengizinkan, Clipper dapat memilih konten dari akun tersebut tanpa menempelkan URL secara manual.
5. Backend memeriksa kepemilikan konten dan persyaratan campaign.
6. Backend mengambil metrik yang diizinkan, menyimpan snapshot bertanggal, dan memperbarui status validasi.
7. Jika akses API tidak tersedia atau gagal, pengguna tetap dapat memakai jalur submission manual yang sudah ada dan kasusnya dapat masuk pemeriksaan manual.

### C. Batas arsitektur dan keamanan
- Integrasi harus menggunakan OAuth dan API resmi tiap platform, dengan permission paling minimum dan consent yang jelas.
- Password media sosial tidak boleh diminta atau disimpan oleh Clipkeo.
- OAuth state/CSRF protection wajib; gunakan PKCE bila didukung provider; redirect URI harus dibatasi dan divalidasi.
- Access token dan refresh token (jika digunakan) hanya disimpan di backend, dienkripsi saat tersimpan, tidak dikirim ke Flutter setelah proses callback, dan tidak boleh muncul pada log, analytics, atau crash report.
- Sediakan token refresh, expiry handling, disconnect, revoke, dan penghapusan data koneksi sesuai kebijakan privasi.
- Jangan menggunakan scraping, private API, endpoint tidak terdokumentasi, atau automasi login yang mengumpulkan password.
- API platform berbeda dalam permission, jenis akun, kuota, metrik, dan kebijakan. Jangan menjanjikan fitur pemilihan video atau views otomatis sebelum proof-of-concept dan persetujuan API membuktikan aksesnya.
- Metrik views dapat tertunda, dibatasi, atau berubah. Simpan snapshot beserta waktu pengambilan dan asal data; jangan menimpa riwayat sebelumnya tanpa audit.
- Validasi otomatis tidak boleh langsung memicu pembayaran hadiah tanpa aturan anti-fraud, idempotency, dan approval policy yang telah disepakati.

### D. Strategi platform dan urutan implementasi
1. **Discovery/audit:** petakan implementasi linked social account yang sudah ada di branch, termasuk model, migration, route, controller, UI, dan cara verifikasinya.
2. **API feasibility:** buat matriks TikTok, Instagram, dan YouTube berdasarkan dokumentasi resmi dan akses yang benar-benar disetujui. TikTok adalah kandidat pilot pertama, bukan komitmen bahwa semua endpoint/metrik pasti tersedia.
3. **Pilot account connection:** implementasikan OAuth untuk satu platform dengan consent, token encryption, expiry, refresh, disconnect, dan test keamanan.
4. **Content selection & ownership:** jika API mengizinkan, tampilkan daftar video dan verifikasi bahwa video berasal dari akun terhubung.
5. **Automated validation:** cek campaign, waktu publikasi, kepemilikan, aturan konten, status publik, dan duplikasi; simpan hasil serta alasan penolakan.
6. **Metric synchronization:** sinkronkan hanya metrik yang tersedia secara resmi, melalui queue dan rate-limit handling; simpan snapshot historis.
7. **Additional providers:** perluas ke Instagram dan YouTube setelah provider pertama stabil dan manfaat/biaya operasional terukur.

### E. Rancangan domain (proposal, belum menjadi skema final)
- Social account connection: user pemilik, provider/platform, provider account ID, handle/display name, granted scopes, status koneksi, verified_at, token expiry, last_synced_at, dan metadata non-rahasia.
- Credential storage: access/refresh token terenkripsi di server; secret tidak tersedia untuk client.
- Provider adapter: interface seragam untuk OAuth exchange, account profile, content listing, content detail, metrics, refresh/revoke jika provider mendukung.
- Submission validation record: provider account ID, content ID/permalink, validation status, rule results, checked_at, dan alasan gagal.
- Metric snapshot: submission/content ID, metrik yang tersedia, source/provider, captured_at, dan version/response metadata yang aman.
- Sync job/log: status, attempt, rate-limit/retry, error category tanpa credential, dan waktu sinkronisasi.
- Nama tabel, kolom, relasi, dan strategi migrasi baru ditentukan setelah audit skema linked account yang sudah ada. Jangan membuat tabel baru secara spekulatif.

### F. Pembagian pengalaman per peran
- **Clipper / Android:** menghubungkan akun, melihat status koneksi, memilih video (jika didukung), mengirim submission, melihat hasil validasi dan metrik.
- **Publisher / website:** tetap membuat campaign, mengatur brief/syarat, meninjau submission dan hasil; tidak perlu login ke akun sosial Clipper.
- **Admin / website:** melihat bukti validasi, status sinkronisasi, alasan kegagalan, riwayat perubahan, serta melakukan manual review/override dengan audit trail. Aplikasi Android tetap khusus Clipper.

### G. Acceptance criteria
- Akun terhubung hanya setelah otorisasi resmi dan consent pengguna.
- Identitas akun yang disimpan cocok dengan identitas yang dikembalikan provider.
- Pengguna dapat melihat, menyambungkan ulang, dan memutuskan koneksi.
- Tidak ada password media sosial yang diterima/disimpan.
- Token dienkripsi, dibatasi scope-nya, dan tidak bocor ke client/log.
- Video hanya lolos ownership validation jika provider memberi bukti yang memadai.
- Konten duplikat dan submission di luar aturan campaign dapat dideteksi dengan hasil yang dapat diaudit.
- Data metrik menyertakan waktu pengambilan dan sumber; kegagalan API tidak dianggap sebagai nol views.
- Jalur manual tetap tersedia untuk platform/akun yang tidak didukung atau saat API bermasalah.
- Tidak ada pembayaran otomatis baru sebelum aturan reward dan anti-fraud disetujui serta diuji.
- Test backend, Flutter, keamanan OAuth, rate-limit, token expiry/revoke, dan skenario API outage lulus.

### H. Status dan next action
- [x] Pengguna menyetujui arah produk Connected Social Accounts & Automated Submission Validation.
- [x] Platform sasaran awal ditetapkan sebagai TikTok, Instagram, dan YouTube.
- [x] TikTok disepakati sebagai kandidat pilot pertama, dengan syarat kelayakan API resmi.
- [x] Audit awal implementasi linked social account existing; halaman saat ini menambah username manual, bukan OAuth/API connection. Detail audit di bagian 17.
- [x] Buat provider/API capability matrix awal dari dokumentasi resmi TikTok, Meta, dan Google. Persetujuan aplikasi dan uji akses developer tetap belum dilakukan.
- [ ] Buat proof-of-concept OAuth satu platform tanpa mengubah alur submission produksi.
- [ ] Tetapkan schema dan endpoint setelah hasil audit; pertahankan fallback submission manual.
- [ ] Implementasikan pilot, automated tests, dan uji end-to-end pada perangkat Android Clipper.
- [ ] Perbarui roadmap dan handoff pada setiap keputusan API, approval provider, perubahan schema, dan hasil test.

**Status keseluruhan:** disetujui sebagai arah pengembangan dan masuk backlog Tahap 5. Belum ada implementasi social OAuth/API yang dibuat dalam pembaruan dokumentasi ini.

---

## 17. Hasil Audit Awal dan Kelayakan API Platform — 2026-11-28

### A. Temuan kode existing pada branch fix/security-authentication
Audit dilakukan terhadap source branch yang menjadi acuan; ini adalah pembacaan kode, bukan hasil pengujian runtime.

- Model App\Models\LinkedAccount dan relasi User::linkedAccounts() sudah tersedia.
- Tabel linked_accounts dibuat di migration monolitik 2026_01_12_094226_create_clipsquad_full_schema.php. Kolom yang tersedia saat ini: user_id, provider_name, username, provider_id nullable, profile_url nullable, verified_at nullable, dan timestamps.
- LinkedAccountController::store() saat ini menerima provider_name dan username dari form website, memeriksa benturan username, lalu menyimpan akun. Controller secara eksplisit belum mengisi provider_id dan verified_at; ini belum merupakan verifikasi kepemilikan oleh provider.
- Website memiliki route index/store/delete untuk linked accounts. Flutter hanya memanggil GET /my-social-accounts untuk menampilkan akun yang telah didaftarkan; belum terlihat endpoint Flutter untuk memulai OAuth, menambah akun, atau memutuskan koneksi.
- SubmissionFormScreen masih mengirim linked_account_id, video_link, current_views, caption_content, dan analytics_file secara manual.
- Endpoint Android POST /api/campaigns/{id}/submit berada sebagai closure di routes/api.php. Kode tersebut memeriksa bahwa linked account milik user yang login, mengekstrak ID video, mencocokkan platform campaign, dan memeriksa duplikasi video ID. Pemeriksaan itu belum membuktikan kepemilikan video melalui API media sosial.
- Jalur submission website memakai SubmissionController::store() melalui route web. Jalur API Android dan jalur web perlu disatukan pada service/domain validation yang sama sebelum aturan otomatis ditambahkan, agar hasil validasi tidak berbeda antarplatform.
- laravel/socialite dan google/apiclient sudah menjadi dependency. Route Socialite yang ditemukan pada audit awal adalah untuk Google sign-in aplikasi, bukan bukti integrasi OAuth akun TikTok/Instagram/YouTube. Jangan menggunakan callback Google login untuk proses linking akun sosial.

### B. Matriks kelayakan awal berdasarkan dokumentasi resmi
1. **TikTok — kandidat pilot pertama**
   - TikTok Login Kit memakai OAuth 2.0. TikTok Display API memerlukan akses/approval untuk Login Kit dan TikTok API serta scope user.info.basic dan video.list.
   - /v2/video/list/ dapat menampilkan video publik terbaru dari akun yang telah memberi izin.
   - /v2/video/query/ dapat memeriksa apakah video ID yang dikirim memang milik akun TikTok yang mengotorisasi aplikasi.
   - Video Object mendokumentasikan field view_count, like_count, comment_count, share_count, create_time, dan share_url.
   - Kesimpulan: paling sesuai untuk proof-of-concept pemilihan video + verifikasi ownership + snapshot views, dengan syarat app, product, dan scopes disetujui TikTok.
   - Referensi resmi: https://developers.tiktok.com/docs/en/login-kit-overview ; https://developers.tiktok.com/docs/en/display-api-get-started ; https://developers.tiktok.com/docs/en/tiktok-api-v2-video-query ; https://developers.tiktok.com/docs/en/tiktok-api-v2-video-object

2. **YouTube — kandidat tahap berikutnya**
   - OAuth diperlukan untuk mengidentifikasi channel milik pengguna (channels.list dengan mine=true) dan mengakses data privat yang diizinkan.
   - Video upload channel dapat ditemukan melalui uploads playlist dan playlistItems.list.
   - YouTube Analytics API menggunakan OAuth scope yt-analytics.readonly untuk laporan aktivitas seperti views; akses harus sesuai otorisasi channel yang bersangkutan.
   - Referensi resmi: https://developers.google.com/youtube/data/guides/authentication ; https://developers.google.com/youtube/data/docs/v3/guides/implementation/videos ; https://developers.google.com/youtube/analytics/reference/reports/query

3. **Instagram — perlu batasan produk yang jelas**
   - Instagram API hanya menyediakan data media yang dimiliki akun Instagram profesional; media dari akun personal tidak didukung oleh endpoint yang diperiksa.
   - Instagram Login menggunakan permission instagram_business_basic; akses insight dan field metrik memiliki permission serta batasan tersendiri. Field views tertentu tidak tersedia secara seragam pada semua jenis login/endpoint.
   - Kesimpulan: jangan menjanjikan koneksi untuk semua akun Instagram. Untuk pilot/rollout, akun personal harus tetap memiliki fallback manual sampai kelayakan akses resmi terbukti.
   - Referensi resmi: https://developers.facebook.com/docs/instagram-platform/reference/instagram-media/ ; https://developers.facebook.com/docs/insights/references/

### C. Rekomendasi urutan implementasi yang diperbarui
1. **Persiapan akses developer TikTok:** pastikan pemilik proyek memiliki akun TikTok for Developers, dapat membuat aplikasi, menambahkan Login Kit dan Display API, mengatur redirect URI, serta mengajukan scope yang diperlukan. Status approval belum diketahui.
2. **Proof-of-concept backend:** OAuth state/CSRF protection, pertukaran authorization code di server, penyimpanan token terenkripsi, token expiry/refresh, dan disconnect/revoke. Jangan menaruh client secret atau token di Flutter.
3. **Account linking UI Flutter:** tampilkan tombol Connect TikTok, identitas provider yang dikonfirmasi API, status connected/expired/revoked, last sync, dan disconnect.
4. **Video picker:** panggil API resmi untuk daftar video akun yang sudah terhubung, lalu simpan provider video ID dan metadata minimum.
5. **Submission validation service:** satukan jalur web dan API Android; validasi video ownership melalui endpoint provider, platform campaign, tanggal, syarat caption/hashtag/mention jika tersedia, dan duplikasi.
6. **Metric snapshots:** simpan views dan metrik lain beserta source, captured_at, dan status sinkronisasi. Jangan menganggap API error atau field yang tidak tersedia sebagai nol views.
7. **Pilot terkontrol:** gunakan akun developer/test dan campaign test; bandingkan hasil otomatis dengan bukti manual sebelum mengaktifkan validasi otomatis untuk pengguna umum.

### D. Pekerjaan yang sudah dan belum dilakukan
- [x] Audit awal model, controller, migration, route, tampilan linked accounts, dan form submission Android.
- [x] Identifikasi dua jalur submission (API Android dan web) yang harus menggunakan aturan validasi bersama.
- [x] Riset awal kemampuan API resmi ketiga platform.
- [x] Konfirmasi status akses developer: pemilik proyek belum memiliki akun TikTok for Developers dan belum membuat aplikasi.
- [ ] Daftarkan akun TikTok for Developers melalui https://developers.tiktok.com/signup.
- [ ] Tentukan jalur kepemilikan app: organisasi dengan nama lengkap entitas bisnis yang benar-benar ada, atau akun developer individual bila belum ada entitas bisnis. Jangan membuat organisasi bernama Clipkeo hanya sebagai nama merek tanpa memastikan nama legal/entitasnya.
- [ ] Buat diagram alur OAuth serta kontrak API internal.
- [ ] Implementasikan OAuth pilot; belum ada perubahan kode fitur dalam audit ini.
- [ ] Uji API dengan akun developer/test dan bukti respons yang aman (tanpa token).
- [ ] Setelah pilot terbukti, finalisasi schema migration dan provider adapter.

**Status:** audit awal selesai. Belum ada OAuth, penyimpanan token, video picker, atau sinkronisasi metrik yang diimplementasikan. Manual username linking dan manual submission tetap menjadi perilaku existing sampai pilot teruji.


---

## 18. Status Onboarding TikTok Developer — 2026-11-28

Pemilik proyek telah mengonfirmasi:
- Akun TikTok for Developers: belum tersedia.
- Aplikasi TikTok Developer untuk Clipkeo: belum dibuat.

Langkah berikutnya:
1. Daftar akun developer menggunakan email aktif di https://developers.tiktok.com/signup.
2. Selesaikan verifikasi email dan persetujuan Developer Terms.
3. Masuk ke Developer Portal.
4. Tentukan pemilik aplikasi. Jika ada badan/usaha terdaftar, gunakan nama lengkap entitas persis seperti dokumen resminya untuk organisasi; jika belum ada entitas bisnis, pertimbangkan registrasi app melalui akun developer individual (organisasi direkomendasikan tetapi tidak wajib).
5. Sebelum menekan Connect an app, siapkan nama/deskripsi aplikasi, ikon, situs resmi, Terms of Service URL, Privacy Policy URL, platform target, dan redirect URI HTTPS.
6. Setelah aplikasi terdaftar, tambahkan Login Kit dan TikTok API/Display API, kemudian periksa scopes serta status approval. Jangan menganggap akses API sudah aktif hanya karena akun atau app berhasil dibuat.

Belum ada akun developer, app, client key, client secret, OAuth callback, atau kode integrasi yang dibuat. Jangan meminta atau menyimpan secret melalui chat. Tahap implementasi tetap menunggu developer account dan konfigurasi produk/API yang disetujui.


### E. Preflight aplikasi dari audit source code (2026-11-28)
Pemeriksaan tambahan pada branch menunjukkan registrasi platform belum siap:
- Android Gradle applicationId dan namespace masih com.example.clipkeo_mobile; ini tampak sebagai placeholder, bukan identitas package produksi yang telah ditetapkan.
- Build type release masih memakai signingConfigs.getByName("debug"). Signing release final belum dikonfigurasi.
- .env.example masih memakai APP_URL=http://localhost; domain publik/HTTPS belum dapat dikonfirmasi dari konfigurasi ini.
- View Privacy Policy tersedia di resources/views/pages/privacy.blade.php, tetapi URL publiknya belum dapat diverifikasi dan isinya perlu ditinjau untuk menjelaskan pemrosesan data TikTok/OAuth.
- Tidak ditemukan halaman Terms of Service khusus dalam daftar source path yang diaudit.
- Android app listing / Play Store URL belum dikonfirmasi.

Tindak lanjut sebelum app registration:
1. Tetapkan domain produksi HTTPS untuk Clipkeo.
2. Siapkan Terms of Service dan perbarui Privacy Policy khusus data akun sosial, OAuth, token, metrik, retensi, penghapusan/disconnect, serta kontak privasi.
3. Tetapkan applicationId produksi yang unik dan permanen.
4. Siapkan release signing key yang aman; jangan memakai debug key untuk produksi.
5. Pastikan status distribusi Android (sudah di Play Store atau belum) dan detail yang dapat diberikan ke TikTok.
6. Buat redirect URI HTTPS setelah domain dan route callback backend disepakati.

Jangan mendaftarkan konfigurasi Android produksi menggunakan com.example.clipkeo_mobile atau debug signing. Jangan mengisi website URL dengan localhost.


### F. Klarifikasi penting nama organisasi TikTok (2026-11-29)
Dokumentasi resmi TikTok menyatakan nama organisasi ditampilkan kepada pengguna TikTok, harus merepresentasikan nama lengkap entitas korporat/bisnis, dan tidak dapat diubah setelah dibuat. Karena itu, Clipkeo hanya boleh dipakai sebagai nama organisasi jika memang nama lengkap entitas bisnis pemilik yang sah dan konsisten dengan dokumen yang diperlukan. Jangan memakai Clipkeo Digital, Clipkeo Technologies, PT Clipkeo, atau nama legal lain sebagai tebakan.

Jika Clipkeo saat ini hanya nama produk/proyek dan belum ada entitas bisnis terdaftar, jangan membuat organisasi dulu. Dokumentasi Register Your App menyatakan organisasi direkomendasikan tetapi tidak wajib dan app dapat didaftarkan di bawah akun developer individual. Evaluasi jalur individual terlebih dahulu, lalu ikuti persyaratan review produk/API yang berlaku.

Referensi resmi: https://developers.tiktok.com/docs/en/preparation-stage ; https://developers.tiktok.com/docs/en/working-with-organizations ; https://developers.tiktok.com/docs/en/getting-started-create-an-app .


### G. Konfirmasi badan usaha pemilik Clipkeo — 2026-11-29

Pemilik proyek mengonfirmasi bahwa Clipkeo berada di bawah badan usaha terdaftar bernama **PT. Clipkeo Global Media**.

Keputusan onboarding TikTok:
- Nama organisasi yang akan digunakan: **PT. Clipkeo Global Media**, dengan ejaan/punctuation yang sama persis seperti nama badan usaha pada dokumen legal resmi (akta/AHU dan NIB). Jika penulisan resmi berbeda dari teks yang dikonfirmasi di chat, ikuti dokumen legal.
- Nama aplikasi/brand tetap **Clipkeo**.
- App owner pada TikTok Developer Portal harus organisasi PT. Clipkeo Global Media, bukan akun developer personal, karena perusahaan adalah pemilik platform. TikTok merekomendasikan organisasi untuk aplikasi yang dimiliki/dikelola tim; app dapat dipilih atas nama organisasi saat registrasi.
- Gunakan alamat email perusahaan yang dikelola dan dapat dipulihkan oleh perusahaan untuk akun developer, bila tersedia. Jangan berbagi password akun developer; undang anggota sebagai Admin/Member sesuai kebutuhan.

Sumber resmi: https://developers.tiktok.com/docs/en/getting-started-create-an-app ; https://developers.tiktok.com/docs/en/working-with-organizations . TikTok menyatakan nama organisasi mewakili nama lengkap entitas bisnis dan ditampilkan kepada pengguna; pada panduan organisasi terkait, nama tidak dapat diubah setelah dibuat. Pastikan nama tepat sebelum menekan Create.

Persiapan data perusahaan:
1. Nama legal lengkap sesuai dokumen.
2. Email resmi perusahaan untuk pengelolaan akun developer.
3. Alamat dan negara registrasi perusahaan (Indonesia).
4. Dokumen legal perusahaan yang tersedia (mis. akta/AHU dan NIB) untuk kebutuhan verifikasi jika diminta.
5. Identitas serta bukti kewenangan perwakilan perusahaan bila proses business verification diminta.
6. Website resmi HTTPS dan halaman Privacy Policy serta Terms of Service yang dapat diakses publik.

Status: nama badan usaha sudah dikonfirmasi oleh pemilik. Akun TikTok for Developers, organisasi, aplikasi, dan approval produk/scope masih belum dibuat/diperoleh.


### H. Keputusan penundaan onboarding TikTok Developer — 2026-11-29

Pemilik proyek memutuskan untuk menunda pendaftaran akun TikTok for Developers, pembuatan organisasi, registrasi aplikasi, dan implementasi OAuth sampai dokumen perusahaan PT. Clipkeo Global Media siap.

Status:
- [x] Nama badan usaha pemilik Clipkeo dikonfirmasi: PT. Clipkeo Global Media.
- [x] Keputusan: proses developer onboarding ditunda sementara.
- [ ] Pemilik menyiapkan dokumen legal perusahaan (akta/AHU, NIB, alamat resmi).
- [ ] Pemilik menyiapkan email resmi perusahaan dan penetapan pengelola yang berwenang.
- [ ] Tim menyiapkan/meninjau domain HTTPS, Privacy Policy, dan Terms of Service sebelum registrasi aplikasi.
- [ ] Setelah dokumen siap, lanjutkan onboarding organisasi/app di TikTok Developer Portal dan periksa kelayakan Login Kit + Display API.

Selama penundaan:
- Jangan membuat akun/organisasi/app developer atau mengirim aplikasi untuk review.
- Jangan meminta atau menyimpan kredensial perusahaan di chat.
- Jangan mulai implementasi OAuth atau migration token.
- Jangan mengubah submission manual yang sedang berjalan.
- Pengembangan Clipkeo lainnya dapat berlanjut terpisah; penundaan ini hanya untuk integrasi akun sosial/TikTok.

**Resume trigger:** pemilik proyek menyatakan dokumen perusahaan telah siap dan ingin melanjutkan onboarding.


---

## 19. Prioritas Baru — UI/UX Refresh Aplikasi Android Clipper (2026-11-29)

Pemilik proyek memutuskan memprioritaskan perapian UI/UX aplikasi Android Clipkeo sebelum melanjutkan onboarding TikTok Developer dan integrasi OAuth. Aplikasi Android hanya untuk pengguna Clipper; seluruh akses Admin/Publisher tetap melalui website.

### A. Tujuan
Membuat aplikasi terasa konsisten, modern, mudah dipahami, dan berorientasi pada tindakan utama Clipper: menemukan campaign, memahami brief, mengirim submission, memantau status/views, dan menarik penghasilan.

### B. Audit source code awal
Audit statis pada branch \`fix/security-authentication\` menemukan:
- \`main_screen.dart\` menggunakan bottom navigation hitam dengan aksen lime dan floating search FAB di tengah; menu utama menampilkan Beranda, Dompet, Submissions, dan Profil.
- \`dashboard_screen.dart\` memakai background abu-abu/putih dan beberapa aksen warna, sementara sejumlah screen lain menggunakan dark surfaces.
- \`wallet_screen.dart\` memakai kartu saldo gelap/neon lime di dalam pola scaffold tersendiri.
- \`mission_screen.dart\` memakai tab gelap kapsul dengan indikator neon lime.
- \`search_campaign_screen.dart\` memiliki pencarian/filter kategori, tetapi perlu ditinjau kembali kepadatan informasi dan hierarki kartu campaign.
- \`submission_form_screen.dart\` masih memakai pola form Dark Elite dan meminta input link, views, caption, akun sosial, serta file analytics.
- Secara keseluruhan, ada campuran gaya light, dark, gradient, dan neon accent yang belum sepenuhnya menjadi satu design system.
Audit ini adalah pembacaan source, belum pengujian visual seluruh layar pada perangkat.

### C. Pembelajaran kompetitor dari materi publik
- TryBuzzer menonjolkan informasi rate, minimum views, budget tersisa, filter campaign, daftar video dari akun terhubung, status submission, dan alasan penolakan yang jelas. Referensi: https://www.trybuzzer.com/cara-kerja
- TernakKlip menekankan alur creator end-to-end, onboarding terpandu, dashboard, akun sosial, notifikasi yang menuju layar relevan, dan navigasi konsisten. Referensi: https://ternakklip.com/id/get-started ; https://ternakklip.com/id/changelog
- Clipkeo perlu mengadopsi prinsip UX yang terbukti berguna, bukan menyalin identitas visual atau seluruh kebijakan produk kompetitor.

### D. Arah desain yang disarankan
- Tetapkan satu design system: warna dasar, warna aksen, typography, spacing, radius, elevation, iconography, button/input/card variants, empty/loading/error states.
- Pertahankan pengenalan brand Clipkeo (charcoal/black dan lime dapat dipertahankan sebagai aksen), tetapi jangan memakai neon untuk semua komponen; gunakan kontras dan warna status secara semantik.
- Pilih light/dark mode secara konsisten; keputusan final dibuat setelah review screenshot aplikasi berjalan dan preferensi pemilik.
- Gunakan komponen reusable dan responsive layout; kurangi variasi style per screen.
- Prioritaskan keterbacaan, accessibility, loading/error feedback, dan satu aksi utama yang jelas per layar.

### E. Urutan kerja
1. Audit UI berjalan: screenshot dan alur Dashboard, Campaign list, Campaign detail, Submission, Wallet, Profile, Notification, dan navigation.
2. Susun design direction dan design tokens; sepakati referensi visual sebelum coding.
3. Redesign navigasi utama dan Dashboard.
4. Redesign Campaign Marketplace dan Campaign Detail.
5. Redesign Submission flow dan status tracking, tanpa mengubah aturan bisnis/backend.
6. Redesign Wallet, withdrawal, notifications, dan profile.
7. Regression test seluruh fungsi: API, auth, FCM, image URLs, submission upload, wallet, dan navigation pada perangkat Android.

### F. Acceptance criteria
- Tampilan konsisten di seluruh layar utama; tidak ada campuran gaya yang terasa tidak disengaja.
- Clipper dapat menemukan campaign dan memahami reward, syarat, platform, deadline/budget yang tersedia dengan cepat.
- Status submission dan alasan penolakan mudah ditemukan.
- Alur submission tidak kehilangan field, validasi, atau file analytics yang diwajibkan.
- Wallet, saldo, riwayat transaksi, dan withdrawal tetap akurat.
- Notifikasi membuka konteks yang benar.
- Tidak ada perubahan akses admin ke Android; admin tetap website.
- Seluruh perubahan dibuat pada branch \`fix/security-authentication\` dan diuji sebelum commit/push.

### G. Batasan scope
- UI/UX refresh didahulukan; TikTok Developer onboarding/OAuth tetap ditunda menunggu dokumen PT. Clipkeo Global Media.
- Jangan menambah API OAuth, token schema, atau provider video picker dalam pekerjaan UI refresh.
- Jangan mengubah backend/business logic kecuali ditemukan bug yang harus dipisahkan dan disetujui.
- Jangan menyalin logo, warna, aset, atau layar kompetitor secara persis.
- Belum ada perubahan kode UI yang dilakukan pada audit awal ini; implementasi dimulai setelah design direction disepakati dan screenshot/current device review dilakukan.


---

## 20. Approved Campaign Marketplace UI Specification v1 — 2026-11-30

Pemilik proyek menyetujui arah desain halaman Campaign Android:
- Benchmark gabungan TryBuzzer (hierarki informasi dan alur yang jelas) + TernakKlip (visual modern/premium).
- Identitas Clipkeo tetap charcoal/black dengan lime #C8FF00.
- Layout hybrid: satu hero “Campaign Terbaru” + grid dua kolom.
- Visual dark premium dengan glass effect secukupnya.
- CTA kartu “Lihat Detail”; aksi “Ambil Misi” tetap berada di halaman detail.
- Navigasi bawah floating pill.
- Aplikasi Android tetap khusus Clipper; Admin/Publisher hanya website.

Spesifikasi implementasi lengkap berada di **docs/CAMPAIGN_MARKETPLACE_UI_SPEC.md**.

### Temuan source/data penting sebelum coding
- SearchCampaignScreen saat ini memakai AppBackgroundScaffold abu/silver, search bar putih, category chips, dan list satu kolom.
- MainScreen saat ini memakai BottomAppBar hitam dan FAB pencarian di tengah; belum berupa floating pill.
- API BountyController index mengurutkan campaign aktif terbaru lebih dulu dan paginate 10; record memiliki title, category, image_url, reward_amount, remaining_budget, platform, distribution_strategy, min_views, company_name, deadline_at, rules, dan rate_per_view.
- **reward_amount adalah total maksimum budget campaign, bukan reward per video.** CPM memakai rate_per_view; performance_tiered memakai rules.tiers dengan target_views dan reward. UI tidak boleh menyamakan total budget dengan payout per video.
- API index mendukung pencarian judul/deskripsi; jangan menjanjikan pencarian brand sebelum backend diperluas.
- routes/api.php memiliki lebih dari satu deklarasi GET /campaigns. Verifikasi route aktif dengan php artisan route:list --path=campaigns dan response JSON sebelum implementasi.
- Dependencies CachedNetworkImage, shimmer, glassmorphism, ScreenUtil dan Poppins sudah ada di pubspec.yaml.

### Urutan implementasi
1. Verifikasi branch/working tree lokal, route aktif, dan response JSON.
2. Implementasikan design tokens, SearchCampaignScreen, hero terbaru, grid dua kolom, dan reward summary akurat.
3. Implementasikan floating navigation di MainScreen dengan mempertahankan index/destination.
4. Lengkapi loading, empty, error, refresh, image fallback, dan pagination dari meta jika diaktifkan.
5. Jalankan dart format, flutter analyze, test, build APK, dan smoke test perangkat Android melalui wireless ADB.
6. Review screenshot dengan pemilik sebelum commit.

**Status:** keputusan dan spesifikasi disetujui; dokumen spec telah dibuat. Implementasi Flutter belum dimulai. Tidak ada perubahan API, database, atau business logic. Lihat docs/CAMPAIGN_MARKETPLACE_UI_SPEC.md untuk acceptance criteria dan guardrails.


---

## 21. Dedicated UI/UX Branch Strategy — 2026-11-30

Pemilik proyek menyetujui branch khusus untuk seluruh pekerjaan UI/UX aplikasi Android Clipkeo.

- **Dedicated branch:** \`feat/android-ui-ux-refresh\`
- **Base branch:** \`fix/security-authentication\` pada commit \`47a5ed90ff07e793c574fdcbf37c6d1f9202d1fc\`
- **Scope:** Flutter Android app untuk Clipper saja.
- **Website, Admin, dan Publisher:** tidak termasuk scope branch ini.
- **Workflow:** implementasi, review, dan pengujian dilakukan di branch UI/UX; setelah disetujui, buat Pull Request menuju \`fix/security-authentication\`. Jangan merge langsung ke \`main\` tanpa persetujuan pemilik.

Perubahan yang masuk ke branch ini mencakup Campaign Marketplace, floating navigation, Dashboard, Campaign Detail, Submission, Wallet, Profile, dan reusable visual components. Jangan memasukkan perubahan backend/business logic yang tidak diperlukan untuk UI.

Branch dibuat dari \`fix/security-authentication\` setelah spesifikasi Campaign Marketplace UI v1 dan pembaruan Roadmap/Handoff tersedia. Belum ada perubahan source code Flutter pada saat branch dibuat.


---

## 22. Campaign Marketplace v1 — Initial Flutter Implementation (2026-11-30)

- **Branch:** `feat/android-ui-ux-refresh`
- **Commit:** `be874bcf620e314f46f63f29fa3f0d51cab3e14b`
- **File changed:** `clipkeo app/lib/screens/search_campaign_screen.dart`
- Replaced the previous light, one-column campaign list with the approved dark premium/lime campaign marketplace.
- Added latest-campaign hero, remaining-campaign two-column grid, dynamic category chips, debounced search with stale-response protection, pull-to-refresh, API pagination using `meta`, loading skeleton, error/empty states, and cached campaign images.
- Reward display follows the inspected API contract: CPM uses `rate_per_view`; performance-tiered campaigns read `rules.tiers`; `reward_amount` is displayed as total budget and `remaining_budget` as remaining budget.
- Existing `JobDetailScreen` navigation is preserved. No backend, database, reward calculation, submission, authentication, FCM, wallet, or withdrawal logic was changed.
- Live API check returned one active campaign: `Campaign Uji Validasi`, Publisher Testing, TikTok, total budget Rp1.000.000, remaining budget Rp900.000, tier reward Rp50.000 for 1.000 views, deadline 27 Dec 2026. With one result, show only the hero and do not duplicate it in the grid.
- **Pending local validation:** dart format, targeted flutter analyze, APK build, and wireless ADB visual/interaction test.
- **Not yet implemented:** floating bottom navigation redesign in `MainScreen`.

The implementation is not considered complete until local analysis/build and device verification pass.


---

## 23. Floating Bottom Navigation — Overflow Fix (2026-11-30)

- **Branch:** `feat/android-ui-ux-refresh`
- **Commit:** `fad5e0dc2fa7f09e655b173d34e9033beade8423`
- **File:** `clipkeo app/lib/screens/main_screen.dart`
- Fixed the initial Android screenshot issue showing `BOTTOM OVERFLOWED BY 7.0 PIXELS` around the bottom navigation.
- Increased the bottom navigation container height from `75.h` to `84.h` to provide room for the BottomAppBar and labels.
- Made each navigation item column use `MainAxisSize.min`; slightly reduced icon/gap/label dimensions; constrained labels to one line with ellipsis and explicit text height.
- Kept the existing five destinations, center search FAB, page indices, tap handlers, balance refresh behavior, and page routing unchanged.
- **Pending local validation:** formatter, targeted analyzer, debug APK build, and physical-device check. Confirm labels are visible and no red overflow indicators remain.
- No API, database, authentication, FCM, wallet, withdrawal, submission, or reward logic changed.


---

## 24. Android UI/UX Refresh — Marketplace Home + Clipper Profile (2026-11-30)

- **Branch:** `feat/android-ui-ux-refresh`
- **Design reference mapping:**
  - Android **Beranda** follows the campaign marketplace pattern from TernakKlip.
  - Android **Profil** follows the creator-profile information hierarchy from TryBuzzer.
  - Keep Clipkeo's own dark visual system and neon-lime accent (`#C8FF00`); do not copy competitor branding.
- **Navigation decision:** keep the existing floating bottom navigation and its current destinations/positions: Beranda, Dompet, center Search FAB, Submissions, Profil. The center Search FAB remains in the middle.
- **Beranda implementation started:**
  - `DashboardScreen` now delegates to the shared `SearchCampaignScreen` in home mode.
  - Uses existing Laravel `GET /campaigns` and `GET /categories` data.
  - Adds a featured latest-campaign card, dynamic category chips, search field, platform filter sheet, sorting sheet, and grid/list display toggle.
  - Campaign cards continue to open the existing `JobDetailScreen`.
  - The regular Search tab remains available as a separate destination.
- **Profil implementation started:**
  - `ProfileScreen` now uses a dark creator-profile layout.
  - Shows identity/avatar, wallet balance, total submissions, reputation points, current level, level progress, saved social usernames, expandable personal information, recent submission activity, masked payout account, and logout.
  - Reuses existing `GET /user`, `GET /dashboard`, and `GET /my-active-missions` endpoints.
  - Existing avatar upload, profile edit, social username edit, payout edit, and logout flows are retained.
- **Data integrity constraints:**
  - A saved social username is not an OAuth verification. Do not show a verified badge until an actual platform verification integration exists.
  - Current APIs do not provide follower counts, membership date, cumulative earnings, pending balance, or a complete achievement catalogue; do not fabricate these values.
  - Categories are rendered from `GET /categories`; do not hardcode GMV/UGC until those categories exist in backend data.
  - The hero card currently highlights the newest campaign returned by the API; there is no dedicated featured-campaign flag yet.
  - Platform filtering and budget sorting currently operate on campaign records loaded in the app; confirm the expected behavior with paginated data during testing.
- **Backend scope:** no Laravel routes, database schema, authentication, FCM, wallet, submission, or reward logic changed for this UI pass.
- **Status:** implementation committed to the feature branch; Dart formatting, Flutter analysis, debug APK build, and OPPO wireless-ADB verification are still pending. Do not merge to `main` until these checks pass.


---

## 25. Brand Identity Android — Official Logo Rollout & Typography Review (2026-11-30)

### Current branch and verified code
- Android UI/UX branch: `feat/android-ui-ux-refresh`.
- Latest verified Android code commit at review time: `24bf59924538a5d0163ad6a81082fa6eeb42fb6f`.
- Backend/security integration target remains `fix/security-authentication`.
- Do not merge directly to `main`.

### Official Clipkeo logo rollout
- Official transparent logo mark is stored as `clipkeo app/assets/images/clipkeo_logo_mark.webp`.
- The asset is covered by the existing Flutter `assets/images/` declaration in `pubspec.yaml`.
- The logo was applied to Login, Welcome, Wallet, and the animated center Search FAB in commit `71eec168d86547f4f11048affc83036881a1b920`.
- Placeholder fallback was removed in commit `5b387424ef2ade7c5d800fdfeb10f4af3804c5c4`.
- Beranda header dummy bolt icon was replaced by the official mark in commit `39222edbb1dbb482554789041326736719ee87e9`.
- Profil header dummy bolt icon was replaced by the official mark in commit `24bf59924538a5d0163ad6a81082fa6eeb42fb6f`.
- Owner visually confirmed that the Beranda and Profil logos display successfully.
- Latest visual changes still require local formatter/analyzer/debug-build and device regression checks; do not mark those checks complete until their outputs are received.

### Typography audit — current implementation
Source inspection of the feature branch found:
- `clipkeo app/lib/main.dart` uses `GoogleFonts.poppinsTextTheme(...)` for the application theme.
- `clipkeo app/pubspec.yaml` includes the `google_fonts` dependency and local Poppins Regular, SemiBold, and Bold assets.
- `welcome_screen.dart` explicitly uses `GoogleFonts.poppins`.
- Most recently redesigned screens specify font sizes and weights while inheriting the application text theme for the font family.

Therefore, **Poppins is already the current baseline font**. No font-family change has been made.

### Candidate evaluation
Evaluate these families using identical interface samples:
1. **Poppins (current):** geometric, approachable, visually familiar, and already included in the project.
2. **Plus Jakarta Sans (initial recommendation):** modern and polished while retaining a friendly character suitable for a creator marketplace and wallet experience.
3. **Inter:** highly neutral and UI-oriented; a strong option for dense labels, transaction details, and numeric information.

Initial recommendation: test Plus Jakarta Sans against the current Poppins and Inter before making a final decision. This is a recommendation, not an approved design decision. Do not change the production theme until the owner selects a font.

### Next design task
Prepare a side-by-side typography comparison using the same copy and hierarchy:
- Beranda page title and supporting text.
- Wallet available balance and Rupiah amount.
- “Tarik Saldo” primary action.
- Withdrawal status and transaction date.
- Profile section headings and supporting labels.

After approval:
1. Adopt one primary family consistently unless the owner explicitly approves a pairing.
2. Configure required weights in the global theme and reusable text styles.
3. Prefer bundled local font assets for predictable offline rendering; do not rely on a first-run network download.
4. Check numeral clarity, Indonesian text rendering, weight availability, and layout wrapping on the target Android device.
5. Run formatter, analyzer, debug APK build, and visual regression tests.

### Scope guardrails
- Typography work is UI-only.
- Preserve logo placement, animated center navigation, page routing, and current screen behavior.
- Do not change API, database, authentication, FCM, reward, submission, wallet ledger, withdrawal fee, PIN, idempotency, or refund logic.
- Keep work on `feat/android-ui-ux-refresh`; do not merge to `main`.


---

## 26. Typography Preview — Side-by-Side Font Evaluation (2026-11-30)

### Purpose
Let the owner compare three font families on the actual Android device before changing Clipkeo's global typography. This is a temporary design evaluation screen, not a production font rollout.

### Implementation
- Screen: `clipkeo app/lib/screens/typography_preview_screen.dart`.
- Access: **Profile → Preview Tipografi (Sementara)**, placed above the Logout action.
- The screen shows three vertically stacked samples with identical copy and component hierarchy:
  - Poppins (current app font; locally declared in `pubspec.yaml`).
  - Plus Jakarta Sans (candidate).
  - Inter (candidate).
- Shared sample content: creator greeting, campaign supporting copy, available balance, Tarik Saldo CTA, withdrawal history title, date, status, and transaction amount.
- Cards can be tapped to highlight the font currently under consideration.
- The withdrawal CTA is rendered as a non-interactive visual sample, not an active transaction action.
- Selection is only a visual marker on the preview screen. It does not update `ThemeData`, `main.dart`, or any other screen.
- Design follows Clipkeo's charcoal/black and neon-lime identity.

### Technical note
- Poppins uses the existing bundled local font family.
- Plus Jakarta Sans and Inter are loaded through the existing `google_fonts` dependency and may need network access on first display before caching.
- Offline font loading and production asset bundling are not yet verified.

### Validation
The code has been committed, but formatter, analyzer, debug APK build, and physical-device visual tests remain pending until the user pulls and runs the branch locally. Verify the three font families load, labels and amounts fit the OPPO screen, and scrolling/navigation behave correctly.

### Decision gate
Owner reviews the preview on the physical phone and chooses one family. Until explicit approval:
- Keep Poppins as the current global font.
- Do not change the global theme or replace bundled assets.
- Do not refactor per-screen typography or introduce a mixed-font system.

### After font approval
1. Bundle the selected family and required weights locally.
2. Configure the global Flutter theme and shared text styles consistently.
3. Check all major screens: Login, Welcome, Beranda, Campaign, Submissions, Wallet, Withdrawal, Profile, and Notifications.
4. Run formatter, analyzer, debug build, and visual regression checks.
5. Remove the temporary preview entry/screen after the owner accepts the final typography.

### Scope guardrails
This evaluation is UI-only. Do not alter API, database, wallet ledger, withdrawal fee, PIN, idempotency, refund, campaign reward, submission, authentication, or FCM behavior. Keep changes on `feat/android-ui-ux-refresh`; do not merge to `main`.


---

## 27. Inter Typography & Compact Component Sizing Rollout (2026-11-30)

### Owner decision
The owner selected **Inter as the primary Clipkeo font** and approved applying it across all application pages and slides. Treat Inter as the active implementation choice; final device review remains a validation gate, not a reason to revert to Poppins automatically.

### Implementation
- Global text theme in `clipkeo app/lib/main.dart` now uses `GoogleFonts.interTextTheme` for both `textTheme` and `primaryTextTheme`.
- Explicit Poppins usage in Welcome was changed to Inter.
- The Poppins font-family declaration was removed from Flutter's `pubspec.yaml` font bundle. Existing Poppins TTF files remain in the repository as archive material only.
- The existing `google_fonts` dependency remains in use for Inter. First-time loading may require network access until the font is cached. A fully bundled/offline Inter font asset is a possible follow-up if offline startup testing requires it.

### Typography scale
Explicit font sizes were increased selectively to bring small labels and body copy closer to the supplied TryBuzzer sizing reference while preserving hierarchy:
- Tiny labels: 8–10 sp values moved to approximately 9–11 sp.
- Supporting/body copy: generally increased by one scale step (e.g. 11–13 sp to 12–14 sp).
- Card and section titles generally target 17–18 sp.
- Main headings and money values retain their larger hierarchy (about 21–32 sp); the large withdrawal amount entry remains intentionally prominent.

### Component density
- Larger EdgeInsets padding values were compacted proportionally (examples: 20→18, 24→20, 28→23, 30→24).
- Larger card/panel corner radii were reduced (examples: 20→16, 22→18, 24→20, 28→22).
- Pill-shaped navigation/tab elements and the existing Clipkeo layout structure are retained.
- The supplied TryBuzzer images are used only as sizing references. No TryBuzzer layout, brand colors, or component arrangement was copied.

### Screen coverage
Changes include the global app theme and explicit text/padding/radius styles across Welcome/onboarding, authentication and registration, home/campaign marketplace, campaign details, submissions, leaderboard, notifications, profile, wallet, withdrawal input/result, and tutorial-video components. Screens without explicit typography inherit Inter from the global theme.

### Preview cleanup
- Removed the temporary `typography_preview_screen.dart`.
- Removed the temporary Profile entry **Preview Tipografi (Sementara)**.
- Poppins and Plus Jakarta Sans are no longer exposed as runtime comparison choices.

### Safety boundaries
This is a visual-only rollout. No intended changes to API, database, authentication, Firebase/FCM, campaign/reward logic, submission flow, wallet ledger, 10% withdrawal fee, PIN, payout destination, idempotency, or refunds. Routing and existing component order remain unchanged.

### Required local validation
Formatter, analyzer, APK build, and physical-device regression are still pending; do not report them as passed until the user shares their results. After pull:
```powershell
cd "E:\\Clipkeo\\clipkeo app"
flutter pub get
dart format lib/main.dart lib/screens lib/widgets
flutter analyze
flutter build apk --debug
```
Then review all pages/slides on the Android device for Inter font loading, readable small text, untruncated Rupiah values, compact card density, overflow, and unchanged navigation/business flows.


---

## 28. Submission Card Refinement (2026-11-30)

The Submission page now uses a more structured, compact card hierarchy while retaining Clipkeo's dark/neon identity and the existing Pending / Disetujui / Ditolak tabs.

Each card presents:
- Campaign title and submission status.
- Platform inferred from the submitted video URL (TikTok, Instagram, YouTube, or generic Video).
- Reported views.
- Reward amount and payout state for approved submissions; pending review wording for pending submissions; rejection reason for rejected submissions.
- Approval/submission date and verification reference.

The Flutter screen consumes fields already returned by the existing `/my-submissions` endpoint. No backend/API, database, submission upload, reward calculation, or status workflow changes were intended. The new layout still requires local formatter/analyzer/build and on-device review before being considered validated.

---

## 29. Android CI baseline — 2026-12-02

A read-only GitHub Actions workflow was added on `feat/android-ui-ux-refresh` at commit `791688133f4704b480c6c6163cb2f1218afb5a6b`.

- Workflow: `.github/workflows/flutter-android-ci.yml`.
- Validates Flutter dependency resolution, static analysis, Flutter tests, and Android debug APK build.
- Uploads the debug APK as a short-lived artifact after successful validation.
- Workflow uses read-only repository contents permission and does not sign or publish a release build.
- The first run had not appeared in the Actions API at the time of this handoff; no CI pass is claimed.
- Physical Android splash, marketplace, submission, wallet, and navigation regression remains a separate manual acceptance step.
- Work remains on `feat/android-ui-ux-refresh`; no merge to `main` or backend integration branch was performed.

---

## 30. Native splash logo size refinement — 2026-12-02

Owner requested a smaller native Android splash logo after confirming that the splash screen worked but the logo was visually too large.

- Changed only `clipkeo app/android/app/src/main/res/drawable/ic_splash_logo_system.xml`.
- System splash logo scale reduced from 0.68 to 0.55 (approximately 19% smaller).
- Translation adjusted to keep the artwork visually centered in the 288dp square Android 12+ splash icon canvas.
- Black background, logo artwork/colors, Flutter animated splash, and legacy Android launch drawable remain unchanged.
- Commit: `9062b3a9096bb4d508b1ae32d139aa1a7155c1e2`.
- CI run `46793480852` was still in progress at the time of this entry. Do not report it as passed until a completed result is checked.
- Physical-device confirmation is still required. No merge to `main`.

---

## 31. CI analyzer informational backlog handling — 2026-12-02

The first two Flutter Android CI attempts stopped at `flutter analyze` because the current repository reports 237 info-level findings and zero warning/error-level findings. The workflow now runs `flutter analyze --no-fatal-infos` so that the legacy informational backlog does not prevent Flutter tests and the debug APK build from running. Warnings and errors remain blocking.

- Workflow change commit: `dd50fbf8df5ac44274b5fb2f5a64e5e29acaec00`.
- Follow-up run `46793786975` was queued at documentation time; verify the result before marking CI green.
- No application code or lint configuration changed as part of this adjustment.

---

## 32. Original Clipkeo wordmark animation — 2026-12-02

The owner supplied the original green mark SVG, white wordmark SVG, and a PNG composition reference. Both SVGs are now separate Flutter assets:
- `assets/images/clipkeo_splash_mark.svg`
- `assets/images/clipkeo_wordmark.svg`

The wordmark SVG's viewBox was cropped to its actual artwork bounds (`274 380 315 104`) while preserving the vector paths and white fill. Existing logo assets were not overwritten.

The video splash now shows the original mark on the left and the white wordmark on the right. The mark retains its 360-degree rotation, scale pulse, and green glow. After the rotation completes, the wordmark slides in from the right and fades in. The composition stays centered on black; the existing 3.2-second routing timer and login/session routing are unchanged.

A Flutter widget test was added at `test/splash_brand_assets_test.dart` to verify both SVG assets load without rendering exceptions. CI run `46797614173` was still running at the time of this entry. Physical-device visual confirmation remains outstanding. No merge to `main`.

---

## 33. Splash composition sizing refinement — 2026-12-02

The final splash composition uses a `70.w` logo mark, a `126.w × 42.w` wordmark, and a `224.w × 110.w` animation viewport to match the owner-provided square composition reference. The logo's 1.28 maximum scale and 96.w maximum glow fit inside a 98.w animation slot. A small horizontal offset centers the visible artwork bounds. This sizing is recorded in commit `d32065198f7b9735b17e4bf7dd42254de7e4f5e6`; formatting cleanup followed in `81059d61a5d47dca10877a4ccb56f20d18791fdf`. Verify CI on the final commit before marking validation complete.

---

## 34. Video splash size and overflow correction — 2026-12-02

After the owner tested the prior splash APK, their screenshot showed the combined mark and wordmark was still too large and Flutter displayed `RIGHT OVERFLOWED BY 14 PIXELS`. The splash composition was reduced by approximately 20% (logo mark 70.w to 56.w; wordmark 126.w × 42.w to 101.w × 34.w). The viewport was reduced from 224.w to 188.w. Responsive sizing uses `LayoutBuilder` (maximum 82% of available width), `FittedBox(BoxFit.scaleDown)`, and `ClipRect` to constrain the animated composition on narrow screens. Original assets, animation timing, glow, black background, and navigation behavior remain unchanged. Source commit: `21ee9a129b89b1aebf7aaccec5c3feb5280e17e5`. CI and a new physical-device install remain required before acceptance. No merge to `main`.

---

## 35. Splash logo rotation clipping correction — 2026-12-02

Owner reported that the responsive splash no longer overflowed but the logo appeared clipped by an invisible frame during rotation. The inner logo Stack used Flutter's default clipping; the 56.w logo scales to 71.68.w and its rotated square bounds can reach about 101.4.w. Set the inner logo Stack to `Clip.none`. To preserve the previous final logo-to-wordmark spacing, keep the inner row at 188.w × 110.w and enlarge only the outer visible viewport to 208.w × 110.w. This provides enough margin for the full rotation without changing the logo size (56.w) or wordmark size (101.w × 34.w). Animation timing, glow, and routing remain unchanged. Latest layout adjustment commit: `fc5eda06d90e3312743b4dfb7c5d58d8fa8e611e`. CI run `46799508866` was still in progress at the time of update; verify its result. Earlier analyzer and tests passed, but Android APK build failed because CI Flutter requires Gradle 9.3.1 while the project wrapper is 8.14.0. Physical-device confirmation remains required. No merge to `main`.

---

## 36. Replay splash animations on app resume — 2026-12-02

The owner reported that the splash animations played on initial installation/launch but did not replay when reopening the existing Android app task; only the Android activity entrance movement was visible. Root cause: `VideoSplashScreen` is the initial MaterialApp home and replaces itself with Login/Main after 3.2 seconds. Resuming an existing Flutter process does not rerun `main()` or the splash widget's `initState()`. `MyApp` is now stateful and observes app lifecycle: on `paused`, it records backgrounding; on `resumed`, it clears the navigation stack and opens a fresh `VideoSplashScreen` with zero route transition. Initial cold launch and normal login/session routing are unchanged. Added `test/splash_lifecycle_test.dart` to verify the fade animations reset after simulated pause/resume. Commits: `436714187deef26e44efff614e117da8f5f07b43` and `df84f640a5377d1c78cf093c588a8376bf0576ef`. Verify CI and test on the owner's OPPO device. No merge to `main`.

---

## 37. Broaden splash lifecycle detection and isolate tests — 2026-12-02

Owner confirmed the prior replay logic did not restore the logo rotation or wordmark slide on either Home/background-resume or Recent Apps reopen. Previous code depended only on `AppLifecycleState.paused`. Added `SplashLifecycleObserver` to record `hidden`, `paused`, and `detached` after initial resume, then request a fresh splash route on the next `resumed`. Initial cold-start lifecycle transition is ignored; `inactive` alone is ignored to prevent unnecessary replay when system UI temporarily takes focus. Main app delegates to this helper. Lifecycle tests now import only the helper rather than `main.dart`, avoiding unrelated compile failures from third-party icon packages extending Flutter's final `IconData`. Commits: `4d28196`, `e732614`, `ae192b0`, `7154b54` (test now explicitly simulates the initial resumed state). CI run `46810166042` was in progress at the time of writing. Physical-device verification remains required. No merge to `main`.

---

## 38. Handle launcher relaunch intent after Back/force-close — 2026-12-02

Owner clarified Home then reopen now correctly replays the animation. The remaining issue is after exiting with Android Back or force-closing and then launching again. VideoSplashScreen is still the root home and starts its controller in initState(), so a true cold engine launch should animate automatically. The manifest uses singleTop; if Android reuses the existing Activity on launcher tap, it may deliver onNewIntent() instead of recreating the Flutter route. MainActivity now handles launcher ACTION_MAIN + CATEGORY_LAUNCHER intents and notifies Dart through com.clipkeo/app_lifecycle (activityRelaunchedFromLauncher). Existing onStop()/onResume() handling is retained for the confirmed Home case and its stopped flag is cleared on launcher intent to avoid duplicate replay. Added native, Dart-main, and splash-init/completion logs to diagnose whether relaunch is a cold engine start or reused Activity. Commits: 552120f, 8467762, 79982f8. CI run 46812213339 was queued at update time; device verification required for Home, Back, and Recent Apps cases. No merge to main.

---

## 39. Reuse the splash brand lockup in Home and Profile — 2026-12-02

Added shared ClipkeoBrandLockup widget using the exact clipkeo_splash_mark.svg and clipkeo_wordmark.svg assets used by VideoSplashScreen. Home header in search_campaign_screen.dart (DashboardScreen's actual header) and Profile _buildProfileTopBar() now use the same responsive dimensions (mark 46.w × 28.h, wordmark 83.w × 28.h, gap 6.w). The Home campaign tagline and existing refresh/notification actions remain; Profile notification icon and unread badge remain. No navigation, API, or profile-data behavior changed. Commits: 306d31a, 570a71e, 48a2077. Verify CI and visual layout on the owner's OPPO device. No merge to main.

---

## 40. Apply splash branding to the Wallet balance card — 2026-12-02

Owner clarified that only the Home upper-left content header, Profile upper-left content header, and logo inside the Wallet balance card should use the splash logo and wordmark. The floating center logo button and bottom navigation must remain unchanged. Updated WalletScreen._buildBalanceCard() to use the shared ClipkeoBrandLockup (mark 42.w × 26.h, wordmark 78.w × 26.h, gap 5.w), and switched its faint background watermark to clipkeo_splash_mark.svg. No wallet logic or navigation changed. Commit 2bae182. No merge to main.

---

## 41. Android UI/UX Progress Checkpoint Before Website UI/UX — 2026-12-03

### Branch dan batas pencatatan
- Repository: `yods77/Clipkeo` (monorepo Flutter + Laravel).
- Branch checkpoint Android: `feat/notification-screen-redesign`.
- Commit kode Android terakhir yang ditinjau: `ea9dd2f50347c12fa7a0b76c53ae1f8528cec5b7` — `Refine campaign detail sizing and match segmented tab style`.
- Commit tersebut mengubah `clipkeo app/lib/screens/job_detail_screen.dart`; pembaruan dokumen ini tidak mengubah kode aplikasi.
- Branch ini mempertahankan pekerjaan UI Android sebelumnya, termasuk pekerjaan Home Campaign Hero. Tidak ada merge ke `main`.
- Catatan ini membedakan implementasi yang sudah tercatat di branch dari pengujian visual/CI yang masih harus dikonfirmasi. Keberadaan kode tidak otomatis berarti seluruh acceptance test sudah lulus.

### Ringkasan progres per layar

#### 1. Notification
- Halaman inbox notifikasi menggunakan header khusus, filter Semua/Submission/Saldo/Kampanye/Info, badge unread, kartu notifikasi ringkas, loading skeleton, empty state, pull-to-refresh, dan status baca per item.
- Aksi tandai semua dibaca menggunakan endpoint read-all; aksi hapus semua menampilkan konfirmasi dan menggunakan route API DELETE `/notifications` yang ditambahkan pada pekerjaan sebelumnya.
- Aksen oranye diganti ke hijau neon `#C8FF00`; ukuran kartu, ikon, filter, dan tipografi dipadatkan.
- Bottom navigation dan center search FAB disembunyikan ketika halaman notifikasi aktif.
- Batasan yang masih perlu diingat: API belum menyediakan sender/source dan payload deep-link untuk membuka setiap objek notifikasi. Route hapus semua tetap perlu diuji dengan akun terautentikasi sebelum digunakan pada data nyata.

#### 2. Home / Beranda
- Hero campaign terbaru dipadatkan menjadi sekitar `320.h`; grid campaign sekitar `285.h` pada lebar reguler dan `255.h` pada layar sempit; thumbnail list sekitar `88.w × 100.h`.
- Header brand, tagline, search field, tombol sort/filter, kategori, judul section, kontrol grid/list, dan tipografi dibuat lebih ringkas.
- Heading terpisah Campaign Pilihan dan tombol Lihat Detail pada hero dihapus. Ikon info yang sempat dicoba juga dihapus setelah umpan balik; hero card tetap dapat diketuk untuk membuka detail campaign.
- Ringkasan reward dipertahankan agar tampil lengkap dan dapat membungkus ke dua baris; tidak menggunakan ellipsis untuk memotong nominal.
- Mode compact diterapkan khusus untuk Home; halaman pencarian Campaign non-Home tetap memakai ukuran default melalui parameter opsional.

#### 3. Campaign Marketplace / Search Campaign
- Dasar marketplace mencakup pencarian, pengurutan, filter kategori/platform, tampilan grid/list, kartu campaign, dan navigasi ke detail campaign.
- Halaman Campaign menjadi salah satu acuan visual untuk konsistensi kartu dan hero. Umpan balik pemilik proyek sebelumnya menyatakan tampilan halaman Campaign sudah sesuai; perubahan compact Home tidak otomatis mengubah ukuran halaman pencarian Campaign.

#### 4. Detail Campaign
- Commit terakhir `ea9dd2f50347c12fa7a0b76c53ae1f8528cec5b7` memadatkan banner/badge, judul dan metadata, kartu statistik/budget, progress bar, deskripsi, persyaratan, panel reward, ikon platform, dan area tombol bawah.
- Judul campaign diperkecil dari `20.sp` menjadi `18.sp`; metadata dari `11.5.sp` menjadi `10.5.sp`; padding kartu statistik dari `13.w` menjadi `11.w`; progress bar dari `4.h` menjadi `3.5.h`.
- Tab Deskripsi/Syarat/Reward diubah menjadi segmented tab dengan wadah rounded, indikator hijau neon, dan tinggi sekitar `42.h`.
- Tombol Ambil Misi dan kontrol download dibuat lebih proporsional.
- Perubahan ini adalah commit kode terbaru yang perlu diuji di perangkat untuk memastikan tidak ada teks terpotong atau overflow. Jangan menganggap tes visual final sudah selesai hanya berdasarkan commit.

#### 5. Profile
- Halaman Profile dipadatkan mengikuti ritme Home: header brand, avatar sekitar `56.r`, nama `19.sp`, kartu statistik, progress level, section cards, baris akun sosial, informasi pribadi, aktivitas, menu pembayaran, dan tombol logout.
- Alur upload avatar, edit profil, edit akun sosial, edit bank/payment, refresh, notifikasi, dan logout dipertahankan.
- Layout bottom sheet edit profil/akun sosial/bank tidak termasuk dalam pass compact tersebut.

#### 6. Wallet
- Halaman Wallet dipadatkan: heading, kontrol notifikasi, kartu saldo, ringkasan saldo, tombol withdrawal, heading riwayat, dan baris transaksi.
- Fetch saldo/profil, refresh, logika minimum withdrawal, filter transaksi, dan callback withdrawal dipertahankan.
- Brand lockup pada kartu saldo menggunakan aset logo/wordmark yang sama dengan splash; floating center logo button dan bottom navigation tidak diubah.

#### 7. Submission dan Misi
- Form Submission dipadatkan pada app bar, step indicator, aturan/checklist, platform chips, warning akun sosial, field, caption/hashtag, area upload video, checklist pra-submit, dropdown akun, dan tombol submit.
- Navigasi langkah, validasi, pemilihan akun, video picker/size guard, copy caption, multipart submission, dan dialog hasil dipertahankan.
- Kartu daftar Misi memadatkan tile Views dilaporkan dan Status reward: tinggi minimum sekitar `74.h`, ikon/label/nilai lebih kecil, dan permukaan sedikit transparan agar gambar campaign tetap terlihat.

#### 8. Splash dan identitas brand
- Splash menggunakan aset mark dan wordmark Clipkeo asli dalam komposisi terpisah; mark berputar/berdenyut dan wordmark masuk dengan animasi slide/fade.
- Ukuran dan viewport komposisi telah beberapa kali disesuaikan untuk menghindari overflow serta clipping saat rotasi.
- Deteksi lifecycle diperluas untuk menangani resume, Recent Apps, dan launcher relaunch setelah Back/force-close. Implementasi dan test helper sudah dicatat, tetapi verifikasi fisik pada perangkat pemilik tetap diperlukan untuk skenario cold launch, Home-resume, Back, dan Recent Apps.
- Shared brand lockup dipakai pada header Home, header Profile, dan kartu saldo Wallet. Floating center logo button dan bottom navigation tetap dipertahankan.

### Design direction yang disepakati
- Identitas utama: near-black `#0D0D0F`, permukaan card charcoal sekitar `#17181C`, aksen hijau neon `#C8FF00`, teks utama putih, dan teks pendukung abu-abu.
- Gaya: dark premium, ringkas, hierarki jelas, card rounded, ikon proporsional, padding konsisten, dan ornamen seperlunya.
- Perubahan UI harus mempertahankan fungsi bisnis, API, validasi, navigasi, serta alur transaksi/submission kecuali perubahan fungsi memang diminta secara eksplisit.

### Validasi yang belum boleh diasumsikan selesai
- Periksa status GitHub Actions terbaru untuk analyze, test, dan Android debug build; dokumen ini tidak menyatakan CI lulus tanpa pemeriksaan run terakhir.
- Uji fisik Detail Campaign setelah commit terbaru: judul panjang, deskripsi, tab, tabel reward, CTA, dan layar sempit.
- Uji Notification: filter/unread count, read/read-all persistence, konfirmasi delete-all, respons API, refresh, dan akun uji terautentikasi.
- Uji Home, Profile, Wallet, Submission, dan Misi pada perangkat untuk overflow, keterbacaan, dan tap target.
- Uji ulang splash setelah cold launch, kembali dari Home, Back/force-close, dan Recent Apps.

### Peralihan ke pekerjaan website
- Checkpoint ini menutup sementara pekerjaan UI Android; branch `feat/notification-screen-redesign` dipertahankan sebagai referensi dan tidak dipakai untuk mencampur perubahan UI website.
- Sebelum mengubah tampilan website, buat branch web UI/UX terpisah dari checkpoint yang disepakati. Jangan merge ke `main` tanpa instruksi pemilik proyek.
- Tahap pertama website adalah audit layout Blade, route, controller, view, asset/CSS/JS, serta role Publisher/Admin/Clipper yang benar-benar ada. Setelah audit, tetapkan halaman prioritas dan design direction sebelum mengubah kode.
- Pada saat checkpoint ini ditulis, belum ada perubahan UI website yang dibuat sebagai bagian dari rangkuman ini.