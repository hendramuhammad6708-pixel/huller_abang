# Deploy gratis: backend (Render + TiDB) dan APK untuk client

Paket gratis cocok untuk **demo / masa uji coba**. Server gratis tidur saat sepi
(request pertama lambat) dan kuotanya bisa berubah. Untuk data bisnis sungguhan,
pindah ke paket berbayar termurah dan aktifkan backup database. Cek halaman harga
tiap layanan sebelum mendaftar.

## 1. Database: TiDB Cloud (kompatibel MySQL)

1. Daftar di TiDB Cloud, buat cluster gratis (Starter/Serverless).
2. Buat database bernama `huller_abang`.
3. Buka **Connect**, catat: host, port (4000), username, password.
4. TiDB mewajibkan TLS. Backend sudah siap: `MYSQL_ATTR_SSL_CA` diisi otomatis
   oleh `render.yaml`.

## 2. Backend: Render

1. Push branch ini ke GitHub.
2. Render -> **New -> Blueprint** -> pilih repo. Render membaca `render.yaml`.
3. Isi variabel yang bertanda "sync: false":

| Variabel | Isi |
|---|---|
| `APP_KEY` | hasil `php artisan key:generate --show` (jalankan di `backend/`) |
| `APP_URL` | URL layanan Render, mis. `https://huller-abang-api.onrender.com` |
| `DB_HOST` / `DB_DATABASE` / `DB_USERNAME` / `DB_PASSWORD` | dari TiDB |
| `OWNER_PASSWORD` | **kata sandi kuat** untuk akun owner (jangan `owner12345`) |

4. **Deploy pertama**: ubah `RUN_SEED` menjadi `true` agar akun owner, kelas padi,
   dan pengaturan dibuat. Setelah berhasil, kembalikan ke `false` (seeder owner
   menimpa password setiap dijalankan).
5. Cek `https://<url-render>/api/health` -> harus `"database":"terhubung"`.

Migrasi database berjalan otomatis setiap deploy (`RUN_MIGRATIONS`, default `true`).

## 3. APK release untuk client

Build release **menolak HTTP**; `API_URL` wajib HTTPS.

### Kunci penandatangan
Di laptop yang menyiapkan rilis ini sudah ada `frontend/android/huller-abang.jks`
dan `frontend/android/key.properties` (keduanya di `.gitignore`, tidak masuk git).
**Cadangkan kedua file itu** ke tempat aman (mis. flashdisk/Drive pribadi). Jika
hilang, aplikasi di HP client tidak bisa diperbarui. Di laptop lain, buat sendiri:
```
keytool -genkeypair -keystore huller-abang.jks -keyalg RSA -keysize 2048 -validity 10000 -alias huller
```
lalu isi `frontend/android/key.properties`:
```
storePassword=<password>
keyPassword=<password>
keyAlias=huller
storeFile=../huller-abang.jks
```

### Build
```
cd frontend
flutter build apk --release --dart-define=API_URL=https://<url-render>/api
```
Hasil: `frontend/build/app/outputs/flutter-apk/app-release.apk`.

### Bagikan
Kirim APK lewat WhatsApp/Google Drive (client mengizinkan "instal dari sumber tidak
dikenal"), atau pakai Firebase App Distribution. Play Store berbayar (sekali bayar).

## Catatan
- Request pertama setelah server tidur bisa memakan puluhan detik.
- Ganti password owner setelah login pertama bila `OWNER_PASSWORD` pernah dibagikan.
