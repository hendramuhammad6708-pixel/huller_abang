<?php

namespace Tests\Feature;

use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class AlamatJenisBerasTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();

        Sanctum::actingAs(User::create([
            'nama' => 'Pemilik', 'username' => 'pemilik_uji',
            'password' => 'rahasia123', 'role' => 'owner', 'aktif' => true,
        ]));
    }

    public function test_alamat_pelanggan_disimpan_dan_dikirim_balik(): void
    {
        $id = $this->postJson('/api/pelanggan', [
            'nama' => 'Pak Budi', 'tipe_pelanggan' => 'petani', 'alamat' => 'Jorong Koto Tuo',
        ])->assertCreated()->assertJsonPath('data.alamat', 'Jorong Koto Tuo')->json('data.id');

        $this->getJson('/api/pelanggan')->assertJsonPath('data.items.0.alamat', 'Jorong Koto Tuo');

        $this->putJson("/api/pelanggan/$id", [
            'nama' => 'Pak Budi', 'tipe_pelanggan' => 'petani', 'alamat' => null,
        ])->assertOk();
        $this->getJson("/api/pelanggan/$id")->assertJsonPath('data.alamat', null);
    }

    public function test_jenis_beras_per_kelas(): void
    {
        $id = $this->postJson('/api/kelas-padi', [
            'nama_kelas' => 'Kelas Uji', 'jenis_beras' => ['IR 42', 'Sokan'],
        ])->assertCreated()->json('data.id');

        // Ubah nama saja tidak menghapus daftar jenis
        $this->putJson("/api/kelas-padi/$id", ['nama_kelas' => 'Kelas Uji 2'])
            ->assertOk()->assertJsonPath('data.jenis_beras', ['IR 42', 'Sokan']);

        $this->putJson("/api/kelas-padi/$id", ['nama_kelas' => 'Kelas Uji 2', 'jenis_beras' => []])
            ->assertOk()->assertJsonPath('data.jenis_beras', []);

        $this->putJson("/api/kelas-padi/$id", ['nama_kelas' => 'Kelas Uji 2', 'jenis_beras' => ['Sokan', 'sokan']])
            ->assertStatus(422);
    }
}
