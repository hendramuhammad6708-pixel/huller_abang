<?php

namespace App\Http\Controllers;

use App\Http\Requests\PenjualanRequest;
use App\Models\Penjualan;
use App\Services\KeuanganService;
use App\Support\ApiResponse;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class PenjualanController extends Controller
{
    public function __construct(private readonly KeuanganService $service) {}

    // GET /api/penjualan?dari=&sampai=&page=&limit=
    public function index(Request $request): JsonResponse
    {
        $data = $request->validate([
            'dari' => ['nullable', 'date_format:Y-m-d'],
            'sampai' => ['nullable', 'date_format:Y-m-d', 'after_or_equal:dari'],
            'page' => ['nullable', 'integer', 'min:1'],
            'limit' => ['nullable', 'integer', 'min:1', 'max:100'],
        ], [
            'sampai.after_or_equal' => 'Tanggal sampai tidak boleh sebelum tanggal dari',
        ]);

        $query = Penjualan::query();

        if (! empty($data['dari'])) {
            $query->whereDate('tanggal', '>=', $data['dari']);
        }
        if (! empty($data['sampai'])) {
            $query->whereDate('tanggal', '<=', $data['sampai']);
        }

        $totalKas = (float) (clone $query)->sum('total_kas');
        $totalBerat = (float) (clone $query)->sum('berat_kg');

        $hasil = $query->orderByDesc('tanggal')->orderByDesc('id')
            ->paginate((int) ($data['limit'] ?? 10));

        return ApiResponse::sukses('Daftar penjualan', [
            'items' => collect($hasil->items())
                ->map(fn (Penjualan $j) => $this->service->formatPenjualan($j))
                ->values()->all(),
            'meta' => [
                'page' => $hasil->currentPage(),
                'limit' => $hasil->perPage(),
                'total' => $hasil->total(),
                'total_berat_kg' => $totalBerat,
                'total_kas' => $totalKas,
            ],
        ]);
    }

    // POST /api/penjualan
    public function store(PenjualanRequest $request): JsonResponse
    {
        $jual = $this->service->jual($request->validated(), $request->user());

        return ApiResponse::sukses('Penjualan berhasil dicatat', $this->service->formatPenjualan($jual), 201);
    }
}
