<?php

namespace App\Http\Controllers;

use App\Http\Requests\PengambilanBerasRequest;
use App\Models\Pelanggan;
use App\Models\PengambilanBeras;
use App\Services\KeuanganService;
use App\Support\ApiResponse;
use DomainException;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class PengambilanController extends Controller
{
    public function __construct(private readonly KeuanganService $service) {}

    // GET /api/pelanggan/{id}/pengambilan
    public function index(Request $request, string $id): JsonResponse
    {
        $pelanggan = Pelanggan::findOrFail($id);
        $limit = min(max((int) $request->query('limit', 10), 1), 100);

        $hasil = PengambilanBeras::query()
            ->where('pelanggan_id', $pelanggan->id)
            ->with('pelanggan')
            ->orderByDesc('tanggal')
            ->orderByDesc('id')
            ->paginate($limit);

        return ApiResponse::sukses('Riwayat pengambilan beras', [
            'pelanggan' => $pelanggan->only(['id', 'nama', 'kontak', 'tipe_pelanggan', 'saldo_kg']),
            'items' => collect($hasil->items())
                ->map(fn (PengambilanBeras $a) => $this->service->formatPengambilan($a))
                ->values()->all(),
            'meta' => [
                'page' => $hasil->currentPage(),
                'limit' => $hasil->perPage(),
                'total' => $hasil->total(),
            ],
        ]);
    }

    // POST /api/pelanggan/{id}/pengambilan
    public function store(PengambilanBerasRequest $request, string $id): JsonResponse
    {
        $pelanggan = Pelanggan::findOrFail($id);

        try {
            $ambil = $this->service->ambilBeras($pelanggan, $request->validated(), $request->user());
        } catch (DomainException $e) {
            return ApiResponse::gagal($e->getMessage(), 409);
        }

        $pelanggan->refresh();

        return ApiResponse::sukses('Pengambilan beras berhasil dicatat', [
            'pengambilan' => $this->service->formatPengambilan($ambil),
            'saldo_pelanggan' => $pelanggan->only(['id', 'nama', 'saldo_kg']),
        ], 201);
    }
}
