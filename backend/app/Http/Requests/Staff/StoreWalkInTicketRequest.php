<?php

namespace App\Http\Requests\Staff;

use Illuminate\Foundation\Http\FormRequest;

class StoreWalkInTicketRequest extends FormRequest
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
            'queue_id' => ['required', 'integer'],
            'service_id' => ['nullable', 'integer'],
            'customer_name' => ['required', 'string', 'min:2', 'max:100'],
            'customer_phone' => ['nullable', 'string', 'min:7', 'max:25', 'regex:/^[0-9+\-\s()]+$/'],
            'party_size' => ['nullable', 'integer', 'min:1', 'max:20'],
            'notes' => ['nullable', 'string', 'max:500'],
        ];
    }
}
