<x-app-layout>
    @php
        $avatar = $user->avatar_url;
        $avatar = $avatar ? (Str::startsWith($avatar, ['http://','https://']) ? $avatar : asset('storage/' . ltrim($avatar, '/'))) : null;
        $hasPin = !empty($user->security_pin);
        $emailVerified = $user->email_verified_at !== null;
        $payout = $user->payoutMethod;
        $banks = ['BCA','BRI','Mandiri','BNI','CIMB','Permata','BSI','Danamon','GoPay','Dana','OVO','ShopeePay','LinkAja'];
        $currentBank = old('bank_name', $payout?->bank_name);
        if (is_string($currentBank) && $currentBank !== '' && !in_array($currentBank, $banks, true)) {
            $banks[] = $currentBank;
        }
    @endphp
    <div class="ck-review-page ck-profile-page">
        <div class="ck-review-inner">
            <header class="ck-heading">
                <div><p class="ck-eyebrow">WORKSPACE / SETTINGS</p><h1>Profil &amp; Keamanan</h1><p class="ck-subtitle">Kelola identitas administrator dan pengaturan akses akun Anda.</p></div>
                <a href="{{ route('admin.dashboard') }}" class="ck-review-button"><i class="fa-solid fa-arrow-left" aria-hidden="true"></i> Dashboard</a>
            </header>
            <section class="ck-panel ck-profile-hero" x-data="ckAdminAvatar()">
                <div class="ck-profile-identity">
                    <span class="ck-profile-avatar"><span>{{ mb_substr($user->name ?: 'A', 0, 1) }}</span>@if($avatar)<img src="{{ $avatar }}" alt="" onerror="this.style.display='none'">@endif</span>
                    <div class="ck-profile-identity-text"><span class="ck-profile-role"><i class="fa-solid fa-shield-halved" aria-hidden="true"></i> Administrator</span><h2>{{ $user->name }}</h2><p>{{ $user->email }}</p><small>Bergabung {{ $user->created_at?->format('d M Y') ?? '—' }}</small></div>
                </div>
                <div class="ck-profile-photo-actions">
                    <input type="file" x-ref="file" class="sr-only" tabindex="-1" accept="image/jpeg,image/png,image/webp" @change="choose($event)">
                    <button type="button" class="ck-review-button" @click="$refs.file.click()"><i class="fa-solid fa-camera" aria-hidden="true"></i> Ubah foto</button>
                    <small>JPG, PNG, WebP · maks. 5 MB</small>
                    <p class="ck-profile-error" x-show="error && !open" x-text="error" x-cloak role="alert"></p>
                </div>
                <div class="ck-review-overlay" x-cloak x-show="open" @click.self="if (!busy) cancel()" @keydown.escape.window="if (open && !busy) cancel()">
                    <section class="ck-review-dialog ck-finance-dialog" role="dialog" aria-modal="true" aria-labelledby="ck-avatar-title">
                        <header class="ck-review-dialog-head"><div><p class="ck-eyebrow">FOTO PROFIL</p><h2 id="ck-avatar-title">Sesuaikan foto</h2></div><button type="button" class="ck-icon-button" @click="cancel()" :disabled="busy" aria-label="Tutup"><i class="fa-solid fa-xmark" aria-hidden="true"></i></button></header>
                        <div class="ck-review-dialog-body"><div class="ck-profile-crop"><img x-ref="image" alt="Pratinjau foto untuk dipotong"></div><p class="ck-subtitle">Geser dan zoom untuk menentukan area foto.</p><p class="ck-profile-error" x-show="error" x-text="error" role="alert"></p></div>
                        <footer class="ck-review-dialog-foot"><button type="button" class="ck-review-button" @click="cancel()" :disabled="busy">Batal</button><button type="button" class="ck-review-button ck-review-approve" @click="save()" :disabled="busy || !ready" x-text="busy ? 'Menyimpan…' : 'Simpan foto'"></button></footer>
                    </section>
                </div>
            </section>

            <nav class="ck-profile-tabs" aria-label="Bagian pengaturan">
                <a href="#ck-personal"><i class="fa-regular fa-user" aria-hidden="true"></i> Informasi pribadi</a>
                <a href="#ck-security"><i class="fa-solid fa-shield-halved" aria-hidden="true"></i> Keamanan</a>
                <a href="#ck-extra"><i class="fa-solid fa-sliders" aria-hidden="true"></i> Pengaturan tambahan</a>
            </nav>

            <section id="ck-personal" class="ck-panel ck-profile-card">
                <header class="ck-profile-card-head"><span class="ck-stat-icon"><i class="fa-regular fa-id-card" aria-hidden="true"></i></span><div><h2>Informasi pribadi</h2><p>Perbarui informasi identitas dan kontak akun.</p></div></header>
                <form method="POST" action="{{ route('profile.update') }}" class="ck-profile-form">
                    @csrf
                    @method('PATCH')
                    <div class="ck-profile-fields">
                        <label class="ck-finance-field"><span>Nama lengkap</span><input name="name" value="{{ old('name', $user->name) }}" autocomplete="name" required maxlength="255"><x-input-error :messages="$errors->get('name')" /></label>
                        <label class="ck-finance-field"><span>Username</span><input name="username" value="{{ old('username', $user->username) }}" required maxlength="255"><x-input-error :messages="$errors->get('username')" /></label>
                        <label class="ck-finance-field"><span>Email</span><input type="email" name="email" value="{{ old('email', $user->email) }}" required maxlength="255" autocomplete="email"><x-input-error :messages="$errors->get('email')" /><small class="ck-subtitle">Mengubah email akan mereset catatan verifikasi email.</small></label>
                        <label class="ck-finance-field"><span>Nomor WhatsApp</span><input type="tel" name="phone_number" value="{{ old('phone_number', $user->phone_number) }}" maxlength="20" autocomplete="tel"><x-input-error :messages="$errors->get('phone_number')" /></label>
                        <label class="ck-finance-field"><span>Jenis kelamin</span><select name="gender"><option value="">Tidak dipilih</option>@foreach(['Laki-laki','Perempuan'] as $gender)<option value="{{ $gender }}" @selected(old('gender', $user->gender) === $gender)>{{ $gender }}</option>@endforeach</select><x-input-error :messages="$errors->get('gender')" /></label>
                        <label class="ck-finance-field"><span>Tanggal lahir</span><input type="date" name="birthday" value="{{ old('birthday', $user->birthday) }}"><x-input-error :messages="$errors->get('birthday')" /></label>
                    </div>
                    <div class="ck-profile-fields" x-data="ckAdminLocation(@js((string)old('province_id', $user->province_id)), @js((string)old('city_id', $user->city_id)))">
                        <input type="hidden" name="province_id" :value="province">
                        <input type="hidden" name="city_id" :value="city">
                        <label class="ck-finance-field"><span>Provinsi</span><select x-model="province" @change="changeProvince()" :disabled="loadingProvinces || !provinces.length"><option value="">Pilih provinsi</option><template x-for="p in provinces" :key="p.id"><option :value="String(p.id)" x-text="p.name"></option></template><template x-if="province && !provinces.some(p => String(p.id) === province)"><option :value="province" x-text="'ID tersimpan: ' + province"></option></template></select><x-input-error :messages="$errors->get('province_id')" /></label>
                        <label class="ck-finance-field"><span>Kota / kabupaten</span><select x-model="city" :disabled="loadingCities || !cities.length"><option value="">Pilih kota</option><template x-for="c in cities" :key="c.id"><option :value="String(c.id)" x-text="c.name"></option></template><template x-if="city && !cities.some(c => String(c.id) === city)"><option :value="city" x-text="'ID tersimpan: ' + city"></option></template></select><x-input-error :messages="$errors->get('city_id')" /></label>
                        <p class="ck-profile-location-note" x-show="error" x-text="error" x-cloak></p>
                    </div>
                    <div class="ck-profile-form-foot"><span>Perubahan hanya berlaku pada akun Anda.</span><button type="submit" class="ck-review-button ck-review-approve">Simpan profil</button></div>
                </form>
            </section>

            <section id="ck-security" class="ck-profile-security">
                <div class="ck-ops-title"><div><h2>Keamanan akun</h2><p class="ck-subtitle">Pengaturan akses yang tersedia pada akun administrator.</p></div></div>
                <div class="ck-profile-status-grid">
                    <article class="ck-stat"><div class="ck-stat-head"><span>Email</span><span class="ck-stat-icon"><i class="fa-regular fa-envelope" aria-hidden="true"></i></span></div><span class="ck-review-tag {{ $emailVerified ? 'ck-monitor-status-approved' : 'ck-monitor-status-pending' }}">{{ $emailVerified ? 'Tercatat terverifikasi' : 'Belum terverifikasi' }}</span><span class="ck-stat-caption">Berdasarkan catatan email_verified_at</span></article>
                    <article class="ck-stat"><div class="ck-stat-head"><span>PIN transaksi</span><span class="ck-stat-icon"><i class="fa-solid fa-key" aria-hidden="true"></i></span></div><span class="ck-review-tag {{ $hasPin ? 'ck-monitor-status-approved' : 'ck-monitor-status-pending' }}">{{ $hasPin ? 'Sudah diatur' : 'Belum diatur' }}</span><span class="ck-stat-caption">PIN tidak ditampilkan pada halaman ini</span></article>
                    <article class="ck-stat"><div class="ck-stat-head"><span>Google Sign-In</span><span class="ck-stat-icon"><i class="fa-brands fa-google" aria-hidden="true"></i></span></div><span class="ck-review-tag">{{ $user->google_id ? 'Terhubung' : 'Tidak terhubung' }}</span><span class="ck-stat-caption">Status tautan akun Google</span></article>
                </div>
                @if($user instanceof \Illuminate\Contracts\Auth\MustVerifyEmail && !$user->hasVerifiedEmail())
                    <form method="POST" action="{{ route('verification.send') }}" class="ck-panel ck-profile-card">@csrf<p class="ck-subtitle">Email belum diverifikasi.</p><button type="submit" class="ck-review-button">Kirim ulang verifikasi</button></form>
                @endif
                @if(session('status') === 'verification-link-sent')<p class="ck-profile-success" role="status">Tautan verifikasi telah dikirim.</p>@endif
                <div class="ck-profile-security-grid">
                    <article class="ck-panel ck-profile-card">
                        <header class="ck-profile-card-head"><span class="ck-stat-icon"><i class="fa-solid fa-lock" aria-hidden="true"></i></span><div><h2>Ubah password</h2><p>Gunakan password yang kuat dan unik.</p></div></header>
                        <form method="POST" action="{{ route('password.update') }}" class="ck-profile-form">
                            @csrf
                            @method('PUT')
                            @if(!$user->google_id)
                                <label class="ck-finance-field"><span>Password saat ini</span><input type="password" name="current_password" autocomplete="current-password" required><x-input-error :messages="$errors->updatePassword->get('current_password')" /></label>
                            @endif
                            <label class="ck-finance-field"><span>Password baru</span><input type="password" name="password" autocomplete="new-password" minlength="8" required><x-input-error :messages="$errors->updatePassword->get('password')" /></label>
                            <label class="ck-finance-field"><span>Konfirmasi password baru</span><input type="password" name="password_confirmation" autocomplete="new-password" minlength="8" required><x-input-error :messages="$errors->updatePassword->get('password_confirmation')" /></label>
                            @if(session('status') === 'password-updated')<p class="ck-profile-success" role="status">Password berhasil diperbarui.</p>@endif
                            <div class="ck-profile-form-foot"><span>Minimal 8 karakter.</span><button type="submit" class="ck-review-button ck-review-approve">Simpan password</button></div>
                        </form>
                    </article>
                    <article class="ck-panel ck-profile-card">
                        <header class="ck-profile-card-head"><span class="ck-stat-icon"><i class="fa-solid fa-key" aria-hidden="true"></i></span><div><h2>Ubah PIN transaksi</h2><p>Konfirmasi dengan password akun Anda.</p></div></header>
                        <form method="POST" action="{{ route('profile.pin.update') }}" class="ck-profile-form">
                            @csrf
                            @method('PUT')
                            <label class="ck-finance-field"><span>Password login saat ini</span><input type="password" name="current_password" autocomplete="current-password" required><x-input-error :messages="$errors->get('current_password')" /></label>
                            <label class="ck-finance-field"><span>PIN baru (6 angka)</span><input type="password" name="pin" inputmode="numeric" pattern="[0-9]{6}" maxlength="6" autocomplete="off" required><x-input-error :messages="$errors->get('pin')" /></label>
                            <label class="ck-finance-field"><span>Konfirmasi PIN baru</span><input type="password" name="pin_confirmation" inputmode="numeric" pattern="[0-9]{6}" maxlength="6" autocomplete="off" required><x-input-error :messages="$errors->get('pin_confirmation')" /></label>
                            @if(session('status') === 'pin-updated')<p class="ck-profile-success" role="status">PIN berhasil diperbarui.</p>@endif
                            <div class="ck-profile-form-foot"><span>Jangan bagikan PIN Anda.</span><button type="submit" class="ck-review-button ck-review-approve">Simpan PIN</button></div>
                        </form>
                    </article>
                </div>
            </section>

            <section id="ck-extra" class="ck-profile-security">
                <div class="ck-ops-title"><div><h2>Pengaturan tambahan</h2><p class="ck-subtitle">Fitur profil lama yang tetap tersedia.</p></div></div>
                <div class="ck-profile-security-grid">
                    <details class="ck-panel ck-profile-card ck-profile-disclosure"><summary><span class="ck-stat-icon"><i class="fa-solid fa-link" aria-hidden="true"></i></span><span><strong>Akun media sosial</strong><small>TikTok, Instagram, YouTube</small></span><i class="fa-solid fa-chevron-down" aria-hidden="true"></i></summary>
                        <form method="POST" action="{{ route('profile.update') }}" class="ck-profile-form">
                            @csrf
                            @method('PATCH')
                            <input type="hidden" name="name" value="{{ $user->name }}"><input type="hidden" name="email" value="{{ $user->email }}"><input type="hidden" name="username" value="{{ $user->username }}"><input type="hidden" name="phone_number" value="{{ $user->phone_number }}">
                            @foreach(['tiktok'=>'TikTok','instagram'=>'Instagram','youtube'=>'YouTube'] as $key => $label)<label class="ck-finance-field"><span>{{ $label }}</span><input name="social_{{ $key }}" value="{{ old('social_'.$key, $getSosmed->{$key} ?? '') }}"><x-input-error :messages="$errors->get('social_'.$key)" /></label>@endforeach
                            <div class="ck-profile-form-foot"><button type="submit" class="ck-review-button ck-review-approve">Simpan akun sosial</button></div>
                        </form>
                    </details>
                    <details class="ck-panel ck-profile-card ck-profile-disclosure"><summary><span class="ck-stat-icon"><i class="fa-solid fa-wallet" aria-hidden="true"></i></span><span><strong>Metode pembayaran</strong><small>Rekening pencairan akun ini</small></span><i class="fa-solid fa-chevron-down" aria-hidden="true"></i></summary>
                        <form method="POST" action="{{ route('profile.update') }}" class="ck-profile-form">
                            @csrf
                            @method('PATCH')
                            <input type="hidden" name="name" value="{{ $user->name }}"><input type="hidden" name="email" value="{{ $user->email }}"><input type="hidden" name="username" value="{{ $user->username }}"><input type="hidden" name="phone_number" value="{{ $user->phone_number }}">
                            <label class="ck-finance-field"><span>Bank / e-wallet</span><select name="bank_name" required><option value="">Pilih bank</option>@foreach($banks as $bank)<option value="{{ $bank }}" @selected($currentBank === $bank)>{{ $bank }}</option>@endforeach</select></label>
                            <label class="ck-finance-field"><span>Nomor rekening / HP</span><input name="account_number" value="{{ old('account_number', $payout?->account_number) }}" required></label>
                            <label class="ck-finance-field"><span>Atas nama</span><input name="account_name" value="{{ old('account_name', $payout?->account_name) }}" required></label>
                            <div class="ck-profile-form-foot"><button type="submit" class="ck-review-button ck-review-approve">Simpan rekening</button></div>
                        </form>
                    </details>
                </div>
            </section>

            <section class="ck-panel ck-profile-card ck-profile-danger" x-data="{ confirmDelete: @js($errors->userDeletion->isNotEmpty()) }" @keydown.escape.window="confirmDelete = false">
                <div class="ck-profile-danger-row"><div><h2>Penghapusan akun</h2><p>Penghapusan menonaktifkan akun melalui soft delete dan mengakhiri sesi saat ini. Pastikan akses administrator pengganti tersedia sebelum melanjutkan.</p></div><button type="button" class="ck-review-button ck-review-reject" @click="confirmDelete = true"><i class="fa-solid fa-user-slash" aria-hidden="true"></i> Hapus akun</button></div>
                <template x-if="confirmDelete">
                    <div class="ck-review-overlay" @click.self="confirmDelete = false"><section class="ck-review-dialog ck-review-reject-dialog" role="dialog" aria-modal="true" aria-labelledby="ck-profile-delete-title"><header class="ck-review-dialog-head"><h2 id="ck-profile-delete-title">Konfirmasi penghapusan akun</h2><button type="button" class="ck-icon-button" @click="confirmDelete = false" aria-label="Tutup"><i class="fa-solid fa-xmark" aria-hidden="true"></i></button></header>
                        <form method="POST" action="{{ route('profile.destroy') }}" onsubmit="return confirm('Anda yakin ingin menghapus akun administrator ini?')">
                            @csrf
                            @method('DELETE')
                            <div class="ck-review-dialog-body"><p class="ck-subtitle">Masukkan password saat ini untuk melanjutkan.</p><label class="ck-finance-field"><span>Password</span><input type="password" name="password" autocomplete="current-password" required><x-input-error :messages="$errors->userDeletion->get('password')" /></label></div>
                            <footer class="ck-review-dialog-foot"><button type="button" class="ck-review-button" @click="confirmDelete = false">Batal</button><button type="submit" class="ck-review-button ck-review-danger">Konfirmasi hapus</button></footer>
                        </form>
                    </section></div>
                </template>
            </section>
        </div>
    </div>
    <script>
        function ckAdminAvatar() {
            return {
                open: false, busy: false, ready: false, error: '', cropper: null,
                choose(event) {
                    const file = event.target.files[0];
                    if (!file) return;
                    this.error = '';
                    if (!['image/jpeg','image/png','image/webp'].includes(file.type) || file.size > 5 * 1024 * 1024) {
                        this.error = 'Gunakan JPG, PNG atau WebP dengan ukuran maksimal 5 MB.';
                        event.target.value = ''; return;
                    }
                    if (typeof Cropper !== 'function') { this.error = 'Editor foto tidak tersedia. Muat ulang halaman.'; event.target.value = ''; return; }
                    const reader = new FileReader();
                    reader.onerror = () => { this.error = 'Foto gagal dibaca.'; event.target.value = ''; };
                    reader.onload = () => {
                        this.open = true; this.ready = false;
                        this.$nextTick(() => {
                            if (this.cropper) this.cropper.destroy();
                            this.$refs.image.src = reader.result;
                            this.cropper = new Cropper(this.$refs.image, {aspectRatio:1, viewMode:1, autoCropArea:1, ready: () => { this.ready = true; }});
                        });
                    };
                    reader.readAsDataURL(file);
                },
                cancel() {
                    if (this.busy) return;
                    if (this.cropper) this.cropper.destroy();
                    this.cropper = null; this.open = false; this.ready = false; this.error = ''; this.$refs.file.value = '';
                },
                async save() {
                    if (!this.cropper || !this.ready || this.busy) return;
                    this.busy = true; this.error = '';
                    try {
                        const canvas = this.cropper.getCroppedCanvas({width:400,height:400});
                        if (!canvas) throw new Error('crop');
                        const response = await fetch(@js(route('profile.update.avatar')), {method:'POST',headers:{'Content-Type':'application/json','Accept':'application/json','X-CSRF-TOKEN':@js(csrf_token())},body:JSON.stringify({cropped_image:canvas.toDataURL('image/jpeg',0.9)})});
                        const result = await response.json();
                        if (!response.ok || result.status !== 'success') throw new Error('upload');
                        window.location.reload();
                    } catch (_) { this.error = 'Foto gagal disimpan. Coba lagi atau muat ulang halaman.'; }
                    finally { this.busy = false; }
                }
            };
        }
        function ckAdminLocation(initialProvince, initialCity) {
            return {
                province: initialProvince, city: initialCity, provinces: [], cities: [], loadingProvinces: true, loadingCities: false, error: '', version: 0,
                async init() {
                    try {
                        const res = await fetch('https://www.emsifa.com/api-wilayah-indonesia/api/provinces.json');
                        if (!res.ok) throw new Error('regions');
                        this.provinces = await res.json();
                        if (!Array.isArray(this.provinces)) throw new Error('regions');
                        if (this.province) await this.loadCities();
                    } catch (_) { this.provinces = []; this.error = 'Daftar wilayah tidak tersedia. ID wilayah tersimpan tetap dipertahankan.'; }
                    finally { this.loadingProvinces = false; }
                },
                changeProvince() { this.city = ''; this.loadCities(); },
                async loadCities() {
                    const version = ++this.version;
                    this.cities = []; this.error = ''; this.loadingCities = !!this.province;
                    if (!this.province) return;
                    try {
                        const res = await fetch('https://www.emsifa.com/api-wilayah-indonesia/api/regencies/' + encodeURIComponent(this.province) + '.json');
                        if (!res.ok) throw new Error('regions');
                        const list = await res.json();
                        if (!Array.isArray(list)) throw new Error('regions');
                        if (version === this.version) this.cities = list;
                    } catch (_) { if (version === this.version) this.error = 'Daftar kota tidak dapat dimuat. Periksa koneksi atau pilih ulang provinsi.'; }
                    finally { if (version === this.version) this.loadingCities = false; }
                }
            };
        }
    </script>
</x-app-layout>
