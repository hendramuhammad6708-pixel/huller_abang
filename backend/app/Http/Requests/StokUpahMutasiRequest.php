<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class StokUpahMutasiRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'kunci' => ['nullable', Rule::in(['upah_owner', 'hak_operator'])],
            'jenis' => ['nullable', Rule::in(['hasil_giling', 'opname'])],
            'dari' => ['nullable', 'date_format:Y-m-d'],
            'sampai' => ['nullable', 'date_format:Y-m-d', 'after_or_equal:dari'],
            'page' => ['nullable', 'integer', 'min:1'],
            'limit' => ['nullable', 'integer', 'min:1', 'max:100'],
        ];
    }

    public function messages(): array
    {
        return [
            'kunci.in' => 'Kunci stok tidak valid',
            'jenis.in' => 'Jenis mutasi tidak valid',
            'dari.date_format' => 'Format tanggal harus YYYY-MM-DD',
            'sampai.date_format' => 'Format tanggal harus YYYY-MM-DD',
            'sampai.after_or_equal' => 'Tanggal sampai tidak boleh sebelum tanggal dari',
        ];
    }
}
