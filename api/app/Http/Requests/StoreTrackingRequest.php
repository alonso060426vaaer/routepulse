<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

/** Lote de puntos GPS. La app manda hasta 20 por envío; se aceptan más por si se acumularon sin señal. */
class StoreTrackingRequest extends FormRequest
{
    public function rules(): array
    {
        return [
            'points' => ['required', 'array', 'min:1', 'max:1000'],
            'points.*.lat' => ['required', 'numeric', 'between:-90,90'],
            'points.*.lng' => ['required', 'numeric', 'between:-180,180'],
            'points.*.accuracy' => ['nullable', 'numeric'],
            'points.*.speed' => ['nullable', 'numeric'],
            'points.*.heading' => ['nullable', 'numeric'],
            'points.*.recorded_at' => ['required', 'date'],
        ];
    }
}
