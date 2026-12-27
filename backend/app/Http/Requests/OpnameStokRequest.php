<?php

namespace App\Http\Requests;

use App\Models\StokUpahHuller;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class OpnameStokRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'kunci' => [
                'bail', 'required',
                Rule::in([StokUpahHuller::KUNCI_OWNER, StokUpahHuller::KUNCI_OPERATOR]),
            ],
            'saldo_sistem_kg' => ['bail', 'required', 'numeric', 'min:0', 'max:99999999.99', 'decimal:0,2'],
            'stok_fisik_kg' => ['bail', 'required', 'numeric', 'min:0', 'max:99999999.99', 'decimal:0,2'],
            'keterangan' => ['nullable', 'string', 'max:255'],
        ];
    }

    public function withValidator($validator): void
    {
        $validator->after(function ($validator) {
            $sistem = $this->input('saldo_sistem_kg');
            $fisik = $this->input('stok_fisik_kg');

            if (! is_numeric($sistem) || ! is_numeric($fisik)) {
                return;
            }

            if (abs(round((float) $fisik - (float) $sistem, 2)) > 0.001
                && trim((string) $this->input('keterangan')) === '') {
                $validator->errors()->add('keterangan', 'Keterangan wajib diisi bila ada selisih');
            }
        });
    }

    public function messages(): array
    {
        return [
            'kunci.required' => 'Kunci stok wajib diisi',
            'kunci.in' => 'Kunci stok tidak valid',
            'saldo_sistem_kg.required' => 'Saldo sistem wajib diisi',
            'saldo_sistem_kg.numeric' => 'Saldo sistem harus berupa angka',
            'saldo_sistem_kg.min' => 'Saldo sistem tidak boleh negatif',
            'saldo_sistem_kg.decimal' => 'Saldo sistem maksimal 2 desimal',
            'stok_fisik_kg.required' => 'Stok fisik wajib diisi',
            'stok_fisik_kg.numeric' => 'Stok fisik harus berupa angka',
            'stok_fisik_kg.min' => 'Stok fisik tidak boleh negatif',
            'stok_fisik_kg.decimal' => 'Stok fisik maksimal 2 desimal',
            'keterangan.max' => 'Keterangan maksimal 255 karakter',
        ];
    }
}
