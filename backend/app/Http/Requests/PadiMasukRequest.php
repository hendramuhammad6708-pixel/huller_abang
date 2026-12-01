<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

class PadiMasukRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'pelanggan_id' => ['bail', 'required', 'integer', 'exists:pelanggan,id'],
            'kelas_padi_id' => ['bail', 'required', 'integer', 'exists:kelas_padi,id'],
            'berat_basah_kg' => ['bail', 'required', 'numeric', 'gt:0', 'regex:/^\d+(\.\d{1,2})?$/'],
            'tanggal' => ['bail', 'required', 'date'],
            'catatan' => ['nullable', 'string', 'max:255'],
        ];
    }

    public function messages(): array
    {
        return [
            'pelanggan_id.required' => 'Pelanggan wajib dipilih',
            'pelanggan_id.integer' => 'Pelanggan tidak valid',
            'pelanggan_id.exists' => 'Pelanggan tidak ditemukan',
            'kelas_padi_id.required' => 'Kelas padi wajib dipilih',
            'kelas_padi_id.integer' => 'Kelas padi tidak valid',
            'kelas_padi_id.exists' => 'Kelas padi tidak ditemukan',
            'berat_basah_kg.required' => 'Berat wajib diisi',
            'berat_basah_kg.numeric' => 'Berat harus berupa angka',
            'berat_basah_kg.gt' => 'Berat harus lebih dari 0',
            'berat_basah_kg.regex' => 'Berat maksimal 2 angka di belakang koma',
            'tanggal.required' => 'Tanggal wajib diisi',
            'tanggal.date' => 'Tanggal tidak valid',
            'catatan.max' => 'Catatan maksimal 255 karakter',
        ];
    }
}
