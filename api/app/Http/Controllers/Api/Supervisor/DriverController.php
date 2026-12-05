<?php

namespace App\Http\Controllers\Api\Supervisor;

use App\Enums\DeliveryStatus;
use App\Enums\UserRole;
use App\Http\Controllers\Controller;
use App\Models\User;
use App\Services\JwtService;
use App\Support\ClientTime;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

/** Monitoreo en vivo: dónde está cada conductor y cómo va su ruta. */
class DriverController extends Controller
{
    /** GET /supervisor/drivers?date=YYYY-MM-DD */
    public function index(Request $request): JsonResponse
    {
        $date = $request->validate(['date' => ['nullable', 'date_format:Y-m-d']])['date'] ?? ClientTime::today();

        $counts = ['deliveries as total' => fn ($q) => $q->onDate($date)];
        foreach (DeliveryStatus::cases() as $status) {
            $counts["deliveries as {$status->value}"] = fn ($q) => $q->onDate($date)->where('status', $status->value);
        }

        $onlineSince = now()->subMinutes(config('routepulse.online_minutes'));
        $drivers = User::query()->where('role', UserRole::Driver->value)->withCount($counts)->orderBy('name')->get();

        return response()->json([
            'date' => $date,
            'data' => $drivers->map(fn (User $u) => [
                'id' => $u->id,
                'name' => $u->name,
                'phone' => $u->phone,
                'vehicle_plate' => $u->vehicle_plate,
                'is_active' => $u->is_active,
                'online' => $u->last_location_at !== null && $u->last_location_at->greaterThanOrEqualTo($onlineSince),
                'last_position' => $u->last_location_at ? [
                    'lat' => $u->last_lat,
                    'lng' => $u->last_lng,
                    'at' => ClientTime::iso($u->last_location_at),
                ] : null,
                'summary' => [
                    'total' => $u->total,
                    'pending' => $u->pending,
                    'in_transit' => $u->in_transit,
                    'delivered' => $u->delivered,
                    'incident' => $u->incident,
                    'failed' => $u->failed,
                    'progress' => $u->total > 0 ? round(($u->delivered + $u->failed) / $u->total, 3) : 0,
                ],
            ])->values(),
        ]);
    }

    /** GET /supervisor/drivers/{id}/track?date=YYYY-MM-DD -> recorrido GPS del día */
    public function track(Request $request, int $driver): JsonResponse
    {
        $date = $request->validate(['date' => ['nullable', 'date_format:Y-m-d']])['date'] ?? ClientTime::today();
        $user = User::where('role', UserRole::Driver->value)->findOrFail($driver);
        [$from, $to] = ClientTime::dayBounds($date);

        $points = $user->trackingPoints()
            ->whereBetween('recorded_at', [$from, $to])
            ->orderBy('recorded_at')
            ->limit(20000)
            ->get(['lat', 'lng', 'accuracy', 'speed', 'heading', 'recorded_at']);

        return response()->json([
            'driver' => ['id' => $user->id, 'name' => $user->name],
            'date' => $date,
            'data' => $points->map(fn ($p) => [
                'lat' => $p->lat,
                'lng' => $p->lng,
                'accuracy' => $p->accuracy,
                'speed' => $p->speed,
                'heading' => $p->heading,
                'recorded_at' => ClientTime::iso($p->recorded_at),
            ])->values(),
        ]);
    }

    /** POST /supervisor/drivers/{id}/revoke-sessions -> cierra la sesión en todos sus teléfonos (equipo perdido). */
    public function revokeSessions(JwtService $jwt, int $driver): JsonResponse
    {
        $user = User::where('role', UserRole::Driver->value)->findOrFail($driver);

        return response()->json(['revoked' => $jwt->revokeAll($user)]);
    }
}
