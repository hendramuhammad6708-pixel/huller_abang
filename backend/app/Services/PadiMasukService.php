<?php

namespace App\Services;

use App\Models\HasilGiling;
use App\Models\LogPadiMasuk;
use App\Models\MutasiSaldoPelanggan;
use App\Models\MutasiStokUpah;
use App\Models\PadiMasuk;
use App\Models\Pelanggan;
use App\Models\Pengaturan;
use App\Models\Penjemuran;
use App\Models\StokUpahHuller;
use App\Models\User;
use DomainException;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;

/**
 * Aturan bisnis padi masuk dan penjemuran.
 *
 * Alur status: masuk -> dijemur -> siap_giling -> selesai_giling.
 * Transaksi bisa dibatalkan (void) selama belum selesai giling.
 * Pelanggaran aturan dilempar sebagai DomainException; controller mengubahnya
 * menjadi respons 409.
 */
class PadiMasukService
{
    /** Padi yang masih dijemur lebih dari ini (hari) ditandai terlalu lama. */
    public const BATAS_TERLALU_LAMA_HARI = 3;

    /** Penjemuran baru boleh diselesaikan setelah minimal sekian hari sejak tanggal mulai. */
    public const MIN_JEMUR_HARI = 2;

    /** Bentuk JSON satu transaksi padi masuk (dipakai riwayat, detail, dan pelanggan). */
    public function format(PadiMasuk $padi): array
    {
        $padi->loadMissing(['pelanggan', 'kelasPadi', 'penjemuran', 'hasilGiling.operator']);

        $jemur = $padi->penjemuran;
        $giling = $padi->hasilGiling;

        return [
            'id' => $padi->id,
            'nomor_transaksi' => $padi->nomor_transaksi,
            'tanggal' => $padi->tanggal?->toDateString(),
            'pelanggan_id' => $padi->pelanggan_id,
            'nama_pelanggan' => $padi->pelanggan?->nama,
            'pelanggan' => $padi->pelanggan?->only(['id', 'nama', 'kontak', 'tipe_pelanggan']),
            'kelas_padi_id' => $padi->kelas_padi_id,
            'nama_kelas' => $padi->kelasPadi?->nama_kelas,
            'kelas_padi' => $padi->kelasPadi?->only(['id', 'nama_kelas']),
            'berat_basah_kg' => $padi->berat_basah_kg,
            'catatan' => $padi->catatan,
            'status' => $padi->status_transaksi,
            'status_label' => PadiMasuk::LABEL_STATUS[$padi->status_transaksi] ?? $padi->status_transaksi,
            'berat_kering_kg' => $padi->berat_kering_kg,
            'persen_susut' => $padi->persen_susut,
            'tanggal_selesai_giling' => $padi->tanggal_selesai_giling?->toDateString(),
            'berat_bersih_kg' => $giling?->berat_beras_bersih_kg,
            'rendemen_persen' => $giling?->rendemen_persen,
            'bagian_pelanggan_kg' => $giling?->bagian_pelanggan_kg,
            'upah_kotor_kg' => $giling?->upah_kotor_kg,
            'hak_operator_kg' => $giling?->hak_operator_kg,
            'upah_owner_kg' => $giling?->upah_owner_kg,
            'void_reason' => $padi->void_reason,
            'void_by' => $padi->void_by,
            'penjemuran' => $jemur ? [
                'tanggal_mulai' => $jemur->tanggal_mulai?->toDateString(),
                'tanggal_selesai' => $jemur->tanggal_selesai?->toDateString(),
                'berat_kering_kg' => $jemur->berat_kering_kg,
                'durasi_hari' => $this->durasiJemurHari($padi),
            ] : null,
            'hasil_giling' => $giling ? [
                'tanggal_giling' => $giling->tanggal_giling?->toDateString(),
                'berat_beras_bersih_kg' => $giling->berat_beras_bersih_kg,
                'persen_upah' => $giling->persen_upah,
                'persen_hak_operator' => $giling->persen_hak_operator,
                'upah_kotor_kg' => $giling->upah_kotor_kg,
                'hak_operator_kg' => $giling->hak_operator_kg,
                'upah_owner_kg' => $giling->upah_owner_kg,
                'bagian_pelanggan_kg' => $giling->bagian_pelanggan_kg,
                'rendemen_persen' => $giling->rendemen_persen,
                'operator' => $giling->operator?->only(['id', 'nama', 'username']),
                'catatan' => $giling->catatan,
            ] : null,
            'created_at' => $padi->created_at?->toISOString(),
        ];
    }

