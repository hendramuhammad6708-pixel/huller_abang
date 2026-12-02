<?php

namespace Tests\Feature;

use App\Models\KelasPadi;
use App\Models\PadiMasuk;
use App\Models\Pelanggan;
use App\Models\StokUpahHuller;
use App\Models\User;
use Database\Seeders\PengaturanSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class HasilGilingTest extends TestCase
{
    use RefreshDatabase;

    private User $operator;

    private Pelanggan $pelanggan;

    private KelasPadi $kelas;

    protected function setUp(): void
    {
        parent::setUp();
        $this->seed(PengaturanSeeder::class);

        $this->operator = User::create([
            'nama' => 'Operator Satu',
            'username' => 'operator1',
            'password' => 'rahasia123',
            'role' => 'operator',
            'aktif' => true,
        ]);
        Sanctum::actingAs($this->operator);

        $this->pelanggan = Pelanggan::create(['nama' => 'Pak Budi', 'tipe_pelanggan' => 'petani']);
        $this->kelas = KelasPadi::create(['nama_kelas' => 'Premium']);
    }

    private function padiSiapGiling(array $ubah = []): PadiMasuk
    {
        return PadiMasuk::create(array_merge([
            'tanggal' => now()->subDays(5)->toDateString(),
            'pelanggan_id' => $this->pelanggan->id,
            'kelas_padi_id' => $this->kelas->id,
            'berat_basah_kg' => 1300,
            'berat_kering_kg' => 1000,
            'persen_susut' => 23.08,
            'status_transaksi' => PadiMasuk::STATUS_SIAP_GILING,
        ], $ubah));
    }

    private function payload(array $ubah = []): array
    {
        return array_merge([
            'tanggal' => now()->toDateString(),
            'berat_beras_bersih_kg' => 650,
            'operator_id' => $this->operator->id,
            'catatan' => 'Giling pagi',
        ], $ubah);
    }

    public function test_simpan_hasil_giling_sukses_dan_mutasi_tercatat(): void
    {
        $padi = $this->padiSiapGiling();

        $respons = $this->postJson("/api/padi-masuk/{$padi->id}/hasil-giling", $this->payload())
            ->assertCreated()
            ->assertJsonPath('success', true)
            ->assertJsonPath('data.status', 'selesai_giling')
            ->assertJsonPath('data.hasil_giling.berat_beras_bersih_kg', 650)
            ->assertJsonPath('data.hasil_giling.operator.id', $this->operator->id)
            ->assertJsonPath('data.berat_bersih_kg', 650)
            ->assertJsonPath('data.rendemen_persen', 65)
            ->assertJsonPath('data.bagian_pelanggan_kg', 617.5)
            ->assertJsonPath('data.upah_kotor_kg', 32.5)
            ->assertJsonPath('data.hak_operator_kg', 1.63)
            ->assertJsonPath('data.upah_owner_kg', 30.87);

        $this->assertDatabaseHas('hasil_giling', [
            'padi_masuk_id' => $padi->id,
            'berat_beras_bersih_kg' => 650.00,
            'upah_kotor_kg' => 32.50,
            'hak_operator_kg' => 1.63,
            'upah_owner_kg' => 30.87,
            'bagian_pelanggan_kg' => 617.50,
            'rendemen_persen' => 65.00,
        ]);

        $this->assertDatabaseHas('pelanggan', ['id' => $this->pelanggan->id, 'saldo_kg' => 617.50]);
        $this->assertDatabaseHas('stok_upah_huller', ['kunci' => StokUpahHuller::KUNCI_OWNER, 'saldo_kg' => 30.87]);
        $this->assertDatabaseHas('stok_upah_huller', ['kunci' => StokUpahHuller::KUNCI_OPERATOR, 'saldo_kg' => 1.63]);

        $this->assertDatabaseHas('mutasi_saldo_pelanggan', [
            'pelanggan_id' => $this->pelanggan->id,
            'padi_masuk_id' => $padi->id,
            'jumlah_kg' => 617.50,
            'saldo_sebelum_kg' => 0,
            'saldo_sesudah_kg' => 617.50,
        ]);
        $this->assertDatabaseCount('mutasi_stok_upah', 2);
        $this->assertDatabaseHas('log_padi_masuk', ['padi_masuk_id' => $padi->id, 'aksi' => 'hasil_giling']);

        $respons->assertJsonPath('data.tanggal_selesai_giling', now()->toDateString());
    }

    public function test_status_salah_ditolak_422(): void
    {
        $padi = $this->padiSiapGiling(['status_transaksi' => PadiMasuk::STATUS_DIJEMUR]);

        $this->postJson("/api/padi-masuk/{$padi->id}/hasil-giling", $this->payload())
            ->assertStatus(422)
            ->assertJsonPath('success', false)
            ->assertJsonFragment(['field' => 'padi_masuk']);

        $this->assertDatabaseCount('hasil_giling', 0);
    }

    public function test_input_ganda_ditolak_422(): void
    {
        $padi = $this->padiSiapGiling();

        $this->postJson("/api/padi-masuk/{$padi->id}/hasil-giling", $this->payload())->assertCreated();
        $this->postJson("/api/padi-masuk/{$padi->id}/hasil-giling", $this->payload())
            ->assertStatus(422)
            ->assertJsonFragment(['field' => 'padi_masuk']);

        $this->assertDatabaseCount('hasil_giling', 1);
        $this->assertDatabaseCount('mutasi_saldo_pelanggan', 1);
    }

    public function test_validasi_gagal(): void
    {
        $padi = $this->padiSiapGiling();

        $this->postJson("/api/padi-masuk/{$padi->id}/hasil-giling", [])
            ->assertStatus(422)
            ->assertJsonFragment(['field' => 'tanggal'])
            ->assertJsonFragment(['field' => 'berat_beras_bersih_kg']);

        $this->postJson("/api/padi-masuk/{$padi->id}/hasil-giling", $this->payload(['berat_beras_bersih_kg' => 0]))
            ->assertStatus(422)->assertJsonPath('errors.0.field', 'berat_beras_bersih_kg');

        $this->postJson("/api/padi-masuk/{$padi->id}/hasil-giling", $this->payload(['operator_id' => 99999]))
            ->assertStatus(422)->assertJsonPath('errors.0.field', 'operator_id');
    }

    public function test_rollback_saat_mutasi_gagal(): void
    {
        $padi = $this->padiSiapGiling();
        // Hapus baris stok agar mutasi stok gagal di dalam transaksi
        DB::table('stok_upah_huller')->where('kunci', StokUpahHuller::KUNCI_OWNER)->delete();

        // firstOrFail pada stok yang sengaja dihapus memunculkan 404; yang penting transaksi rollback.
        $this->postJson("/api/padi-masuk/{$padi->id}/hasil-giling", $this->payload())
            ->assertStatus(404);

        $this->assertDatabaseCount('hasil_giling', 0);
        $this->assertDatabaseCount('mutasi_saldo_pelanggan', 0);
        $this->assertDatabaseCount('mutasi_stok_upah', 0);
        $this->assertDatabaseHas('padi_masuk', ['id' => $padi->id, 'status_transaksi' => PadiMasuk::STATUS_SIAP_GILING]);
        $this->assertDatabaseHas('pelanggan', ['id' => $this->pelanggan->id, 'saldo_kg' => 0]);
    }

    public function test_otorisasi_memerlukan_token(): void
    {
        $padi = $this->padiSiapGiling();
        $this->app['auth']->forgetGuards();

        $this->postJson("/api/padi-masuk/{$padi->id}/hasil-giling", $this->payload())
            ->assertStatus(401);
    }

    public function test_endpoint_rincian_menampilkan_data_lengkap(): void
    {
        $padi = $this->padiSiapGiling();
        $this->postJson("/api/padi-masuk/{$padi->id}/hasil-giling", $this->payload())->assertCreated();

        $this->getJson("/api/padi-masuk/{$padi->id}/rincian")
            ->assertOk()
            ->assertJsonPath('data.transaksi.nomor_transaksi', $padi->fresh()->nomor_transaksi)
            ->assertJsonPath('data.berat.berat_basah_kg', 1300)
            ->assertJsonPath('data.berat.rendemen_persen', 65)
            ->assertJsonPath('data.hasil_giling.berat_beras_bersih_kg', 650)
            ->assertJsonPath('data.hasil_giling.rendemen_persen', 65)
            ->assertJsonPath('data.perhitungan_upah.upah_kotor_kg', 32.5)
            ->assertJsonPath('data.perhitungan_upah.hak_operator_kg', 1.63)
            ->assertJsonPath('data.perhitungan_upah.upah_owner_kg', 30.87)
            ->assertJsonPath('data.perhitungan_upah.bagian_pelanggan_kg', 617.5)
            ->assertJsonPath('data.saldo_pelanggan.sebelum_kg', 0)
            ->assertJsonPath('data.saldo_pelanggan.sesudah_kg', 617.5)
            ->assertJsonPath('data.stok_upah.upah_owner.bertambah_kg', 30.87)
            ->assertJsonPath('data.stok_upah.hak_operator.bertambah_kg', 1.63)
            ->assertJsonStructure(['data' => ['riwayat_status' => [['aksi', 'keterangan']]]]);
    }

    public function test_void_setelah_selesai_giling_tetap_ditolak(): void
    {
        $padi = $this->padiSiapGiling();
        $this->postJson("/api/padi-masuk/{$padi->id}/hasil-giling", $this->payload())->assertCreated();

        $this->postJson("/api/padi-masuk/{$padi->id}/void", ['alasan' => 'Salah input'])
            ->assertStatus(409);
    }
}
