<?php

namespace App\Http\Resources;

use App\Services\EvidenceStorage;
use App\Support\ClientTime;
use Illuminate\Http\Request;

/**
 * La entrega con todo lo que necesita el supervisor: conductor, prueba de entrega con enlaces
 * temporales a firma y foto, incidencias y escaneos.
 *
 * @mixin \App\Models\Delivery
 */
class SupervisorDeliveryResource extends DeliveryResource
{
    public function toArray(Request $request): array
    {
        $evidence = app(EvidenceStorage::class);

        return array_merge(parent::toArray($request), [
            'route_date' => $this->route_date?->toDateString(),
            'driver' => $this->whenLoaded('driver', fn () => $this->driver ? [
                'id' => $this->driver->id,
                'name' => $this->driver->name,
                'vehicle_plate' => $this->driver->vehicle_plate,
            ] : null),
            'proof' => $this->whenLoaded('proof', fn () => $this->proof ? [
                'received_by' => $this->proof->received_by,
                'receiver_document' => $this->proof->receiver_document,
                'notes' => $this->proof->notes,
                'collected_amount' => $this->proof->collected_amount,
                // Cobró distinto a lo esperado (o no cobró): el supervisor debe revisarlo.
                'cod_mismatch' => $this->isCashOnDelivery()
                    && abs(($this->proof->collected_amount ?? 0) - $this->cod_amount) > 0.009,
                'lat' => $this->proof->lat,
                'lng' => $this->proof->lng,
                'completed_at' => ClientTime::iso($this->proof->completed_at),
                'signature_url' => $evidence->url($this->proof->signature_path),
                'photo_url' => $evidence->url($this->proof->photo_path),
            ] : null),
            'incidents' => $this->whenLoaded('incidents', fn () => $this->incidents->map(fn ($i) => [
                'id' => $i->id,
                'reason' => $i->reason->value,
                'reason_label' => $i->reason->label(),
                'notes' => $i->notes,
                'lat' => $i->lat,
                'lng' => $i->lng,
                'reported_at' => ClientTime::iso($i->reported_at),
                'photo_url' => $evidence->url($i->photo_path),
            ])->values()),
            'scans' => $this->whenLoaded('scans', fn () => $this->scans->map(fn ($s) => [
                'code' => $s->code,
                'lat' => $s->lat,
                'lng' => $s->lng,
                'scanned_at' => ClientTime::iso($s->scanned_at),
            ])->values()),
        ]);
    }
}
