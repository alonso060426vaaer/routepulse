<?php

namespace App\Enums;

/** Mismos códigos que IncidentReason.apiCode en la app. */
enum IncidentReason: string
{
    case CustomerAbsent = 'customer_absent';
    case WrongAddress = 'wrong_address';
    case Rejected = 'rejected';
    case DamagedPackage = 'damaged_package';
    case UnsafeZone = 'unsafe_zone';
    case Other = 'other';

    public function label(): string
    {
        return match ($this) {
            self::CustomerAbsent => 'Cliente ausente',
            self::WrongAddress => 'Dirección incorrecta',
            self::Rejected => 'Cliente rechazó el pedido',
            self::DamagedPackage => 'Paquete dañado',
            self::UnsafeZone => 'Zona insegura / sin acceso',
            self::Other => 'Otro motivo',
        };
    }
}
