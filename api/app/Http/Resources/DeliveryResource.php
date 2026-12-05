<?php

namespace App\Http\Resources;

use App\Support\ClientTime;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * Una entrega tal como la lee DeliveryModel.fromJson en la app (ver "Contrato de la API" en GUIA.md).
 *
 * @mixin \App\Models\Delivery
 */
class DeliveryResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        $packages = $this->relationLoaded('packages') ? $this->packages : $this->packages()->get();

        return [
            'id' => $this->id,
            'tracking_code' => $this->tracking_code,
            'sequence' => $this->sequence,
            'status' => $this->status->value,
            'customer' => [
                'name' => $this->customer_name,
                'phone' => $this->customer_phone,
                'document' => $this->customer_document,
            ],
            'address' => [
                'line' => $this->address_line,
                'district' => $this->address_district,
                'reference' => $this->address_reference,
                'lat' => $this->lat,
                'lng' => $this->lng,
            ],
            'packages' => $packages->map(fn ($p) => ['code' => $p->code, 'description' => $p->description])->values(),
            'packages_count' => max(1, $packages->count()),
            'cod_amount' => $this->cod_amount,
            'notes' => $this->notes,
            'time_window' => [
                'from' => ClientTime::iso($this->window_start),
                'to' => ClientTime::iso($this->window_end),
            ],
            'delivered_at' => ClientTime::iso($this->delivered_at),
            'updated_at' => ClientTime::iso($this->updated_at),
        ];
    }
}
