<?php

namespace Tests\Feature;

use App\Models\MutasiStokUpah;
use App\Models\StokUpahHuller;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class StokUpahTest extends TestCase
{
    use RefreshDatabase;

    private function buatOwner(): User
    {
        return User::create([
            'nama' => 'Pak Abang',
            'username' => 'owner_'.random_int(1, 999999),
            'password' => 'rahasia123',
            'role' => 'owner',
            'aktif' => true,
        ]);
    }

    private function stok(string $kunci, float $saldo): StokUpahHuller
    {
        $stok = StokUpahHuller::where('kunci', $kunci)->firstOrFail();
        $stok->update(['saldo_kg' => $saldo]);

        return $stok;
    }

    public function test_endpoint_membutuhkan_owner(): void
    {
        $this->getJson('/api/stok-upah/mutasi')->assertStatus(401);
        $this->postJson('/api/stok-upah/opname', [])->assertStatus(401);

        Sanctum::actingAs(User::create([
            'nama' => 'Operator Satu',
            'username' => 'operator_'.random_int(1, 999999),
            'password' => 'rahasia123',
            'role' => 'operator',
            'aktif' => true,
        ]));

        $this->getJson('/api/stok-upah/mutasi')->assertStatus(403);
        $this->postJson('/api/stok-upah/opname', [])->assertStatus(403);
    }

    public function test_mutasi_menampilkan_saldo_filter_dan_paginasi(): void
    {
        $owner = $this->buatOwner();
        Sanctum::actingAs($owner);
        $ownerStok = $this->stok(StokUpahHuller::KUNCI_OWNER, 100);
        $operatorStok = $this->stok(StokUpahHuller::KUNCI_OPERATOR, 20);

        MutasiStokUpah::create([
            'stok_upah_huller_id' => $ownerStok->id,
            'jenis' => 'hasil_giling',
            'jumlah_kg' => 100,
            'saldo_sebelum_kg' => 0,
            'saldo_sesudah_kg' => 100,
            'keterangan' => 'Dari hasil giling',
            'dibuat_oleh' => $owner->id,
        ]);
        MutasiStokUpah::create([
            'stok_upah_huller_id' => $operatorStok->id,
            'jenis' => 'opname',
            'jumlah_kg' => -2.5,
            'saldo_sebelum_kg' => 22.5,
            'saldo_sesudah_kg' => 20,
            'keterangan' => 'Karung bocor',
            'dibuat_oleh' => $owner->id,
        ]);

        $this->getJson('/api/stok-upah/mutasi')
            ->assertOk()
            ->assertJsonPath('data.meta.total', 2)
            ->assertJsonPath('data.items.0.kunci', 'hak_operator')
            ->assertJsonPath('data.items.0.dibuat_oleh', 'Pak Abang')
            ->assertJsonPath('data.items.0.jumlah_kg', -2.5)
            ->assertJsonPath('data.items.1.kunci', 'upah_owner')
            ->assertJsonPath('data.items.1.nomor_transaksi', null);

        $this->getJson('/api/stok-upah/mutasi?kunci=upah_owner&jenis=opname')
            ->assertOk()
            ->assertJsonPath('data.meta.total', 0);

        $this->getJson('/api/stok-upah/mutasi?kunci=hak_operator')
            ->assertOk()
            ->assertJsonPath('data.meta.total', 1)
            ->assertJsonPath('data.items.0.keterangan', 'Karung bocor');

        $this->getJson('/api/stok-upah/mutasi?limit=1')
            ->assertOk()
            ->assertJsonPath('data.meta.total', 2)
            ->assertJsonCount(1, 'data.items');
    }

    public function test_opname_menyimpan_selisih_dan_memperbarui_saldo(): void
    {
        $owner = $this->buatOwner();
        Sanctum::actingAs($owner);
        $this->stok(StokUpahHuller::KUNCI_OWNER, 122.75);

        $this->postJson('/api/stok-upah/opname', [
            'kunci' => 'upah_owner',
            'saldo_sistem_kg' => 122.75,
            'stok_fisik_kg' => 120,
            'keterangan' => 'Karung bocor',
        ])
            ->assertCreated()
            ->assertJsonPath('data.jumlah_kg', -2.75)
            ->assertJsonPath('data.saldo_sebelum_kg', 122.75)
            ->assertJsonPath('data.saldo_sesudah_kg', 120);

        $this->assertDatabaseHas('stok_upah_huller', [
            'kunci' => 'upah_owner',
            'saldo_kg' => 120,
        ]);
        $this->assertDatabaseHas('mutasi_stok_upah', [
            'jenis' => 'opname',
            'jumlah_kg' => -2.75,
            'keterangan' => 'Karung bocor',
            'dibuat_oleh' => $owner->id,
        ]);
    }

    public function test_opname_menolak_saldo_sistem_yang_sudah_berubah(): void
    {
        Sanctum::actingAs($this->buatOwner());
        $this->stok(StokUpahHuller::KUNCI_OPERATOR, 50);

        $this->postJson('/api/stok-upah/opname', [
            'kunci' => 'hak_operator',
            'saldo_sistem_kg' => 49,
            'stok_fisik_kg' => 48,
            'keterangan' => 'Selisih',
        ])->assertStatus(409);

        $this->assertDatabaseHas('stok_upah_huller', [
            'kunci' => 'hak_operator',
            'saldo_kg' => 50,
        ]);
    }

    public function test_opname_mewajibkan_keterangan_bila_ada_selisih(): void
    {
        Sanctum::actingAs($this->buatOwner());
        $this->stok(StokUpahHuller::KUNCI_OWNER, 100);

        $this->postJson('/api/stok-upah/opname', [
            'kunci' => 'upah_owner',
            'saldo_sistem_kg' => 100,
            'stok_fisik_kg' => 98,
        ])->assertStatus(422)->assertJsonPath('errors.0.field', 'keterangan');

        $this->postJson('/api/stok-upah/opname', [
            'kunci' => 'upah_owner',
            'saldo_sistem_kg' => 100,
            'stok_fisik_kg' => 100,
        ])->assertCreated();
    }
}
