<?php

namespace App\Http\Controllers;

use App\Http\Requests\LaporanPeriodeRequest;
use App\Models\HasilGiling;
use App\Models\MutasiStokUpah;
use App\Models\PadiMasuk;
use App\Models\Pelanggan;
use App\Models\PengambilanBeras;
use App\Models\Penjualan;
use App\Models\StokUpahHuller;
use App\Support\ApiResponse;
use Carbon\Carbon;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class LaporanController extends Controller
{
    // GET /api/laporan/belum-ambil?search=&page=&limit=
    public function belumAmbil(Request $request): JsonResponse
    {
        $limit = min(max((int) $request->query('limit', 10), 1), 100);
        $search = $request->query('search');

        $query = Pelanggan::query()->where('saldo_kg', '>', 0);

        if (is_string($search) && trim($search) !== '') {
            $query->where('nama', 'like', '%'.trim($search).'%');
        }

        $hasil = $query->orderByDesc('saldo_kg')->orderBy('nama')
            ->paginate($limit, ['id', 'nama', 'kontak', 'tipe_pelanggan', 'saldo_kg']);

        return ApiResponse::sukses('Daftar pelanggan belum mengambil', [
            'items' => $hasil->items(),
            'meta' => [
                'page' => $hasil->currentPage(),
                'limit' => $hasil->perPage(),
                'total' => $hasil->total(),
                'total_saldo_kg' => (float) (clone $query)->sum('saldo_kg'),
            ],
        ]);
    }

    // GET /api/laporan/harian?dari=&sampai=
    public function harian(LaporanPeriodeRequest $request): JsonResponse
    {
        $items = $this->gabunganPeriode('tanggal', $request->rentang(), fn (string $periode) => Carbon::parse($periode)->translatedFormat('d M Y'));

        return ApiResponse::sukses('Laporan harian', $this->bungkus($items, 'kg', [
            'total_masuk_kg' => $this->jumlah($items, 'masuk'),
            'total_keluar_kg' => $this->jumlah($items, 'keluar'),
            'total_saldo_kg' => $this->jumlah($items, 'saldo'),
        ]));
    }

    // GET /api/laporan/bulanan?dari=&sampai=
    public function bulanan(LaporanPeriodeRequest $request): JsonResponse
    {
        $items = $this->gabunganPeriode("date_format(tanggal, '%Y-%m')", $request->rentang(), fn (string $periode) => Carbon::createFromFormat('Y-m', $periode)->translatedFormat('M Y'));

        return ApiResponse::sukses('Laporan bulanan', $this->bungkus($items, 'kg', [
            'total_masuk_kg' => $this->jumlah($items, 'masuk'),
            'total_keluar_kg' => $this->jumlah($items, 'keluar'),
            'total_saldo_kg' => $this->jumlah($items, 'saldo'),
        ]));
    }

    // GET /api/laporan/pelanggan?dari=&sampai=
    public function pelanggan(LaporanPeriodeRequest $request): JsonResponse
    {
        [$dari, $sampai] = $request->rentang();

        $masuk = PadiMasuk::query()
            ->selectRaw('pelanggan_id, sum(berat_basah_kg) as total')
            ->where('status_transaksi', '!=', PadiMasuk::STATUS_VOID)
            ->whereBetween('tanggal', [$dari, $sampai])
            ->groupBy('pelanggan_id');

        $keluar = PengambilanBeras::query()
            ->selectRaw('pelanggan_id, sum(jumlah_kg) as total')
            ->whereBetween('tanggal', [$dari, $sampai])
            ->groupBy('pelanggan_id');

        $items = Pelanggan::query()
            ->leftJoinSub($masuk, 'm', 'm.pelanggan_id', '=', 'pelanggan.id')
            ->leftJoinSub($keluar, 'k', 'k.pelanggan_id', '=', 'pelanggan.id')
            ->orderByDesc('pelanggan.saldo_kg')
            ->orderBy('pelanggan.nama')
            ->get([
                'pelanggan.id', 'pelanggan.nama', 'pelanggan.tipe_pelanggan', 'pelanggan.saldo_kg',
                DB::raw('coalesce(m.total, 0) as masuk'),
                DB::raw('coalesce(k.total, 0) as keluar'),
            ])
            ->map(fn ($p) => [
                'pelanggan_id' => (int) $p->id,
                'label' => $p->nama,
                'tipe_pelanggan' => $p->tipe_pelanggan,
                'masuk' => round((float) $p->masuk, 2),
                'keluar' => round((float) $p->keluar, 2),
                'saldo' => round((float) $p->saldo_kg, 2),
            ])
            ->all();

        return ApiResponse::sukses('Laporan per pelanggan', $this->bungkus($items, 'kg', [
            'jumlah_pelanggan' => count($items),
            'total_masuk_kg' => $this->jumlah($items, 'masuk'),
            'total_keluar_kg' => $this->jumlah($items, 'keluar'),
            'total_saldo_kg' => $this->jumlah($items, 'saldo'),
        ]));
    }

    // GET /api/laporan/saldo_beras?dari=&sampai=
    public function saldoBeras(LaporanPeriodeRequest $request): JsonResponse
    {
        [$dari, $sampai] = $request->rentang();
        $items = [];

        $titip = Pelanggan::query()
            ->selectRaw('tipe_pelanggan, sum(saldo_kg) as saldo')
            ->groupBy('tipe_pelanggan')
            ->pluck('saldo', 'tipe_pelanggan');

        $labelTipe = [
            'petani' => 'Titip petani',
            'pengepul' => 'Titip pengepul',
            'milik_huller' => 'Milik huller',
        ];

        foreach ($labelTipe as $tipe => $label) {
            $masuk = (float) PadiMasuk::query()
                ->join('pelanggan', 'pelanggan.id', '=', 'padi_masuk.pelanggan_id')
                ->where('pelanggan.tipe_pelanggan', $tipe)
                ->where('padi_masuk.status_transaksi', '!=', PadiMasuk::STATUS_VOID)
                ->whereBetween('padi_masuk.tanggal', [$dari, $sampai])
                ->sum('padi_masuk.berat_basah_kg');

            $keluar = (float) PengambilanBeras::query()
                ->join('pelanggan', 'pelanggan.id', '=', 'pengambilan_beras.pelanggan_id')
                ->where('pelanggan.tipe_pelanggan', $tipe)
                ->whereBetween('pengambilan_beras.tanggal', [$dari, $sampai])
                ->sum('pengambilan_beras.jumlah_kg');

            $items[] = [
                'label' => $label,
                'tipe' => $tipe,
                'masuk' => round($masuk, 2),
                'keluar' => round($keluar, 2),
                'saldo' => round((float) ($titip[$tipe] ?? 0), 2),
            ];
        }

        $stok = StokUpahHuller::query()->pluck('saldo_kg', 'kunci');
        $labelKunci = [
            StokUpahHuller::KUNCI_OWNER => 'Upah owner',
            StokUpahHuller::KUNCI_OPERATOR => 'Hak operator',
        ];

        foreach ($labelKunci as $kunci => $label) {
            $mutasi = MutasiStokUpah::query()
                ->join('stok_upah_huller', 'stok_upah_huller.id', '=', 'mutasi_stok_upah.stok_upah_huller_id')
                ->where('stok_upah_huller.kunci', $kunci)
                ->whereBetween('mutasi_stok_upah.created_at', [$dari.' 00:00:00', $sampai.' 23:59:59'])
                ->selectRaw('sum(case when jumlah_kg > 0 then jumlah_kg else 0 end) as masuk, sum(case when jumlah_kg < 0 then abs(jumlah_kg) else 0 end) as keluar')
                ->first();

            $items[] = [
                'label' => $label,
                'tipe' => $kunci,
                'masuk' => round((float) ($mutasi?->masuk ?? 0), 2),
                'keluar' => round((float) ($mutasi?->keluar ?? 0), 2),
                'saldo' => round((float) ($stok[$kunci] ?? 0), 2),
            ];
        }

        return ApiResponse::sukses('Laporan saldo beras', $this->bungkus($items, 'kg', [
            'total_saldo_kg' => $this->jumlah($items, 'saldo'),
        ]));
    }

    // GET /api/laporan/produksi?dari=&sampai=
    public function produksi(LaporanPeriodeRequest $request): JsonResponse
    {
        [$dari, $sampai] = $request->rentang();

        $items = HasilGiling::query()
            ->join('padi_masuk', 'padi_masuk.id', '=', 'hasil_giling.padi_masuk_id')
            ->join('kelas_padi', 'kelas_padi.id', '=', 'padi_masuk.kelas_padi_id')
            ->leftJoin('penjemuran', 'penjemuran.padi_masuk_id', '=', 'padi_masuk.id')
            ->whereBetween('hasil_giling.tanggal_giling', [$dari, $sampai])
            ->selectRaw('kelas_padi.id, kelas_padi.nama_kelas, count(*) as jumlah_transaksi,
                sum(padi_masuk.berat_basah_kg) as berat_basah_kg,
                sum(coalesce(penjemuran.berat_kering_kg, padi_masuk.berat_kering_kg, 0)) as berat_kering_kg,
                sum(hasil_giling.berat_beras_bersih_kg) as beras_bersih_kg,
                round(avg(hasil_giling.rendemen_persen), 2) as rendemen_rata_rata_persen')
            ->groupBy('kelas_padi.id', 'kelas_padi.nama_kelas')
            ->orderBy('kelas_padi.nama_kelas')
            ->get()
            ->map(fn ($k) => [
                'kelas_padi_id' => (int) $k->id,
                'label' => $k->nama_kelas,
                'jumlah_transaksi' => (int) $k->jumlah_transaksi,
                'masuk' => round((float) $k->berat_basah_kg, 2),
                'keluar' => round((float) $k->beras_bersih_kg, 2),
                'saldo' => round((float) $k->berat_kering_kg, 2),
                'rendemen_rata_rata_persen' => round((float) $k->rendemen_rata_rata_persen, 2),
            ])
            ->all();

        return ApiResponse::sukses('Laporan produksi per kelas padi', $this->bungkus($items, 'kg', [
            'jumlah_transaksi' => array_sum(array_column($items, 'jumlah_transaksi')),
            'berat_basah_kg' => $this->jumlah($items, 'masuk'),
            'berat_kering_kg' => $this->jumlah($items, 'saldo'),
            'beras_bersih_kg' => $this->jumlah($items, 'keluar'),
            'rendemen_rata_rata_persen' => count($items) > 0
                ? round(array_sum(array_column($items, 'rendemen_rata_rata_persen')) / count($items), 2)
                : 0,
        ]));
    }

    // GET /api/laporan/hak-operator?dari=&sampai=
    public function hakOperator(LaporanPeriodeRequest $request): JsonResponse
    {
        [$dari, $sampai] = $request->rentang();

        $items = HasilGiling::query()
            ->join('users', 'users.id', '=', 'hasil_giling.operator_id')
            ->whereBetween('hasil_giling.tanggal_giling', [$dari, $sampai])
            ->selectRaw('users.id, users.nama, count(*) as jumlah_transaksi,
                sum(hasil_giling.hak_operator_kg) as hak_operator_kg,
                sum(hasil_giling.berat_beras_bersih_kg) as beras_bersih_kg')
            ->groupBy('users.id', 'users.nama')
            ->orderBy('users.nama')
            ->get()
            ->map(fn ($o) => [
                'operator_id' => (int) $o->id,
                'label' => $o->nama,
                'jumlah_transaksi' => (int) $o->jumlah_transaksi,
                'masuk' => round((float) $o->hak_operator_kg, 2),
                'keluar' => 0.0,
                'saldo' => round((float) $o->hak_operator_kg, 2),
                'beras_bersih_kg' => round((float) $o->beras_bersih_kg, 2),
            ])
            ->all();

        $saldoStok = (float) StokUpahHuller::where('kunci', StokUpahHuller::KUNCI_OPERATOR)->value('saldo_kg');

        return ApiResponse::sukses('Laporan hak operator', $this->bungkus($items, 'kg', [
            'jumlah_transaksi' => array_sum(array_column($items, 'jumlah_transaksi')),
            'total_hak_operator_kg' => $this->jumlah($items, 'masuk'),
            'saldo_stok_hak_operator_kg' => round($saldoStok, 2),
        ]));
    }

    // GET /api/laporan/keuangan?dari=&sampai=
    public function keuangan(LaporanPeriodeRequest $request): JsonResponse
    {
        [$dari, $sampai] = $request->rentang();

        $penjualan = Penjualan::query()
            ->whereBetween('tanggal', [$dari, $sampai])
            ->orderBy('tanggal')
            ->get(['tanggal', 'berat_kg', 'total_kas']);

        $perTanggal = [];
        foreach ($penjualan as $p) {
            $kunci = $p->tanggal->toDateString();
            $perTanggal[$kunci] ??= ['pendapatan_rp' => 0.0, 'berat_terjual_kg' => 0.0, 'jumlah_transaksi' => 0];
            $perTanggal[$kunci]['pendapatan_rp'] += (float) $p->total_kas;
            $perTanggal[$kunci]['berat_terjual_kg'] += (float) $p->berat_kg;
            $perTanggal[$kunci]['jumlah_transaksi']++;
        }

        ksort($perTanggal);
        $akumulasi = 0.0;
        $items = [];
        foreach ($perTanggal as $tanggal => $row) {
            $akumulasi += $row['pendapatan_rp'];
            $items[] = [
                'label' => Carbon::parse($tanggal)->translatedFormat('d M Y'),
                'jumlah_transaksi' => $row['jumlah_transaksi'],
                'berat_terjual_kg' => round($row['berat_terjual_kg'], 2),
                'masuk' => round($row['pendapatan_rp'], 2),
                'keluar' => 0.0,
                'saldo' => round($akumulasi, 2),
            ];
        }

        $totalBerat = array_sum(array_column($items, 'berat_terjual_kg'));
        $totalPendapatan = $akumulasi;

        return ApiResponse::sukses('Laporan keuangan', $this->bungkus($items, 'Rp', [
            'jumlah_transaksi' => array_sum(array_column($items, 'jumlah_transaksi')),
            'total_pendapatan_rp' => round($totalPendapatan, 2),
            'total_berat_terjual_kg' => round($totalBerat, 2),
            'rata_rata_harga_per_kg' => $totalBerat > 0 ? round($totalPendapatan / $totalBerat, 2) : 0,
            'saldo_titip_kg' => round((float) Pelanggan::sum('saldo_kg'), 2),
            'stok_upah_kg' => round((float) StokUpahHuller::sum('saldo_kg'), 2),
        ]));
    }

    private function gabunganPeriode(string $ekspresi, array $rentang, callable $label): array
    {
        [$dari, $sampai] = $rentang;

        $masuk = PadiMasuk::query()
            ->selectRaw($ekspresi.' as periode, sum(berat_basah_kg) as total')
            ->where('status_transaksi', '!=', PadiMasuk::STATUS_VOID)
            ->whereBetween('tanggal', [$dari, $sampai])
            ->groupBy('periode')
            ->pluck('total', 'periode');

        $keluar = PengambilanBeras::query()
            ->selectRaw($ekspresi.' as periode, sum(jumlah_kg) as total')
            ->whereBetween('tanggal', [$dari, $sampai])
            ->groupBy('periode')
            ->pluck('total', 'periode');

        $penjualan = Penjualan::query()
            ->selectRaw($ekspresi.' as periode, sum(berat_kg) as total')
            ->whereBetween('tanggal', [$dari, $sampai])
            ->groupBy('periode')
            ->pluck('total', 'periode');

        $periode = collect([...$masuk->keys(), ...$keluar->keys(), ...$penjualan->keys()])
            ->unique()
            ->sort()
            ->values();

        return $periode->map(function (string $kunci) use ($masuk, $keluar, $penjualan, $label) {
            $m = round((float) ($masuk[$kunci] ?? 0), 2);
            $k = round((float) ($keluar[$kunci] ?? 0) + (float) ($penjualan[$kunci] ?? 0), 2);

            return [
                'label' => $label($kunci),
                'masuk' => $m,
                'keluar' => $k,
                'saldo' => round($m - $k, 2),
            ];
        })->all();
    }

    private function bungkus(array $items, string $satuan, array $ringkasan): array
    {
        return [
            'items' => $items,
            'satuan' => $satuan,
            'ringkasan' => $ringkasan,
            'meta' => ['total' => count($items)],
        ];
    }

    private function jumlah(array $items, string $kolom): float
    {
        return round(array_sum(array_column($items, $kolom)), 2);
    }
}
