<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

class PengambilanBerasRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'tanggal' => ['bail', 'required', 'date_format:Y-m-d', 'before_or_equal:today'],
            'jumlah_kg' => ['bail', 'required', 'numeric', 'gt:0', 'max:99999999.99'],
            'catatan' => ['nullable', 'string', 'max:255'],
        ];
    }

    public function messages(): array
    {
        return [
            'tanggal.required' => 'Tanggal pengambilan wajib diisi',
            'tanggal.date_format' => 'Format tanggal harus YYYY-MM-DD',
            'tanggal.before_or_equal' => 'Tanggal pengambilan tidak boleh di masa depan',
            'jumlah_kg.required' => 'Jumlah pengambilan wajib diisi',
            'jumlah_kg.numeric' => 'Jumlah pengambilan harus berupa angka',
            'jumlah_kg.gt' => 'Jumlah pengambilan harus lebih dari 0',
            'jumlah_kg.max' => 'Jumlah pengambilan terlalu besar',
            'catatan.max' => 'Catatan maksimal 255 karakter',
        ];
    }
}
