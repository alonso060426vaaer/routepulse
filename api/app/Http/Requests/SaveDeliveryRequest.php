<?php

namespace App\Http\Requests;

use App\Enums\DeliveryStatus;
use App\Enums\UserRole;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

/**
 * Alta (POST) y cambio (PATCH) de una entrega por el supervisor. Recibe la misma forma anidada que
 * devuelve la API (customer, address, time_window, packages). En PATCH todo es opcional.
 */
class SaveDeliveryRequest extends FormRequest
{
    public function rules(): array
    {
        $creating = $this->isMethod('post');
        $required = $creating ? 'required' : 'sometimes';
        $deliveryId = $this->route('delivery');

        return [
            'driver_id' => ['nullable', Rule::exists('users', 'id')->where('role', UserRole::Driver->value)],
            'route_date' => [$required, 'date_format:Y-m-d'],
            'sequence' => ['nullable', 'integer', 'min:0', 'max:65535'],
            'tracking_code' => ['nullable', 'string', 'max:40', Rule::unique('deliveries', 'tracking_code')->ignore($deliveryId)],

            'customer' => [$required, 'array'],
            'customer.name' => [$creating ? 'required' : 'required_with:customer', 'string', 'max:150'],
            'customer.phone' => ['nullable', 'string', 'max:30'],
            'customer.document' => ['nullable', 'string', 'max:20'],

            'address' => [$required, 'array'],
            'address.line' => [$creating ? 'required' : 'required_with:address', 'string', 'max:255'],
            'address.district' => ['nullable', 'string', 'max:120'],
            'address.reference' => ['nullable', 'string', 'max:255'],
            'address.lat' => ['nullable', 'numeric', 'between:-90,90'],
            'address.lng' => ['nullable', 'numeric', 'between:-180,180'],

            'cod_amount' => ['nullable', 'numeric', 'min:0', 'max:999999'],
            'notes' => ['nullable', 'string', 'max:1000'],
            'time_window' => ['nullable', 'array'],
            'time_window.from' => ['nullable', 'date'],
            'time_window.to' => ['nullable', 'date', 'after_or_equal:time_window.from'],

            // El supervisor solo puede reabrir (pending) o cerrar como no entregada (failed, devolución).
            // "delivered" lo pone únicamente la app con firma; "incident", el conductor al reportar.
            'status' => ['sometimes', Rule::in([DeliveryStatus::Pending->value, DeliveryStatus::Failed->value])],

            'packages' => ['sometimes', 'array', 'max:200'],
            'packages.*.code' => ['required', 'string', 'max:120', 'distinct:ignore_case'],
            'packages.*.description' => ['nullable', 'string', 'max:255'],
        ];
    }
}
