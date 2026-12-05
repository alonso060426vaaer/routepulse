<?php

namespace App\Http\Requests;

use App\Enums\IncidentReason;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class ReportIncidentRequest extends FormRequest
{
    public function rules(): array
    {
        return [
            'reason' => ['required', Rule::enum(IncidentReason::class)],
            'notes' => ['nullable', 'string', 'max:1000', 'required_if:reason,other'],
            'lat' => ['nullable', 'numeric', 'between:-90,90'],
            'lng' => ['nullable', 'numeric', 'between:-180,180'],
            'reported_at' => ['required', 'date'],
            'photo' => ['nullable', 'file', 'mimes:jpg,jpeg,png,webp,heic,heif', 'max:15360'],
        ];
    }
}
