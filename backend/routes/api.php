<?php

use App\Http\Controllers\AuthController;
use App\Http\Controllers\BagiHasilController;
use App\Http\Controllers\DashboardController;
use App\Http\Controllers\KelasPadiController;
use App\Http\Controllers\LaporanController;
use App\Http\Controllers\OperatorController;
use App\Http\Controllers\PadiMasukController;
use App\Http\Controllers\PelangganController;
use App\Http\Controllers\PengambilanController;
use App\Http\Controllers\PengaturanController;
use App\Http\Controllers\PenjemuranController;
use App\Http\Controllers\PenjualanController;
use App\Http\Controllers\StokUpahController;
use App\Support\ApiResponse;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Route;

// Alamat uji: cek server dan database hidup  ->  GET /api/health
Route::get('/health', function () {
    try {
        DB::select('select 1');

        return ApiResponse::sukses('ok', ['database' => 'terhubung']);
    } catch (Throwable $e) {
        return ApiResponse::gagal('Database tidak terhubung', 500);
    }
});

// Dibatasi (lihat limiter "login" di AppServiceProvider) agar kata sandi tidak bisa ditebak
Route::post('/login', [AuthController::class, 'login'])->middleware('throttle:login');

// Keluar tetap boleh walau akun sudah dinonaktifkan (tokennya perlu dicabut)
Route::post('/logout', [AuthController::class, 'logout'])->middleware('auth:sanctum');

// Semua route di bawah butuh token Sanctum dan akun yang masih aktif.
Route::middleware(['auth:sanctum', 'aktif'])->group(function () {
    Route::get('/me', [AuthController::class, 'me']);
    Route::get('/dashboard/summary', [DashboardController::class, 'summary']);
    Route::post('/bagi-hasil', [BagiHasilController::class, 'hitung']);

    // Data master pendukung form padi masuk. Operator boleh membaca dan menambah
    // pelanggan baru (tipe petani/pengepul saja); ubah dan hapus tetap khusus owner.
    Route::get('/pelanggan', [PelangganController::class, 'index']);
    Route::post('/pelanggan', [PelangganController::class, 'store']);
    Route::get('/pengaturan', [PengaturanController::class, 'show']);
    Route::get('/kelas-padi', [KelasPadiController::class, 'index']);
});

Route::middleware(['auth:sanctum', 'aktif', 'role:owner'])
    ->prefix('operators')
    ->group(function () {
        Route::get('/', [OperatorController::class, 'index']);
        Route::post('/', [OperatorController::class, 'store']);
        Route::get('/{user}', [OperatorController::class, 'show']);
        Route::put('/{user}', [OperatorController::class, 'update']);
        Route::patch('/{user}', [OperatorController::class, 'update']);
        Route::delete('/{user}', [OperatorController::class, 'destroy']);
    });

// Daftar route modul: tiap modul menambah barisnya di bawah ini

// --- Padi masuk & penjemuran (owner dan operator)
// Operator adalah pengguna utama modul ini, jadi cukup token Sanctum.
Route::middleware(['auth:sanctum', 'aktif'])->group(function () {
    Route::get('/padi-masuk', [PadiMasukController::class, 'index']);
    Route::post('/padi-masuk', [PadiMasukController::class, 'store']);
    Route::get('/padi-masuk/{padiMasuk}', [PadiMasukController::class, 'show']);
    Route::put('/padi-masuk/{padiMasuk}', [PadiMasukController::class, 'update']);
    Route::post('/padi-masuk/{padiMasuk}/void', [PadiMasukController::class, 'void']);
    Route::post('/padi-masuk/{padiMasuk}/selesai-giling', [PadiMasukController::class, 'selesaikanGiling']);
    Route::post('/padi-masuk/{padiMasuk}/hasil-giling', [PadiMasukController::class, 'simpanHasilGiling']);
    Route::get('/padi-masuk/{padiMasuk}/rincian', [PadiMasukController::class, 'rincian']);
    Route::get('/padi-masuk/{padiMasuk}/log', [PadiMasukController::class, 'log']);

    // Penjemuran (frontend Flutter)
    Route::get('/penjemuran', [PenjemuranController::class, 'index']);
    Route::post('/padi-masuk/{padiMasuk}/penjemuran', [PenjemuranController::class, 'store']);
    Route::put('/padi-masuk/{padiMasuk}/penjemuran', [PenjemuranController::class, 'update']);
    Route::post('/penjemuran/{padiMasuk}/mulai', [PenjemuranController::class, 'mulai']);
    Route::post('/penjemuran/{padiMasuk}/selesai', [PenjemuranController::class, 'selesai']);

    // Pengambilan beras oleh pelanggan (sekaligus/berkala, dibatasi saldo)
    Route::get('/pelanggan/{id}/pengambilan', [PengambilanController::class, 'index']);
    Route::post('/pelanggan/{id}/pengambilan', [PengambilanController::class, 'store']);

    // Penjualan ke pengepul
    Route::get('/penjualan', [PenjualanController::class, 'index']);
    Route::post('/penjualan', [PenjualanController::class, 'store']);

    // Laporan
    Route::get('/laporan/belum-ambil', [LaporanController::class, 'belumAmbil']);
});

// Modul di bawah ini butuh token Sanctum + role owner (lihat docs/api/*.md)
Route::middleware(['auth:sanctum', 'aktif', 'role:owner'])->group(function () {
    // --- Pelanggan (feature/be-pelanggann); tambah pelanggan ada di grup atas
    Route::get('/pelanggan/{id}/riwayat-transaksi', [PelangganController::class, 'riwayatTransaksi']);
    Route::get('/pelanggan/{id}', [PelangganController::class, 'show']);
    Route::put('/pelanggan/{id}', [PelangganController::class, 'update']);
    Route::delete('/pelanggan/{id}', [PelangganController::class, 'destroy']);

    // --- Pengaturan & kelas padi (feature/be-pengaturan)
    Route::put('/pengaturan', [PengaturanController::class, 'update']);

    Route::post('/kelas-padi', [KelasPadiController::class, 'store']);
    Route::put('/kelas-padi/{id}', [KelasPadiController::class, 'update']);
    Route::delete('/kelas-padi/{id}', [KelasPadiController::class, 'destroy']);

    // --- Stok upah & stok opname
    Route::get('/stok-upah/mutasi', [StokUpahController::class, 'mutasi']);
    Route::post('/stok-upah/opname', [StokUpahController::class, 'opname']);

    // --- Laporan
    Route::get('/laporan/harian', [LaporanController::class, 'harian']);
    Route::get('/laporan/bulanan', [LaporanController::class, 'bulanan']);
    Route::get('/laporan/pelanggan', [LaporanController::class, 'pelanggan']);
    Route::get('/laporan/saldo_beras', [LaporanController::class, 'saldoBeras']);
    Route::get('/laporan/produksi', [LaporanController::class, 'produksi']);
    Route::get('/laporan/hak-operator', [LaporanController::class, 'hakOperator']);
    Route::get('/laporan/keuangan', [LaporanController::class, 'keuangan']);
});
