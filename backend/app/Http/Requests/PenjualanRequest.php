<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

class PenjualanRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'tanggal' => ['bail', 'required', 'date_format:Y-m-d', 'before_or_equal:today'],
            'pembeli' => ['bail', 'required', 'string', 'max:100'],
            'berat_kg' => ['bail', 'required', 'numeric', 'gt:0', 'max:99999999.99'],
            'harga_per_kg' => ['bail', 'required', 'numeric', 'gt:0', 'max:9999999999.99'],
            'catatan' => ['nullable', 'string', 'max:255'],
        ];
    }

    public function messages(): array
    {
        return [
            'tanggal.required' => 'Tanggal penjualan wajib diisi',
            'tanggal.date_format' => 'Format tanggal harus YYYY-MM-DD',
            'tanggal.before_or_equal' => 'Tanggal penjualan tidak boleh di masa depan',
            'pembeli.required' => 'Nama pembeli wajib diisi',
            'pembeli.max' => 'Nama pembeli maksimal 100 karakter',
            'berat_kg.required' => 'Berat wajib diisi',
            'berat_kg.numeric' => 'Berat harus berupa angka',
            'berat_kg.gt' => 'Berat harus lebih dari 0',
            'berat_kg.max' => 'Berat terlalu besar',
            'harga_per_kg.required' => 'Harga per kg wajib diisi',
            'harga_per_kg.numeric' => 'Harga per kg harus berupa angka',
            'harga_per_kg.gt' => 'Harga per kg harus lebih dari 0',
            'harga_per_kg.max' => 'Harga per kg terlalu besar',
            'catatan.max' => 'Catatan maksimal 255 karakter',
        ];
    }
}
