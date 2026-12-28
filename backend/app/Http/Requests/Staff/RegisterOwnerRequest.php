<?php

namespace App\Http\Requests\Staff;

use App\Enums\ShopType;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class RegisterOwnerRequest extends FormRequest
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
            'name' => ['required', 'string', 'min:2', 'max:100'],
            'email' => ['required', 'string', 'email', 'max:255', 'unique:users,email'],
            'password' => ['required', 'string', 'min:8', 'max:100', 'confirmed'],
            'shop_name' => ['required', 'string', 'min:2', 'max:120'],
            'shop_slug' => ['nullable', 'string', 'alpha_dash', 'min:3', 'max:80', 'unique:shops,slug'],
            'shop_type' => ['required', Rule::enum(ShopType::class)],
            'timezone' => ['nullable', 'string', 'timezone:all'],
            'address' => ['nullable', 'string', 'max:255'],
            'no_show_minutes' => ['nullable', 'integer', 'min:1', 'max:60'],
            'notify_before_count' => ['nullable', 'integer', 'min:0', 'max:20'],
            'queues' => ['nullable', 'array', 'max:20'],
            'queues.*.name' => ['required', 'string', 'min:1', 'max:100'],
            'services' => ['nullable', 'array', 'max:30'],
            'services.*.name' => ['required', 'string', 'min:1', 'max:100'],
            'services.*.avg_duration_minutes' => ['required', 'integer', 'min:1', 'max:480'],
        ];
    }
}
