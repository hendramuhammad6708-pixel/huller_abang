# Deploy ke Vercel (pemakaian pribadi, non-komersial)

Paket Hobby Vercel hanya untuk pemakaian pribadi. Container Runtime masih Beta.
Database memakai TiDB Cloud (lihat bagian 1 di `deploy-gratis.md`).

Buat dua proyek Vercel dari repo yang sama.

## 1. Backend

Add New -> Project -> pilih repo, lalu **Root Directory: `backend`**.
Environment Variables:

```
PORT=80
APP_ENV=production
APP_DEBUG=false
APP_TIMEZONE=Asia/Jakarta
LOG_CHANNEL=stderr
APP_KEY=hasil "php artisan key:generate --show"
APP_URL=https://<backend>.vercel.app
DB_CONNECTION=mysql
DB_HOST=host TiDB
DB_PORT=4000
DB_DATABASE=huller_abang
DB_USERNAME=username TiDB
DB_PASSWORD=password TiDB
MYSQL_ATTR_SSL_CA=/etc/ssl/certs/ca-certificates.crt
OWNER_USERNAME=owner
OWNER_PASSWORD=kata sandi kuat
RUN_MIGRATIONS=true
RUN_SEED=true
```

Deploy, lalu buka `https://<backend>.vercel.app/api/health` (harus
`"database":"terhubung"`). Setelah login owner berhasil, ubah `RUN_SEED` dan
`RUN_MIGRATIONS` menjadi `false`, lalu **Redeploy**. Saat ada migrasi baru,
nyalakan `RUN_MIGRATIONS` untuk satu deploy.

## 2. Web (Flutter)

Add New -> Project -> repo yang sama, **Root Directory: `frontend`**.
Environment Variable: `API_URL=https://<backend>.vercel.app/api`.
Build memasang Flutter dari awal, jadi butuh beberapa menit.
