<?php

namespace App\Http\Controllers\Api\Driver;

use App\Http\Controllers\Controller;
use App\Http\Requests\StoreTrackingRequest;
use App\Models\TrackingPoint;
use App\Support\ClientTime;
use Illuminate\Http\JsonResponse;
use Illuminate\Support\Facades\DB;

class TrackingController extends Controller
{
    /** POST /driver/tracking {points:[{lat, lng, accuracy, speed, heading, recorded_at}]} -> 202 */
    public function store(StoreTrackingRequest $request): JsonResponse
    {
        $driver = $request->user();
        $now = now();
        $rows = [];
        $latest = null;

        foreach ($request->validated('points') as $p) {
            $at = ClientTime::parse($p['recorded_at']);
            $rows[] = [
                'driver_id' => $driver->id,
                'lat' => $p['lat'],
                'lng' => $p['lng'],
                'accuracy' => $this->positive($p['accuracy'] ?? null),
                // iOS manda -1 cuando no conoce la velocidad o el rumbo.
                'speed' => $this->positive($p['speed'] ?? null),
                'heading' => $this->positive($p['heading'] ?? null),
                'recorded_at' => $at,
                'created_at' => $now,
            ];
            if ($latest === null || $at->greaterThan($latest['recorded_at'])) {
                $latest = end($rows);
            }
        }

        DB::transaction(function () use ($rows, $latest, $driver) {
            foreach (array_chunk($rows, 250) as $chunk) {
                TrackingPoint::insert($chunk);
            }
            // Los lotes pueden llegar desordenados (cola sin señal): solo se avanza, nunca se retrocede.
            if (! $driver->last_location_at || $latest['recorded_at']->greaterThan($driver->last_location_at)) {
                $driver->forceFill([
                    'last_lat' => $latest['lat'],
                    'last_lng' => $latest['lng'],
                    'last_location_at' => $latest['recorded_at'],
                ])->save();
            }
        });

        return response()->json(['accepted' => count($rows)], 202);
    }

    private function positive(mixed $value): ?float
    {
        return is_numeric($value) && $value >= 0 ? (float) $value : null;
    }
}
