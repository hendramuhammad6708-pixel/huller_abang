<?php

namespace App\Http\Requests;

use App\Models\PadiMasuk;
use App\Models\User;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;
use Illuminate\Validation\Validator;

class SimpanHasilGilingRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    protected function prepareForValidation(): void
    {
        if (! $this->has('operator_id') && $this->user()) {
            $this->merge(['operator_id' => $this->user()->id]);
        }
    }

    public function rules(): array
    {
        $padi = $this->route('padiMasuk');
        $tanggalMasuk = $padi instanceof PadiMasuk ? $padi->tanggal?->toDateString() : null;

        return [
            'tanggal' => [
                'bail', 'required', 'date_format:Y-m-d', 'before_or_equal:today',
                ...($tanggalMasuk ? ['after_or_equal:'.$tanggalMasuk] : []),
            ],
            'berat_beras_bersih_kg' => ['bail', 'required', 'numeric', 'gt:0', 'max:99999999.99'],
            'operator_id' => [
                'bail', 'required', 'integer',
                Rule::exists('users', 'id')->where(fn ($q) => $q->where('aktif', true)->whereNull('deleted_at')),
            ],
            'catatan' => ['nullable', 'string', 'max:255'],
        ];
    }

    public function withValidator(Validator $validator): void
    {
        $validator->after(function (Validator $validator): void {
            $operatorId = $this->input('operator_id');
            if ($validator->errors()->has('operator_id') || ! $operatorId) {
                return;
            }
            $user = User::where('id', $operatorId)->where('aktif', true)->first();
            if (! $user) {
                $validator->errors()->add('operator_id', 'Operator tidak ditemukan atau tidak aktif.');
            }
        });
    }

    public function messages(): array
    {
        return [
            'tanggal.required' => 'Tanggal giling wajib diisi',
            'tanggal.date_format' => 'Format tanggal harus YYYY-MM-DD',
            'tanggal.before_or_equal' => 'Tanggal giling tidak boleh di masa depan',
            'tanggal.after_or_equal' => 'Tanggal giling tidak boleh sebelum tanggal padi masuk',
            'berat_beras_bersih_kg.required' => 'Berat beras bersih wajib diisi',
            'berat_beras_bersih_kg.numeric' => 'Berat beras bersih harus berupa angka',
            'berat_beras_bersih_kg.gt' => 'Berat beras bersih harus lebih dari 0',
            'berat_beras_bersih_kg.max' => 'Berat beras bersih terlalu besar',
            'operator_id.required' => 'Operator wajib dipilih',
            'operator_id.integer' => 'Operator tidak valid',
            'operator_id.exists' => 'Operator tidak ditemukan atau tidak aktif',
            'catatan.max' => 'Catatan maksimal 255 karakter',
        ];
    }
}
