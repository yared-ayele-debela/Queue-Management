<?php

namespace App\Http\Requests\Public;

use Illuminate\Foundation\Http\FormRequest;

class JoinQueueRequest extends FormRequest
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
            'phone' => ['required', 'string', 'min:7', 'max:25', 'regex:/^[0-9+\-\s()]+$/'],
            'queue_id' => ['required', 'integer'],
            'service_id' => ['nullable', 'integer'],
            'device_token' => ['required', 'uuid'],
            'daily_code' => ['required', 'string', 'max:16'],
            'party_size' => ['nullable', 'integer', 'min:1', 'max:20'],
            'lat' => ['nullable', 'numeric', 'between:-90,90', 'required_with:lng'],
            'lng' => ['nullable', 'numeric', 'between:-180,180', 'required_with:lat'],
        ];
    }
}