    /** Bentuk JSON satu baris halaman penjemuran (kontrak model Penjemuran di Flutter). */
    public function formatPenjemuran(PadiMasuk $padi): array
    {
        $padi->loadMissing(['pelanggan', 'kelasPadi', 'penjemuran']);

        $jemur = $padi->penjemuran;

        return [
            'id' => $padi->id,
            'nomor_transaksi' => $padi->nomor_transaksi,
            'pelanggan_id' => $padi->pelanggan_id,
            'pelanggan' => $padi->pelanggan?->nama ?? '-',
            'kelas_padi_id' => $padi->kelas_padi_id,
            'kelas' => $padi->kelasPadi?->nama_kelas ?? '-',
            'tanggal_masuk' => $padi->tanggal?->toDateString(),
            'catatan' => $padi->catatan,
            'berat_basah' => $padi->berat_basah_kg,
            'tanggal_mulai' => $jemur?->tanggal_mulai?->toDateString(),
            'tanggal_selesai' => $jemur?->tanggal_selesai?->toDateString(),
            'berat_kering' => $padi->berat_kering_kg ?? $jemur?->berat_kering_kg,
            'persen_susut' => $padi->persen_susut,
            'durasi_hari' => $this->durasiJemurHari($padi),
            'terlalu_lama' => $padi->status_transaksi === PadiMasuk::STATUS_DIJEMUR
                && ($this->durasiJemurHari($padi) ?? 0) > self::BATAS_TERLALU_LAMA_HARI,
            // Sebelum minimal 2 hari penjemuran belum boleh diselesaikan; aplikasi
            // menonaktifkan tombol dan menampilkan tanggal paling cepat.
            'boleh_diselesaikan' => $padi->status_transaksi === PadiMasuk::STATUS_DIJEMUR
                && ($this->durasiJemurHari($padi) ?? 0) >= self::MIN_JEMUR_HARI,
            'tanggal_paling_cepat_selesai' => $jemur?->tanggal_mulai?->copy()->addDays(self::MIN_JEMUR_HARI)->toDateString(),
            'status' => $padi->status_transaksi,
            'status_label' => PadiMasuk::LABEL_STATUS[$padi->status_transaksi] ?? $padi->status_transaksi,
        ];
    }

    /**
     * Lama penjemuran dalam hari kalender (zona waktu aplikasi). Selama masih
     * dijemur dihitung sampai hari ini; setelah selesai sampai tanggal selesai.
     * Null bila penjemuran belum dimulai.
     */
    public function durasiJemurHari(PadiMasuk $padi): ?int
    {
        $padi->loadMissing('penjemuran');
        $jemur = $padi->penjemuran;

        if (! $jemur?->tanggal_mulai) {
            return null;
        }

        $akhir = $padi->status_transaksi === PadiMasuk::STATUS_DIJEMUR || ! $jemur->tanggal_selesai
            ? now()
            : $jemur->tanggal_selesai;

        return max(0, (int) $jemur->tanggal_mulai->copy()->startOfDay()->diffInDays($akhir->copy()->startOfDay(), false));
    }

    public function catat(PadiMasuk $padi, ?User $user, string $aksi, ?string $keterangan = null): void
    {
        LogPadiMasuk::create([
            'padi_masuk_id' => $padi->id,
            'user_id' => $user?->id,
            'aksi' => $aksi,
            'keterangan' => $keterangan,
        ]);
    }

