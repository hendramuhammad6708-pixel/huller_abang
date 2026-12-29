<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class KelasPadiRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'nama_kelas' => [
                'bail',
                'required',
                'string',
                'max:50',
                // id kelas yang sedang diubah (kosong saat menambah) tidak dianggap duplikat
                Rule::unique('kelas_padi', 'nama_kelas')->ignore($this->route('id')),
            ],
            'jenis_beras' => ['nullable', 'array', 'max:50'],
            'jenis_beras.*' => ['bail', 'required', 'string', 'max:50', 'distinct:ignore_case'],
            'rendemen_persen' => ['nullable', 'numeric', 'between:0,100'],
        ];
    }

    public function messages(): array
    {
        return [
            'nama_kelas.required' => 'Nama kelas wajib diisi',
            'nama_kelas.string' => 'Nama kelas harus berupa teks',
            'nama_kelas.max' => 'Nama kelas maksimal 50 karakter',
            'nama_kelas.unique' => 'Nama kelas sudah ada',
            'jenis_beras.array' => 'Jenis beras harus berupa daftar',
            'jenis_beras.max' => 'Jenis beras maksimal 50',
            'jenis_beras.*.required' => 'Nama jenis beras tidak boleh kosong',
            'jenis_beras.*.string' => 'Nama jenis beras harus berupa teks',
            'jenis_beras.*.max' => 'Nama jenis beras maksimal 50 karakter',
            'jenis_beras.*.distinct' => 'Jenis beras tidak boleh dobel',
            'rendemen_persen.numeric' => 'Rendemen harus berupa angka antara 0 sampai 100',
            'rendemen_persen.between' => 'Rendemen harus berupa angka antara 0 sampai 100',
        ];
    }
}
