<?php

namespace App\Http\Controllers;

use App\Models\Pelanggan;
use App\Support\ApiResponse;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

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
}
