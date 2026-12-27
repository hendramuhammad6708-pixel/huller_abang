# API Stok Upah (Sprint 4)

> **Status: usulan dari frontend, belum ada di backend.** Aplikasi Flutter
> (`frontend/lib/features/stok_upah/`) sudah memakai kontrak ini. Selama endpoint
> belum ada (404), aplikasi menampilkan "Fitur ini belum tersedia di server".

Semua endpoint butuh token dan khusus `owner`. `kunci` bernilai `upah_owner` atau
`hak_operator` (sama dengan `stok_upah_huller.kunci`). Saldo saat ini dibaca dari
`stok_upah` pada `GET /api/dashboard/summary` yang sudah ada.

## GET /api/stok-upah/mutasi
Riwayat `mutasi_stok_upah`, terbaru dulu. Query (semua opsional): `page`, `limit`
(maks 100), `kunci`, `jenis` (`hasil_giling` | `opname`), `dari`, `sampai` (`YYYY-MM-DD`).

Respons `200`:
```json
{
  "items": [{
    "id": 12,
    "kunci": "upah_owner",
    "jenis": "hasil_giling",
    "jumlah_kg": 22.75,
    "saldo_sebelum_kg": 100,
    "saldo_sesudah_kg": 122.75,
    "keterangan": "Mutasi dari hasil giling PM-20261201-0007",
    "nomor_transaksi": "PM-20261201-0007",
    "dibuat_oleh": "Pak Abang",
    "created_at": "2026-12-01T03:15:00.000000Z"
  }],
  "meta": { "total": 1, "page": 1, "limit": 50 }
}
```
`nomor_transaksi`, `keterangan`, dan `dibuat_oleh` (nama pengguna) boleh `null`.

## POST /api/stok-upah/opname
```json
{ "kunci": "upah_owner", "saldo_sistem_kg": 122.75, "stok_fisik_kg": 120, "keterangan": "Karung bocor" }
```
- `stok_fisik_kg`: wajib, >= 0, maksimal 2 desimal.
- `keterangan`: maksimal 255 karakter, wajib bila ada selisih.
- `saldo_sistem_kg`: saldo yang dilihat pengguna saat menghitung. Bila sudah
  berbeda dari saldo server (mis. ada hasil giling baru), tolak dengan `409`.

Dalam satu transaksi database: kunci baris stok, ubah saldo menjadi
`stok_fisik_kg`, dan catat mutasi `jenis = opname` dengan
`jumlah_kg = stok_fisik_kg - saldo_sistem_kg` (boleh negatif atau nol).
Respons `201`; galat validasi `422` memakai format `errors` yang biasa.
