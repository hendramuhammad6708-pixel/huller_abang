<?php

namespace App\Http\Controllers;

use App\Http\Requests\KelasPadiRequest;
use App\Models\KelasPadi;
use App\Support\ApiResponse;
use Illuminate\Database\QueryException;
use Illuminate\Support\Facades\DB;

class KelasPadiController extends Controller
{
    // GET /api/kelas-padi (master kecil: seluruh data dikirim + meta.total)
    public function index()
    {
        $items = KelasPadi::orderBy('nama_kelas')->get(['id', 'nama_kelas', 'jenis_beras', 'rendemen_persen']);

        $hasilGiling = DB::table('hasil_giling')
            ->join('padi_masuk', 'padi_masuk.id', '=', 'hasil_giling.padi_masuk_id')
            ->selectRaw('padi_masuk.kelas_padi_id, AVG(hasil_giling.rendemen_persen) as rerata_rendemen_persen, COUNT(*) as jumlah_giling')
            ->whereNotNull('hasil_giling.rendemen_persen')
            ->groupBy('padi_masuk.kelas_padi_id')
            ->get()
            ->keyBy('kelas_padi_id');

        $items = $items->map(function (KelasPadi $kelas) use ($hasilGiling) {
            $ringkas = $hasilGiling->get($kelas->id);

            return [
                'id' => $kelas->id,
                'nama_kelas' => $kelas->nama_kelas,
                'jenis_beras' => $kelas->jenis_beras ?? [],
                'rendemen_persen' => $kelas->rendemen_persen,
                'rerata_rendemen_aktual_persen' => $ringkas ? round((float) $ringkas->rerata_rendemen_persen, 2) : null,
                'jumlah_giling' => $ringkas ? (int) $ringkas->jumlah_giling : 0,
            ];
        })->values();

        return ApiResponse::sukses('Daftar kelas padi', [
            'items' => $items,
            'meta' => ['total' => $items->count()],
        ]);
    }

    // POST /api/kelas-padi
    public function store(KelasPadiRequest $request)
    {
        $kelas = KelasPadi::create($request->validated());

        return ApiResponse::sukses('Kelas padi berhasil ditambahkan', $kelas->only(['id', 'nama_kelas', 'jenis_beras', 'rendemen_persen']), 201);
    }

    // PUT /api/kelas-padi/{id}
    public function update(KelasPadiRequest $request, string $id)
    {
        $kelas = KelasPadi::findOrFail($id);
        $kelas->update($request->validated());

        return ApiResponse::sukses('Kelas padi berhasil diubah', $kelas->only(['id', 'nama_kelas', 'jenis_beras', 'rendemen_persen']));
    }

    // DELETE /api/kelas-padi/{id}
    public function destroy(string $id)
    {
        $kelas = KelasPadi::findOrFail($id);

        try {
            $kelas->delete();
        } catch (QueryException $e) {
            // Tabel padi_masuk memakai foreign key restrict ke kelas_padi
            if ((string) $e->getCode() === '23000') {
                return ApiResponse::gagal(
                    'Kelas padi tidak bisa dihapus karena sudah dipakai data padi masuk',
                    409
                );
            }
            throw $e;
        }

        return ApiResponse::sukses('Kelas padi berhasil dihapus', null);
    }
}
