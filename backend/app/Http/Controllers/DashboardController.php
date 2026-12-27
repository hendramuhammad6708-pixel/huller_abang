<?php

namespace App\Http\Controllers;

use App\Models\HasilGiling;
use App\Models\KelasPadi;
use App\Models\PadiMasuk;
use App\Models\Pelanggan;
use App\Models\PengambilanBeras;
use App\Models\Pengaturan;
use App\Models\Penjualan;
use App\Models\StokUpahHuller;
use App\Models\User;
use App\Support\ApiResponse;
use Illuminate\Http\JsonResponse;

class DashboardController extends Controller
{
    public function summary(): JsonResponse
    {
        $operator = User::where('role', 'operator')
            ->selectRaw('count(*) as total, coalesce(sum(case when aktif = 1 then 1 else 0 end), 0) as aktif')
            ->first();

        $padi = $this->ringkasPadiMasuk(now()->toDateString());
        $stok = StokUpahHuller::query()
            ->whereIn('kunci', [StokUpahHuller::KUNCI_OWNER, StokUpahHuller::KUNCI_OPERATOR])
            ->pluck('saldo_kg', 'kunci');
        $upahOwner = (float) ($stok[StokUpahHuller::KUNCI_OWNER] ?? 0);
        $hakOperator = (float) ($stok[StokUpahHuller::KUNCI_OPERATOR] ?? 0);
        $saldoTitip = (float) Pelanggan::sum('saldo_kg');
        $rendemen = HasilGiling::whereNotNull('rendemen_persen')->avg('rendemen_persen');

        return ApiResponse::sukses('Ringkasan dashboard', [
            'total_operator' => (int) $operator->total,
            'operator_aktif' => (int) $operator->aktif,
            'total_pelanggan' => Pelanggan::count(),
            'pelanggan_per_tipe' => $this->hitungPelangganPerTipe(),
            'total_kelas_padi' => KelasPadi::count(),
            'total_pengaturan' => Pengaturan::count(),
            'padi_masuk' => [
                'jumlah_transaksi' => $padi['jumlah'],
                'total_berat_kg' => $padi['berat'],
                'hari_ini' => [
                    'jumlah_transaksi' => $padi['jumlah_hari_ini'],
                    'total_berat_kg' => $padi['berat_hari_ini'],
                ],
            ],
            'penjemuran' => [
                'sedang_dijemur' => $padi['dijemur'],
                'siap_giling' => $padi['siap_giling'],
            ],
            // Kunci di bawah dipertahankan untuk kontrak dengan aplikasi:
            // "transaksi" sama dengan padi_masuk.jumlah_transaksi, dan "stok"
            // adalah total saldo upah owner + hak operator (kg).
            'transaksi' => $padi['jumlah'],
            'stok' => round($upahOwner + $hakOperator, 2),
            'stok_upah_kg' => round($upahOwner + $hakOperator, 2),
            'stok_upah' => [
                'upah_owner_kg' => $upahOwner,
                'hak_operator_kg' => $hakOperator,
                'total_kg' => $upahOwner + $hakOperator,
            ],
            'saldo_titip_kg' => $saldoTitip,
            'rendemen_rata_rata_persen' => $rendemen === null ? null : round((float) $rendemen, 2),
            'penjualan_bulan_ini_rp' => round((float) Penjualan::query()
                ->whereYear('tanggal', now()->year)
                ->whereMonth('tanggal', now()->month)
                ->sum('total_kas'), 2),
            'grafik_bulanan' => $this->grafikBulanan(),
        ]);
    }

    /**
     * Seluruh angka padi masuk (tanpa void) dalam satu query agregat, bukan
     * satu query per angka.
     */
    private function ringkasPadiMasuk(string $hariIni): array
    {
        $baris = PadiMasuk::where('status_transaksi', '!=', PadiMasuk::STATUS_VOID)
            ->selectRaw(
                'count(*) as jumlah,'
                .' coalesce(sum(berat_basah_kg), 0) as berat,'
                .' coalesce(sum(case when date(tanggal) = ? then 1 else 0 end), 0) as jumlah_hari_ini,'
                .' coalesce(sum(case when date(tanggal) = ? then berat_basah_kg else 0 end), 0) as berat_hari_ini,'
                .' coalesce(sum(case when status_transaksi = ? then 1 else 0 end), 0) as dijemur,'
                .' coalesce(sum(case when status_transaksi = ? then 1 else 0 end), 0) as siap_giling',
                [$hariIni, $hariIni, PadiMasuk::STATUS_DIJEMUR, PadiMasuk::STATUS_SIAP_GILING]
            )
            ->first();

        return [
            'jumlah' => (int) $baris->jumlah,
            'berat' => (float) $baris->berat,
            'jumlah_hari_ini' => (int) $baris->jumlah_hari_ini,
            'berat_hari_ini' => (float) $baris->berat_hari_ini,
            'dijemur' => (int) $baris->dijemur,
            'siap_giling' => (int) $baris->siap_giling,
        ];
    }

    private function grafikBulanan(): array
    {
        $bulan = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];
        $hasil = [];

        for ($i = 5; $i >= 0; $i--) {
            $awal = now()->startOfMonth()->subMonths($i);
            $akhir = $awal->copy()->endOfMonth();
            $dari = $awal->toDateString();
            $sampai = $akhir->toDateString();

            $masuk = (float) PadiMasuk::where('status_transaksi', '!=', PadiMasuk::STATUS_VOID)
                ->whereBetween('tanggal', [$dari, $sampai])
                ->sum('berat_basah_kg');
            $keluar = (float) PengambilanBeras::whereBetween('tanggal', [$dari, $sampai])
                ->sum('jumlah_kg')
                + (float) Penjualan::whereBetween('tanggal', [$dari, $sampai])
                    ->sum('berat_kg');

            $hasil[] = [
                'label' => $bulan[$awal->month - 1],
                'masuk' => round($masuk, 2),
                'keluar' => round($keluar, 2),
            ];
        }

        return $hasil;
    }

    private function hitungPelangganPerTipe(): array
    {
        $hitung = Pelanggan::query()
            ->selectRaw('tipe_pelanggan, count(*) as jumlah')
            ->groupBy('tipe_pelanggan')
            ->pluck('jumlah', 'tipe_pelanggan');

        $hasil = ['pengepul' => 0, 'petani' => 0, 'milik_huller' => 0];

        foreach ($hitung as $tipe => $jumlah) {
            $hasil[$tipe] = (int) $jumlah;
        }

        return $hasil;
    }
}
