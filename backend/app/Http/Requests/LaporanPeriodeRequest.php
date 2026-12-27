<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

class LaporanPeriodeRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'dari' => ['nullable', 'date_format:Y-m-d'],
            'sampai' => ['nullable', 'date_format:Y-m-d', 'after_or_equal:dari'],
        ];
    }

    public function messages(): array
    {
        return [
            'dari.date_format' => 'Format tanggal harus YYYY-MM-DD',
            'sampai.date_format' => 'Format tanggal harus YYYY-MM-DD',
            'sampai.after_or_equal' => 'Tanggal sampai tidak boleh sebelum tanggal dari',
        ];
    }

    public function rentang(): array
    {
        $validated = $this->validated();

        return [
            $validated['dari'] ?? now()->startOfMonth()->toDateString(),
            $validated['sampai'] ?? now()->toDateString(),
        ];
    }
}
