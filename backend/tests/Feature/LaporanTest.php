<?php

namespace Tests\Feature;

use App\Models\HasilGiling;
use App\Models\KelasPadi;
use App\Models\PadiMasuk;
use App\Models\Pelanggan;
use App\Models\PengambilanBeras;
use App\Models\Penjualan;
use App\Models\StokUpahHuller;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class LaporanTest extends TestCase
{
    use RefreshDatabase;

    private User $owner;

    private User $operator;

    private KelasPadi $kelas;

    protected function setUp(): void
    {
        parent::setUp();

        $this->owner = User::create([
            'nama' => 'Pak Abang', 'username' => 'owner1', 'password' => 'rahasia123',
            'role' => 'owner', 'aktif' => true,
        ]);
        $this->operator = User::create([
            'nama' => 'Operator Satu', 'username' => 'operator1', 'password' => 'rahasia123',
            'role' => 'operator', 'aktif' => true,
        ]);
        $this->kelas = KelasPadi::create(['nama_kelas' => 'Premium']);
    }

    private function dataUji(): void
    {
        $petani = Pelanggan::create(['nama' => 'Pak Budi', 'tipe_pelanggan' => 'petani', 'saldo_kg' => 285]);
        $pengepul = Pelanggan::create(['nama' => 'Toko Jaya', 'tipe_pelanggan' => 'pengepul', 'saldo_kg' => 0]);

        PadiMasuk::create([
            'tanggal' => '2026-12-10', 'pelanggan_id' => $petani->id, 'kelas_padi_id' => $this->kelas->id,
            'berat_basah_kg' => 500, 'berat_kering_kg' => 400, 'persen_susut' => 20,
            'status_transaksi' => PadiMasuk::STATUS_SELESAI_GILING,
        ]);
        PadiMasuk::create([
            'tanggal' => '2026-12-11', 'pelanggan_id' => $pengepul->id, 'kelas_padi_id' => $this->kelas->id,
            'berat_basah_kg' => 200, 'status_transaksi' => PadiMasuk::STATUS_VOID,
        ]);

        PengambilanBeras::create([
            'pelanggan_id' => $petani->id, 'tanggal' => '2026-12-12',
            'jumlah_kg' => 15, 'dibuat_oleh' => $this->owner->id,
        ]);
        Penjualan::create([
            'tanggal' => '2026-12-12', 'pembeli' => 'Toko Jaya', 'berat_kg' => 100,
            'harga_per_kg' => 8000, 'total_kas' => 800000, 'dibuat_oleh' => $this->owner->id,
        ]);

        HasilGiling::create([
            'padi_masuk_id' => PadiMasuk::where('tanggal', '2026-12-10')->value('id'),
            'tanggal_giling' => '2026-12-11', 'berat_beras_bersih_kg' => 300,
            'operator_id' => $this->operator->id, 'persen_upah' => 5, 'persen_hak_operator' => 5,
            'upah_kotor_kg' => 15, 'hak_operator_kg' => 0.75, 'upah_owner_kg' => 14.25,
            'bagian_pelanggan_kg' => 285, 'rendemen_persen' => 75,
        ]);

        StokUpahHuller::where('kunci', StokUpahHuller::KUNCI_OWNER)->update(['saldo_kg' => 14.25]);
        StokUpahHuller::where('kunci', StokUpahHuller::KUNCI_OPERATOR)->update(['saldo_kg' => 0.75]);
    }

    public function test_laporan_membutuhkan_owner(): void
    {
        $this->getJson('/api/laporan/harian')->assertStatus(401);

        Sanctum::actingAs($this->operator);

        foreach (['harian', 'bulanan', 'pelanggan', 'saldo_beras', 'produksi', 'hak-operator', 'keuangan'] as $jenis) {
            $this->getJson("/api/laporan/$jenis")->assertStatus(403);
        }
    }

    public function test_validasi_periode(): void
    {
        Sanctum::actingAs($this->owner);

        $this->getJson('/api/laporan/harian?dari=2026-12-20&sampai=2026-12-01')
            ->assertStatus(422)->assertJsonPath('errors.0.field', 'sampai');
        $this->getJson('/api/laporan/bulanan?dari=12-01-2026')
            ->assertStatus(422)->assertJsonPath('errors.0.field', 'dari');
    }

    public function test_laporan_harian_dan_bulanan(): void
    {
        Sanctum::actingAs($this->owner);
        $this->dataUji();

        $this->getJson('/api/laporan/harian?dari=2026-12-01&sampai=2026-12-31')
            ->assertOk()
            ->assertJsonPath('data.meta.total', 2)
            ->assertJsonPath('data.satuan', 'kg')
            ->assertJsonPath('data.items.0.masuk', 500)
            ->assertJsonPath('data.items.0.keluar', 0)
            ->assertJsonPath('data.items.1.masuk', 0)
            ->assertJsonPath('data.items.1.keluar', 115)
            ->assertJsonPath('data.ringkasan.total_masuk_kg', 500)
            ->assertJsonPath('data.ringkasan.total_keluar_kg', 115);

        $this->getJson('/api/laporan/bulanan?dari=2026-01-01&sampai=2026-12-31')
            ->assertOk()
            ->assertJsonPath('data.meta.total', 1)
            ->assertJsonPath('data.items.0.masuk', 500)
            ->assertJsonPath('data.items.0.keluar', 115);
    }

    public function test_laporan_pelanggan_dan_saldo_beras(): void
    {
        Sanctum::actingAs($this->owner);
        $this->dataUji();

        $this->getJson('/api/laporan/pelanggan?dari=2026-12-01&sampai=2026-12-31')
            ->assertOk()
            ->assertJsonPath('data.meta.total', 2)
            ->assertJsonPath('data.items.0.label', 'Pak Budi')
            ->assertJsonPath('data.items.0.masuk', 500)
            ->assertJsonPath('data.items.0.keluar', 15)
            ->assertJsonPath('data.items.0.saldo', 285)
            ->assertJsonPath('data.items.1.masuk', 0);

        $this->getJson('/api/laporan/saldo_beras?dari=2026-12-01&sampai=2026-12-31')
            ->assertOk()
            ->assertJsonPath('data.meta.total', 5)
            ->assertJsonPath('data.items.0.label', 'Titip petani')
            ->assertJsonPath('data.items.0.saldo', 285)
            ->assertJsonPath('data.items.3.label', 'Upah owner')
            ->assertJsonPath('data.items.3.saldo', 14.25)
            ->assertJsonPath('data.items.4.label', 'Hak operator')
            ->assertJsonPath('data.items.4.saldo', 0.75);
    }

    public function test_laporan_produksi_hak_operator_dan_keuangan(): void
    {
        Sanctum::actingAs($this->owner);
        $this->dataUji();

        $this->getJson('/api/laporan/produksi?dari=2026-12-01&sampai=2026-12-31')
            ->assertOk()
            ->assertJsonPath('data.items.0.label', 'Premium')
            ->assertJsonPath('data.items.0.masuk', 500)
            ->assertJsonPath('data.items.0.keluar', 300)
            ->assertJsonPath('data.items.0.saldo', 400)
            ->assertJsonPath('data.ringkasan.rendemen_rata_rata_persen', 75);

        $this->getJson('/api/laporan/hak-operator?dari=2026-12-01&sampai=2026-12-31')
            ->assertOk()
            ->assertJsonPath('data.items.0.label', 'Operator Satu')
            ->assertJsonPath('data.items.0.masuk', 0.75)
            ->assertJsonPath('data.ringkasan.saldo_stok_hak_operator_kg', 0.75);

        $this->getJson('/api/laporan/keuangan?dari=2026-12-01&sampai=2026-12-31')
            ->assertOk()
            ->assertJsonPath('data.satuan', 'Rp')
            ->assertJsonPath('data.items.0.masuk', 800000)
            ->assertJsonPath('data.items.0.saldo', 800000)
            ->assertJsonPath('data.ringkasan.total_pendapatan_rp', 800000)
            ->assertJsonPath('data.ringkasan.rata_rata_harga_per_kg', 8000);
    }
}
