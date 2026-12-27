<?php

namespace App\Http\Controllers;

use App\Http\Requests\OpnameStokRequest;
use App\Http\Requests\StokUpahMutasiRequest;
use App\Models\MutasiStokUpah;
use App\Models\StokUpahHuller;
use App\Support\ApiResponse;
use DomainException;
use Illuminate\Http\JsonResponse;
use Illuminate\Support\Facades\DB;

class StokUpahController extends Controller
{
    public function mutasi(StokUpahMutasiRequest $request): JsonResponse
    {
        $validated = $request->validated();
        $limit = (int) ($validated['limit'] ?? 50);

        $query = MutasiStokUpah::query()
            ->with(['stok', 'padiMasuk', 'pembuat'])
            ->join('stok_upah_huller', 'stok_upah_huller.id', '=', 'mutasi_stok_upah.stok_upah_huller_id')
            ->select('mutasi_stok_upah.*')
            ->orderByDesc('mutasi_stok_upah.created_at')
            ->orderByDesc('mutasi_stok_upah.id');

        if (! empty($validated['kunci'])) {
            $query->where('stok_upah_huller.kunci', $validated['kunci']);
        }

        if (! empty($validated['jenis'])) {
            $query->where('mutasi_stok_upah.jenis', $validated['jenis']);
        }

        if (! empty($validated['dari'])) {
            $query->whereDate('mutasi_stok_upah.created_at', '>=', $validated['dari']);
        }

        if (! empty($validated['sampai'])) {
            $query->whereDate('mutasi_stok_upah.created_at', '<=', $validated['sampai']);
        }

        $hasil = $query->paginate($limit);

        $items = collect($hasil->items())->map(fn (MutasiStokUpah $m) => [
            'id' => $m->id,
            'kunci' => $m->stok?->kunci,
            'jenis' => $m->jenis,
            'jumlah_kg' => round((float) $m->jumlah_kg, 2),
            'saldo_sebelum_kg' => round((float) $m->saldo_sebelum_kg, 2),
            'saldo_sesudah_kg' => round((float) $m->saldo_sesudah_kg, 2),
            'keterangan' => $m->keterangan,
            'nomor_transaksi' => $m->padiMasuk?->nomor_transaksi,
            'dibuat_oleh' => $m->pembuat?->nama,
            'created_at' => $m->created_at?->toISOString(),
        ])->all();

        return ApiResponse::sukses('Riwayat mutasi stok upah', [
            'items' => $items,
            'meta' => [
                'page' => $hasil->currentPage(),
                'limit' => $hasil->perPage(),
                'total' => $hasil->total(),
            ],
        ]);
    }

    public function opname(OpnameStokRequest $request): JsonResponse
    {
        $validated = $request->validated();

        try {
            $mutasi = DB::transaction(function () use ($validated, $request) {
                $stok = StokUpahHuller::query()
                    ->where('kunci', $validated['kunci'])
                    ->lockForUpdate()
                    ->firstOrFail();

                $sebelum = round((float) $stok->saldo_kg, 2);
                $sistem = round((float) $validated['saldo_sistem_kg'], 2);
                $fisik = round((float) $validated['stok_fisik_kg'], 2);

                if (abs($sebelum - $sistem) > 0.001) {
                    throw new DomainException('Saldo sistem sudah berubah. Muat ulang stok sebelum opname.');
                }

                $stok->update(['saldo_kg' => $fisik]);

                return MutasiStokUpah::create([
                    'stok_upah_huller_id' => $stok->id,
                    'padi_masuk_id' => null,
                    'jenis' => 'opname',
                    'jumlah_kg' => round($fisik - $sebelum, 2),
                    'saldo_sebelum_kg' => $sebelum,
                    'saldo_sesudah_kg' => $fisik,
                    'keterangan' => $validated['keterangan'] ?? null,
                    'dibuat_oleh' => $request->user()?->id,
                ]);
            });
        } catch (DomainException $e) {
            return ApiResponse::gagal($e->getMessage(), 409);
        }

        return ApiResponse::sukses('Stok opname tersimpan', [
            'id' => $mutasi->id,
            'kunci' => $validated['kunci'],
            'jenis' => 'opname',
            'jumlah_kg' => $mutasi->jumlah_kg,
            'saldo_sebelum_kg' => $mutasi->saldo_sebelum_kg,
            'saldo_sesudah_kg' => $mutasi->saldo_sesudah_kg,
            'keterangan' => $mutasi->keterangan,
            'created_at' => $mutasi->created_at?->toISOString(),
        ], 201);
    }
}
