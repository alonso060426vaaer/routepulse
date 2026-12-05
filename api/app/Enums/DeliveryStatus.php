<?php

namespace App\Enums;

/** Mismos valores que DeliveryStatus.apiValue en la app. */
enum DeliveryStatus: string
{
    case Pending = 'pending';
    case InTransit = 'in_transit';
    case Delivered = 'delivered';
    case Incident = 'incident';
    case Failed = 'failed';

    /** Ya no admite entrega ni incidencias (igual que isClosed en la app). */
    public function isClosed(): bool
    {
        return $this === self::Delivered || $this === self::Failed;
    }

    public function label(): string
    {
        return match ($this) {
            self::Pending => 'Pendiente',
            self::InTransit => 'En camino',
            self::Delivered => 'Entregado',
            self::Incident => 'Incidencia',
            self::Failed => 'No entregado',
        };
    }
}
