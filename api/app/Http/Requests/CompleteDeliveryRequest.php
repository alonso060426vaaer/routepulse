<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

/**
 * Multipart que arma la app al confirmar una entrega. Las reglas no son más estrictas que las de la
 * app (CompleteDelivery en delivery_usecases.dart): si el servidor rechazara algo que la app aceptó,
 * esa entrega quedaría atascada en la cola del teléfono con su firma y su foto.
 */
class CompleteDeliveryRequest extends FormRequest
{
    public function rules(): array
    {
        return [
            'received_by' => ['required', 'string', 'min:3', 'max:120'],
            'receiver_document' => ['nullable', 'string', 'max:20'],
            'notes' => ['nullable', 'string', 'max:1000'],
            'lat' => ['nullable', 'numeric', 'between:-90,90'],
            'lng' => ['nullable', 'numeric', 'between:-180,180'],
            // Si difiere del monto contra entrega no se rechaza: se marca para el supervisor (cod_mismatch).
            'collected_amount' => ['nullable', 'numeric', 'min:0', 'max:999999'],
            'completed_at' => ['required', 'date'],
            'signature' => ['required', 'file', 'mimes:png,jpg,jpeg', 'max:4096'],
            'photo' => ['nullable', 'file', 'mimes:jpg,jpeg,png,webp,heic,heif', 'max:15360'],
        ];
    }

    protected function prepareForValidation(): void
    {
        if (is_string($this->input('received_by'))) {
            $this->merge(['received_by' => trim($this->input('received_by'))]);
        }
    }
}
