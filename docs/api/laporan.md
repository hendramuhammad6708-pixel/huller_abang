# API Laporan

Semua endpoint laporan di bawah butuh token Sanctum + role `owner`. Format respons
selalu `{success, message, data}` via `ApiResponse`.

## Parameter periode (semua endpoint kecuali `belum-ambil`)

| Parameter | Format | Wajib | Keterangan |
|---|---|---|---|
| `dari` | `Y-m-d` | tidak | Default awal bulan berjalan |
| `sampai` | `Y-m-d` | tidak | Default hari ini; harus `>= dari` |

Bila `sampai < dari` atau format salah → `422` dengan `errors: [{field, message}]`.

## Bentuk umum `data`

```json
{
  "items": [{ "label": "...", "masuk": 0, "keluar": 0, "saldo": 0 }],
  "satuan": "kg",
  "ringkasan": {},
  "meta": { "total": 0 }
}
```

`satuan` bernilai `kg` kecuali `keuangan` (`Rp`).
`padi_masuk` berstatus `void` tidak ikut dihitung pada kolom `masuk`.

## Endpoint

| Method | Path | Isi `items` | `ringkasan` |
|---|---|---|---|
| `GET` | `/api/laporan/harian` | Per tanggal (`label` `d M Y`) | `total_masuk_kg`, `total_keluar_kg`, `total_saldo_kg` |
| `GET` | `/api/laporan/bulanan` | Per bulan (`label` `M Y`) | `total_masuk_kg`, `total_keluar_kg`, `total_saldo_kg` |
| `GET` | `/api/laporan/pelanggan` | Per pelanggan (`label` nama, `tipe_pelanggan`, `saldo` = saldo beras saat ini) | `jumlah_pelanggan`, `total_masuk_kg`, `total_keluar_kg`, `total_saldo_kg` |
| `GET` | `/api/laporan/saldo_beras` | 5 kantong: titip petani, titip pengepul, milik huller, upah owner, hak operator (`saldo` = saldo saat ini) | `total_saldo_kg` |
| `GET` | `/api/laporan/produksi` | Per kelas padi (`masuk` = berat basah, `keluar` = beras bersih, `saldo` = berat kering, `rendemen_rata_rata_persen`) | `jumlah_transaksi`, `berat_basah_kg`, `berat_kering_kg`, `beras_bersih_kg`, `rendemen_rata_rata_persen` |
| `GET` | `/api/laporan/hak-operator` | Per operator (`masuk`/`saldo` = hak operator kg pada periode) | `jumlah_transaksi`, `total_hak_operator_kg`, `saldo_stok_hak_operator_kg` |
| `GET` | `/api/laporan/keuangan` | Per tanggal penjualan (`masuk` = pendapatan Rp, `saldo` = akumulasi Rp, `berat_terjual_kg`) | `jumlah_transaksi`, `total_pendapatan_rp`, `total_berat_terjual_kg`, `rata_rata_harga_per_kg`, `saldo_titip_kg`, `stok_upah_kg` |

Kolom `keluar` pada `harian`/`bulanan`/`pelanggan`/`saldo_beras` = pengambilan beras
pelanggan + penjualan beras (kg).

## Endpoint lama

`GET /api/laporan/belum-ambil?search=&page=&limit=` tetap tersedia untuk
`owner` dan `operator` dengan bentuk `data.items` + `data.meta.total_saldo_kg`.
