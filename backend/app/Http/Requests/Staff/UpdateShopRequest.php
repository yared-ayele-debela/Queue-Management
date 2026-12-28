<?php

namespace App\Http\Requests\Staff;

use App\Enums\ShopType;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class UpdateShopRequest extends FormRequest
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
            'name' => ['sometimes', 'required', 'string', 'min:2', 'max:120'],
            'type' => ['sometimes', 'required', Rule::enum(ShopType::class)],
            'timezone' => ['sometimes', 'required', 'string', 'timezone:all'],
            'address' => ['nullable', 'string', 'max:255'],
            'latitude' => ['nullable', 'numeric', 'between:-90,90', 'required_with:longitude'],
            'longitude' => ['nullable', 'numeric', 'between:-180,180', 'required_with:latitude'],
            'no_show_minutes' => ['sometimes', 'required', 'integer', 'min:1', 'max:60'],
            'notify_before_count' => ['sometimes', 'required', 'integer', 'min:0', 'max:20'],
        ];
    }
}