    public function buat(array $data, ?User $user): PadiMasuk
    {
        return DB::transaction(function () use ($data, $user) {
            $padi = PadiMasuk::create([
                'tanggal' => $data['tanggal'],
                'pelanggan_id' => $data['pelanggan_id'],
                'kelas_padi_id' => $data['kelas_padi_id'],
                'berat_basah_kg' => $data['berat_basah_kg'],
                'catatan' => $data['catatan'] ?? null,
                'status_transaksi' => PadiMasuk::STATUS_MASUK,
                'dibuat_oleh' => $user?->id,
            ]);

            $this->catat($padi, $user, 'dibuat', 'Padi masuk '.$padi->berat_basah_kg.' kg');

            return $padi->fresh();
        });
    }

    public function ubah(PadiMasuk $padi, array $data, ?User $user): PadiMasuk
    {
        return DB::transaction(function () use ($padi, $data, $user) {
            $padi = $this->kunci($padi);

            if ($padi->status_transaksi !== PadiMasuk::STATUS_MASUK) {
                throw new DomainException('Transaksi yang sudah diproses atau dibatalkan tidak dapat diubah.');
            }

            $padi->update([
                'tanggal' => $data['tanggal'],
                'pelanggan_id' => $data['pelanggan_id'],
                'kelas_padi_id' => $data['kelas_padi_id'],
                'berat_basah_kg' => $data['berat_basah_kg'],
                'catatan' => $data['catatan'] ?? null,
            ]);

            $this->catat($padi, $user, 'diubah');

            return $padi->fresh();
        });
    }

    public function batalkan(PadiMasuk $padi, string $alasan, ?User $user): PadiMasuk
    {
        return DB::transaction(function () use ($padi, $alasan, $user) {
            $padi = $this->kunci($padi);

            if ($padi->status_transaksi === PadiMasuk::STATUS_VOID) {
                throw new DomainException('Transaksi ini sudah dibatalkan.');
            }
            if ($padi->status_transaksi === PadiMasuk::STATUS_SELESAI_GILING) {
                throw new DomainException('Transaksi yang sudah selesai giling tidak dapat dibatalkan.');
            }

            $padi->update([
                'status_transaksi' => PadiMasuk::STATUS_VOID,
                'void_reason' => $alasan,
                'void_by' => $user?->id,
                'voided_at' => now(),
            ]);

            $this->catat($padi, $user, 'void', $alasan);

            return $padi->fresh();
        });
    }

    public function selesaikanGiling(PadiMasuk $padi, ?string $tanggal, ?User $user): PadiMasuk
    {
        return DB::transaction(function () use ($padi, $tanggal, $user) {
            $padi = $this->kunci($padi);

            if ($padi->status_transaksi !== PadiMasuk::STATUS_SIAP_GILING) {
                throw new DomainException('Hanya padi berstatus Siap Giling yang dapat diselesaikan.');
            }

            // Jangan pernah menutup transaksi tanpa hasil giling: saldo pelanggan,
            // stok upah, dan rendemen hanya tercatat lewat simpanHasilGiling().
            if (! $padi->hasilGiling()->exists()) {
                throw new DomainException('Input hasil giling terlebih dahulu agar saldo pelanggan dan stok upah tercatat.');
            }

            $padi->update([
                'status_transaksi' => PadiMasuk::STATUS_SELESAI_GILING,
                'tanggal_selesai_giling' => $tanggal ?? $padi->tanggal_selesai_giling?->toDateString() ?? now()->toDateString(),
            ]);

            $this->catat($padi, $user, 'selesai_giling');

            return $padi->fresh();
        });
    }

