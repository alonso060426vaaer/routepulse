<?php

namespace App\Support;

use Illuminate\Support\Carbon;

/**
 * Horas que manda el teléfono (ISO-8601, normalmente UTC). Se respetan porque la operación pudo
 * hacerse sin señal horas antes de llegar; solo se corrige un reloj adelantado.
 */
final class ClientTime
{
    public static function parse(?string $value): Carbon
    {
        $now = Carbon::now('UTC');
        if ($value === null || trim($value) === '') {
            return $now;
        }
        $time = Carbon::parse($value)->utc();

        // Un teléfono con la hora adelantada no puede registrar entregas "en el futuro".
        return $time->greaterThan($now->copy()->addMinutes(10)) ? $now : $time;
    }

    /** Para la respuesta: en la zona del negocio, con su desfase (ej. 2026-12-01T09:00:00-05:00). */
    public static function iso(?\DateTimeInterface $value): ?string
    {
        return $value ? Carbon::instance($value)->setTimezone(config('routepulse.timezone'))->toIso8601String() : null;
    }

    /** Límites en UTC de un día del negocio (YYYY-MM-DD en America/Lima). */
    public static function dayBounds(string $date): array
    {
        $start = Carbon::createFromFormat('Y-m-d', $date, config('routepulse.timezone'))->startOfDay();

        return [$start->copy()->utc(), $start->copy()->endOfDay()->utc()];
    }

    public static function today(): string
    {
        return Carbon::now(config('routepulse.timezone'))->toDateString();
    }
}
