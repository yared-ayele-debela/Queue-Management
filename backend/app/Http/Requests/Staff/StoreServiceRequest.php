<?php

namespace App\Http\Requests\Staff;

use Illuminate\Foundation\Http\FormRequest;

class StoreServiceRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    /**
     * @return array<string, mixed>
     */
    public function rules(): array
    {
        return [
            'name' => ['required', 'string', 'min:1', 'max:100'],
            'avg_duration_minutes' => ['required', 'integer', 'min:1', 'max:480'],
            'is_active' => ['sometimes', 'boolean'],
        ];
    }
}