    /** Simpan hasil giling, hitung upah, mutasi saldo pelanggan dan stok upah secara atomik. */
    public function simpanHasilGiling(PadiMasuk $padi, array $data, ?User $user): PadiMasuk
    {
        return DB::transaction(function () use ($padi, $data, $user) {
            $padi = $this->kunci($padi);

            if ($padi->status_transaksi === PadiMasuk::STATUS_SELESAI_GILING || $padi->hasilGiling()->exists()) {
                throw ValidationException::withMessages([
                    'padi_masuk' => 'Hasil giling untuk transaksi ini sudah tercatat.',
                ]);
            }
            if ($padi->status_transaksi === PadiMasuk::STATUS_VOID) {
                throw ValidationException::withMessages([
                    'padi_masuk' => 'Transaksi yang sudah dibatalkan tidak dapat digiling.',
                ]);
            }
            if ($padi->status_transaksi !== PadiMasuk::STATUS_SIAP_GILING) {
                throw ValidationException::withMessages([
                    'padi_masuk' => 'Hanya transaksi berstatus Siap Giling yang dapat diinput hasil giling.',
                ]);
            }

            $beras = $this->bulat((float) $data['berat_beras_bersih_kg']);
            $beratKering = (float) ($padi->berat_kering_kg ?? 0);

            if ($beratKering <= 0) {
                throw ValidationException::withMessages([
                    'berat_beras_bersih_kg' => 'Berat kering padi belum tercatat. Selesaikan penjemuran terlebih dahulu.',
                ]);
            }
            if ($beras > $beratKering) {
                throw ValidationException::withMessages([
                    'berat_beras_bersih_kg' => 'Berat beras bersih tidak boleh melebihi berat kering ('.number_format($beratKering, 2, ',', '.').' kg).',
                ]);
            }

            $tanggalSelesaiJemur = $padi->penjemuran?->tanggal_selesai?->toDateString();
            if ($tanggalSelesaiJemur && $data['tanggal'] < $tanggalSelesaiJemur) {
                throw ValidationException::withMessages([
                    'tanggal' => 'Tanggal giling tidak boleh sebelum tanggal selesai penjemuran.',
                ]);
            }

            $persenUpah = $this->ambilPersen('persen_upah');
            $persenHakOperator = $this->ambilPersen('persen_hak_operator');

            $upahKotor = $this->bulat($beras * $persenUpah / 100);
            $hakOperator = $this->bulat($upahKotor * $persenHakOperator / 100);
            $upahOwner = $this->bulat($upahKotor - $hakOperator);
            $bagianPelanggan = $this->bulat($beras - $upahKotor);
            $rendemen = $this->hitungRendemen($beras, (float) ($padi->berat_kering_kg ?? 0));

            $hasil = HasilGiling::create([
                'padi_masuk_id' => $padi->id,
                'tanggal_giling' => $data['tanggal'],
                'berat_beras_bersih_kg' => $beras,
                'operator_id' => $data['operator_id'],
                'catatan' => $data['catatan'] ?? null,
                'persen_upah' => $persenUpah,
                'persen_hak_operator' => $persenHakOperator,
                'upah_kotor_kg' => $upahKotor,
                'hak_operator_kg' => $hakOperator,
                'upah_owner_kg' => $upahOwner,
                'bagian_pelanggan_kg' => $bagianPelanggan,
                'rendemen_persen' => $rendemen,
                'dibuat_oleh' => $user?->id,
            ]);

            $this->mutasiSaldoPelanggan($padi, $bagianPelanggan, $user, 'hasil_giling');
            $this->mutasiStok(StokUpahHuller::KUNCI_OWNER, $upahOwner, $padi, $user, 'hasil_giling');
            $this->mutasiStok(StokUpahHuller::KUNCI_OPERATOR, $hakOperator, $padi, $user, 'hasil_giling');

            $padi->update([
                'status_transaksi' => PadiMasuk::STATUS_SELESAI_GILING,
                'tanggal_selesai_giling' => $data['tanggal'],
            ]);

            $this->catat(
                $padi,
                $user,
                'hasil_giling',
                'Beras bersih '.$beras.' kg, upah '.$upahKotor.' kg, bagian pelanggan '.$bagianPelanggan.' kg'
            );

            return $padi->fresh(['pelanggan', 'kelasPadi', 'penjemuran', 'hasilGiling.operator']);
        });
    }

