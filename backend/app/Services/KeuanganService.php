<?php

namespace App\Services;

use App\Models\MutasiSaldoPelanggan;
use App\Models\Pelanggan;
use App\Models\PengambilanBeras;
use App\Models\Penjualan;
use App\Models\User;
use DomainException;
use Illuminate\Support\Facades\DB;

class KeuanganService
{
    public function formatPengambilan(PengambilanBeras $ambil): array
    {
        $ambil->loadMissing('pelanggan');

        return [
            'id' => $ambil->id,
            'pelanggan_id' => $ambil->pelanggan_id,
            'nama_pelanggan' => $ambil->pelanggan?->nama,
            'tanggal' => $ambil->tanggal?->toDateString(),
            'jumlah_kg' => $ambil->jumlah_kg,
            'catatan' => $ambil->catatan,
            'created_at' => $ambil->created_at?->toISOString(),
        ];
    }

    public function formatPenjualan(Penjualan $jual): array
    {
        return [
            'id' => $jual->id,
            'tanggal' => $jual->tanggal?->toDateString(),
            'pembeli' => $jual->pembeli,
            'berat_kg' => $jual->berat_kg,
            'harga_per_kg' => $jual->harga_per_kg,
            'total_kas' => $jual->total_kas,
            'catatan' => $jual->catatan,
            'created_at' => $jual->created_at?->toISOString(),
        ];
    }

    /** Catat pengambilan beras (sekaligus/berkala) dan kurangi saldo pelanggan secara atomik. */
    public function ambilBeras(Pelanggan $pelanggan, array $data, ?User $user): PengambilanBeras
    {
        return DB::transaction(function () use ($pelanggan, $data, $user) {
            $pelanggan = Pelanggan::whereKey($pelanggan->id)->lockForUpdate()->firstOrFail();
            $jumlah = $this->bulat((float) $data['jumlah_kg']);
            $sebelum = $this->bulat((float) $pelanggan->saldo_kg);

            if ($jumlah - $sebelum > 0.00001) {
                throw new DomainException('Jumlah pengambilan melebihi saldo pelanggan.');
            }

            $sesudah = $this->bulat($sebelum - $jumlah);

            $ambil = PengambilanBeras::create([
                'pelanggan_id' => $pelanggan->id,
                'tanggal' => $data['tanggal'],
                'jumlah_kg' => $jumlah,
                'catatan' => $data['catatan'] ?? null,
                'dibuat_oleh' => $user?->id,
            ]);

            $pelanggan->update(['saldo_kg' => $sesudah]);

            MutasiSaldoPelanggan::create([
                'pelanggan_id' => $pelanggan->id,
                'padi_masuk_id' => null,
                'jenis' => 'pengambilan',
                'jumlah_kg' => -$jumlah,
                'saldo_sebelum_kg' => $sebelum,
                'saldo_sesudah_kg' => $sesudah,
                'keterangan' => 'Pengambilan beras '.$jumlah.' kg',
                'dibuat_oleh' => $user?->id,
            ]);

            return $ambil;
        });
    }

    public function jual(array $data, ?User $user): Penjualan
    {
        $berat = $this->bulat((float) $data['berat_kg']);
        $harga = $this->bulat((float) $data['harga_per_kg']);
        $total = $this->bulat($berat * $harga);

        return Penjualan::create([
            'tanggal' => $data['tanggal'],
            'pembeli' => $data['pembeli'],
            'berat_kg' => $berat,
            'harga_per_kg' => $harga,
            'total_kas' => $total,
            'catatan' => $data['catatan'] ?? null,
            'dibuat_oleh' => $user?->id,
        ]);
    }

    private function bulat(float $nilai): float
    {
        return round($nilai + 0.0000001, 2);
    }
}
