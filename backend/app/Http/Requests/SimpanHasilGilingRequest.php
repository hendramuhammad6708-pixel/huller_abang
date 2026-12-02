<?php

namespace App\Http\Requests;

use App\Models\PadiMasuk;
use App\Models\User;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;
use Illuminate\Validation\Validator;

class SimpanHasilGilingRequest extends FormRequest
{
    private ?string $batasBawahTanggal = null;

    private bool $batasDariSelesaiJemur = false;

    private bool $operatorDipilihKlien = false;

    public function authorize(): bool
    {
        return true;
    }

    protected function prepareForValidation(): void
    {
        // Operator yang dikirim klien harus benar-benar operator. Bila kosong,
        // server memakai akun yang sedang login agar alur operator tetap jalan.
        $this->operatorDipilihKlien = $this->filled('operator_id');

        if (! $this->filled('operator_id') && $this->user()) {
            $this->merge(['operator_id' => $this->user()->id]);
        }
    }

    public function rules(): array
    {
        $padi = $this->route('padiMasuk');

        if ($padi instanceof PadiMasuk) {
            $padi->loadMissing('penjemuran');
            $tanggalMasuk = $padi->tanggal?->toDateString();
            $tanggalSelesaiJemur = $padi->penjemuran?->tanggal_selesai?->toDateString();

            $this->batasDariSelesaiJemur = $tanggalSelesaiJemur !== null;
            $this->batasBawahTanggal = $tanggalSelesaiJemur ?? $tanggalMasuk;
        }

        return [
            'tanggal' => [
                'bail', 'required', 'date_format:Y-m-d', 'before_or_equal:today',
                ...($this->batasBawahTanggal ? ['after_or_equal:'.$this->batasBawahTanggal] : []),
            ],
            'berat_beras_bersih_kg' => ['bail', 'required', 'numeric', 'gt:0', 'decimal:0,2', 'max:99999999.99'],
            'operator_id' => [
                'bail', 'required', 'integer',
                Rule::exists('users', 'id')->where(fn ($q) => $q
                    ->where('aktif', true)
                    ->whereNull('deleted_at')
                    ->when($this->operatorDipilihKlien, fn ($q) => $q->where('role', 'operator'))),
            ],
            'catatan' => ['nullable', 'string', 'max:255'],
        ];
    }

    public function withValidator(Validator $validator): void
    {
        $validator->after(function (Validator $validator): void {
            $operatorId = $this->input('operator_id');
            $padi = $this->route('padiMasuk');
            $beras = $this->input('berat_beras_bersih_kg');

            if (! $validator->errors()->has('operator_id') && $operatorId) {
                $query = User::where('id', $operatorId)->where('aktif', true);
                if ($this->operatorDipilihKlien) {
                    $query->where('role', 'operator');
                }

                if (! $query->exists()) {
                    $validator->errors()->add(
                        'operator_id',
                        $this->operatorDipilihKlien
                            ? 'Operator tidak ditemukan, tidak aktif, atau bukan operator.'
                            : 'Operator tidak ditemukan atau tidak aktif.'
                    );
                }
            }

            if ($validator->errors()->has('berat_beras_bersih_kg') || ! is_numeric($beras) || ! $padi instanceof PadiMasuk) {
                return;
            }

            $beratKering = (float) ($padi->berat_kering_kg ?? 0);
            if ($beratKering <= 0) {
                $validator->errors()->add('berat_beras_bersih_kg', 'Berat kering padi belum tercatat. Selesaikan penjemuran terlebih dahulu.');

                return;
            }

            if ((float) $beras > $beratKering) {
                $validator->errors()->add(
                    'berat_beras_bersih_kg',
                    'Berat beras bersih tidak boleh melebihi berat kering ('.number_format($beratKering, 2, ',', '.').' kg).'
                );
            }
        });
    }

    public function messages(): array
    {
        return [
            'tanggal.required' => 'Tanggal giling wajib diisi',
            'tanggal.date_format' => 'Format tanggal harus YYYY-MM-DD',
            'tanggal.before_or_equal' => 'Tanggal giling tidak boleh di masa depan',
            'tanggal.after_or_equal' => $this->batasDariSelesaiJemur
                ? 'Tanggal giling tidak boleh sebelum tanggal selesai penjemuran'
                : 'Tanggal giling tidak boleh sebelum tanggal padi masuk',
            'berat_beras_bersih_kg.required' => 'Berat beras bersih wajib diisi',
            'berat_beras_bersih_kg.numeric' => 'Berat beras bersih harus berupa angka',
            'berat_beras_bersih_kg.gt' => 'Berat beras bersih harus lebih dari 0',
            'berat_beras_bersih_kg.decimal' => 'Berat beras bersih maksimal 2 angka desimal',
            'berat_beras_bersih_kg.max' => 'Berat beras bersih terlalu besar',
            'operator_id.required' => 'Operator wajib dipilih',
            'operator_id.integer' => 'Operator tidak valid',
            'operator_id.exists' => $this->operatorDipilihKlien
                ? 'Operator tidak ditemukan, tidak aktif, atau bukan operator'
                : 'Operator tidak ditemukan atau tidak aktif',
            'catatan.max' => 'Catatan maksimal 255 karakter',
        ];
    }
}