    public function rincian(PadiMasuk $padi): array
    {
        $padi->loadMissing(['pelanggan', 'kelasPadi', 'penjemuran', 'hasilGiling.operator', 'log.user']);
        $hasil = $padi->hasilGiling;

        $mutasiPelanggan = MutasiSaldoPelanggan::where('padi_masuk_id', $padi->id)
            ->where('pelanggan_id', $padi->pelanggan_id)
            ->orderByDesc('id')
            ->first();

        $mutasiStok = MutasiStokUpah::where('padi_masuk_id', $padi->id)
            ->with('stok:id,kunci')
            ->get()
            ->keyBy(fn ($m) => $m->stok?->kunci);

        $mutasiOwner = $mutasiStok->get(StokUpahHuller::KUNCI_OWNER);
        $mutasiOperator = $mutasiStok->get(StokUpahHuller::KUNCI_OPERATOR);

        return [
            'transaksi' => [
                'id' => $padi->id,
                'nomor_transaksi' => $padi->nomor_transaksi,
                'tanggal_masuk' => $padi->tanggal?->toDateString(),
                'status' => $padi->status_transaksi,
                'status_label' => PadiMasuk::LABEL_STATUS[$padi->status_transaksi] ?? $padi->status_transaksi,
                'pelanggan' => $padi->pelanggan?->only(['id', 'nama', 'kontak', 'tipe_pelanggan']),
                'kelas_padi' => $padi->kelasPadi?->only(['id', 'nama_kelas']),
            ],
            'berat' => [
                'berat_basah_kg' => $padi->berat_basah_kg,
                'berat_kering_kg' => $padi->berat_kering_kg,
                'persen_susut' => $padi->persen_susut,
                'rendemen_persen' => $hasil?->rendemen_persen,
            ],
            'hasil_giling' => $hasil ? [
                'tanggal_giling' => $hasil->tanggal_giling?->toDateString(),
                'berat_beras_bersih_kg' => $hasil->berat_beras_bersih_kg,
                'rendemen_persen' => $hasil->rendemen_persen,
                'operator' => $hasil->operator?->only(['id', 'nama', 'username']),
                'catatan' => $hasil->catatan,
            ] : null,
            'perhitungan_upah' => $hasil ? [
                'aturan' => [
                    'persen_upah' => $hasil->persen_upah,
                    'persen_hak_operator' => $hasil->persen_hak_operator,
                    'dasar' => 'upah_kotor = beras_bersih * persen_upah / 100; hak_operator = upah_kotor * persen_hak_operator / 100; upah_owner = upah_kotor - hak_operator; bagian_pelanggan = beras_bersih - upah_kotor',
                ],
                'upah_kotor_kg' => $hasil->upah_kotor_kg,
                'hak_operator_kg' => $hasil->hak_operator_kg,
                'upah_owner_kg' => $hasil->upah_owner_kg,
                'bagian_pelanggan_kg' => $hasil->bagian_pelanggan_kg,
            ] : null,
            'saldo_pelanggan' => $mutasiPelanggan ? [
                'sebelum_kg' => $mutasiPelanggan->saldo_sebelum_kg,
                'bertambah_kg' => $mutasiPelanggan->jumlah_kg,
                'sesudah_kg' => $mutasiPelanggan->saldo_sesudah_kg,
            ] : null,
            'stok_upah' => [
                'upah_owner' => $mutasiOwner ? [
                    'sebelum_kg' => $mutasiOwner->saldo_sebelum_kg,
                    'bertambah_kg' => $mutasiOwner->jumlah_kg,
                    'sesudah_kg' => $mutasiOwner->saldo_sesudah_kg,
                ] : null,
                'hak_operator' => $mutasiOperator ? [
                    'sebelum_kg' => $mutasiOperator->saldo_sebelum_kg,
                    'bertambah_kg' => $mutasiOperator->jumlah_kg,
                    'sesudah_kg' => $mutasiOperator->saldo_sesudah_kg,
                ] : null,
            ],
            'riwayat_status' => $padi->log->sortByDesc('id')->values()->map(fn ($l) => [
                'id' => $l->id,
                'aksi' => $l->aksi,
                'keterangan' => $l->keterangan,
                'user' => $l->user?->only(['id', 'nama']),
                'created_at' => $l->created_at?->toISOString(),
            ])->all(),
        ];
    }

    public function mulaiJemur(PadiMasuk $padi, string $tanggalMulai, ?User $user): PadiMasuk
    {
        return DB::transaction(function () use ($padi, $tanggalMulai, $user) {
            $padi = $this->kunci($padi);

            if ($padi->status_transaksi !== PadiMasuk::STATUS_MASUK) {
                throw new DomainException('Penjemuran hanya bisa dimulai untuk padi berstatus Masuk.');
            }

            Penjemuran::updateOrCreate(
                ['padi_masuk_id' => $padi->id],
                ['tanggal_mulai' => $tanggalMulai, 'tanggal_selesai' => null, 'berat_kering_kg' => null]
            );
            $padi->update(['status_transaksi' => PadiMasuk::STATUS_DIJEMUR]);

            $this->catat($padi, $user, 'mulai_jemur', 'Mulai '.$tanggalMulai);

            return $padi->fresh();
        });
    }

    public function selesaiJemur(PadiMasuk $padi, string $tanggalSelesai, float $beratKering, ?User $user): PadiMasuk
    {
        return DB::transaction(function () use ($padi, $tanggalSelesai, $beratKering, $user) {
            $padi = $this->kunci($padi);

            if ($padi->status_transaksi !== PadiMasuk::STATUS_DIJEMUR) {
                throw new DomainException('Penjemuran hanya bisa diselesaikan untuk padi berstatus Dijemur.');
            }

            $this->pastikanDurasiCukup($padi->penjemuran?->tanggal_mulai ?? $padi->tanggal, $tanggalSelesai);

            $padi->penjemuran()->update([
                'tanggal_selesai' => $tanggalSelesai,
                'berat_kering_kg' => $beratKering,
            ]);
            $padi->update([
                'status_transaksi' => PadiMasuk::STATUS_SIAP_GILING,
                'berat_kering_kg' => $beratKering,
                'persen_susut' => $this->hitungSusut($padi->berat_basah_kg, $beratKering),
            ]);

            $this->catat($padi, $user, 'selesai_jemur', 'Berat kering '.$beratKering.' kg');

            return $padi->fresh();
        });
    }

    /** Ubah data penjemuran yang sudah ada (tanggal mulai; dan hasil bila sudah selesai). */
    public function ubahJemur(PadiMasuk $padi, array $data, ?User $user): PadiMasuk
    {
        return DB::transaction(function () use ($padi, $data, $user) {
            $padi = $this->kunci($padi);
            $jemur = $padi->penjemuran;

            if (! $jemur || ! in_array($padi->status_transaksi, [PadiMasuk::STATUS_DIJEMUR, PadiMasuk::STATUS_SIAP_GILING], true)) {
                throw new DomainException('Belum ada data penjemuran yang dapat diubah.');
            }

            if (isset($data['tanggal_mulai'])) {
                $jemur->tanggal_mulai = $data['tanggal_mulai'];
            }

            if ($padi->status_transaksi === PadiMasuk::STATUS_SIAP_GILING) {
                if (isset($data['tanggal_selesai'])) {
                    $jemur->tanggal_selesai = $data['tanggal_selesai'];
                }
                if (isset($data['berat_kering'])) {
                    $jemur->berat_kering_kg = $data['berat_kering'];
                    $padi->update([
                        'berat_kering_kg' => $data['berat_kering'],
                        'persen_susut' => $this->hitungSusut($padi->berat_basah_kg, (float) $data['berat_kering']),
                    ]);
                }
            }

            // Koreksi tidak boleh membuat penjemuran yang sudah selesai jadi kurang dari 2 hari
            if ($padi->status_transaksi === PadiMasuk::STATUS_SIAP_GILING && $jemur->tanggal_selesai) {
                $this->pastikanDurasiCukup($jemur->tanggal_mulai, $jemur->tanggal_selesai);
            }

            $jemur->save();
            $this->catat($padi, $user, 'ubah_jemur');

            return $padi->fresh();
        });
    }

    /**
     * Penjemuran minimal MIN_JEMUR_HARI hari: tanggal selesai paling cepat dua hari
     * setelah tanggal mulai. Dipakai juga oleh controller (lihat PenjemuranController::selesai).
     */
    public function pastikanDurasiCukup(Carbon|string $mulai, Carbon|string $selesai): void
    {
        $mulai = Carbon::parse($mulai)->startOfDay();
        $selesai = Carbon::parse($selesai)->startOfDay();

        if ($mulai->diffInDays($selesai, false) < self::MIN_JEMUR_HARI) {
            throw new DomainException($this->pesanDurasiMinimal($mulai));
        }
    }

    public function pesanDurasiMinimal(Carbon|string $mulai): string
    {
        $paling = Carbon::parse($mulai)->startOfDay()->addDays(self::MIN_JEMUR_HARI)->toDateString();

        return 'Penjemuran minimal '.self::MIN_JEMUR_HARI.' hari. Paling cepat bisa diselesaikan pada '.$paling.'.';
    }

    /** Persen susut = (basah - kering) / basah x 100, dibulatkan 2 desimal. */
    public function hitungSusut(float $basah, float $kering): float
    {
        return $basah > 0 ? round(($basah - $kering) / $basah * 100, 2) : 0.0;
    }

    /** Rendemen = (beras bersih / berat kering) x 100, dibulatkan 2 desimal. */
    public function hitungRendemen(float $berasBersih, float $beratKering): ?float
    {
        return $beratKering > 0 ? round($berasBersih / $beratKering * 100, 2) : null;
    }

    private function ambilPersen(string $kunci): float
    {
        $nilai = Pengaturan::where('kunci', $kunci)->value('nilai');

        return $this->bulat((float) ($nilai ?? 0));
    }

    private function bulat(float $nilai): float
    {
        return round($nilai + 0.0000001, 2);
    }

    private function mutasiSaldoPelanggan(PadiMasuk $padi, float $jumlah, ?User $user, string $jenis): void
    {
        // Pelanggan yang sudah dihapus (soft delete) tetap boleh menerima mutasi
        // hasil giling agar transaksi lama tidak gagal di tengah jalan.
        $pelanggan = Pelanggan::withTrashed()->whereKey($padi->pelanggan_id)->lockForUpdate()->firstOrFail();
        $sebelum = $this->bulat((float) $pelanggan->saldo_kg);
        $sesudah = $this->bulat($sebelum + $jumlah);

        $pelanggan->update(['saldo_kg' => $sesudah]);
        MutasiSaldoPelanggan::create([
            'pelanggan_id' => $pelanggan->id,
            'padi_masuk_id' => $padi->id,
            'jenis' => $jenis,
            'jumlah_kg' => $jumlah,
            'saldo_sebelum_kg' => $sebelum,
            'saldo_sesudah_kg' => $sesudah,
            'keterangan' => 'Mutasi dari hasil giling '.$padi->nomor_transaksi,
            'dibuat_oleh' => $user?->id,
        ]);
    }

    private function mutasiStok(string $kunci, float $jumlah, PadiMasuk $padi, ?User $user, string $jenis): void
    {
        $stok = StokUpahHuller::where('kunci', $kunci)->lockForUpdate()->firstOrFail();
        $sebelum = $this->bulat((float) $stok->saldo_kg);
        $sesudah = $this->bulat($sebelum + $jumlah);

        $stok->update(['saldo_kg' => $sesudah]);
        MutasiStokUpah::create([
            'stok_upah_huller_id' => $stok->id,
            'padi_masuk_id' => $padi->id,
            'jenis' => $jenis,
            'jumlah_kg' => $jumlah,
            'saldo_sebelum_kg' => $sebelum,
            'saldo_sesudah_kg' => $sesudah,
            'keterangan' => 'Mutasi dari hasil giling '.$padi->nomor_transaksi,
            'dibuat_oleh' => $user?->id,
        ]);
    }

    /** Ambil ulang baris dengan kunci tulis agar dua permintaan bersamaan tidak saling menimpa. */
    private function kunci(PadiMasuk $padi): PadiMasuk
    {
        return PadiMasuk::with('penjemuran')->lockForUpdate()->findOrFail($padi->id);
    }
}
