<?php

namespace App\Http\Controllers\Api\Supervisor;

use App\Enums\DeliveryStatus;
use App\Http\Controllers\Controller;
use App\Http\Requests\SaveDeliveryRequest;
use App\Http\Resources\SupervisorDeliveryResource;
use App\Models\Delivery;
use App\Support\ClientTime;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;
use Illuminate\Support\Arr;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\Rule;

/** Armado de rutas y revisión de entregas (con firma, foto e incidencias). */
class DeliveryController extends Controller
{
    private const RELATIONS = ['driver', 'packages', 'proof', 'incidents'];

    /** GET /supervisor/deliveries?date=&driver_id=&status= */
    public function index(Request $request): AnonymousResourceCollection
    {
        $filters = $request->validate([
            'date' => ['nullable', 'date_format:Y-m-d'],
            'driver_id' => ['nullable', 'integer'],
            'status' => ['nullable', Rule::enum(DeliveryStatus::class)],
            'per_page' => ['nullable', 'integer', 'min:1', 'max:500'],
        ]);

        $deliveries = Delivery::query()
            ->onDate($filters['date'] ?? ClientTime::today())
            ->when($filters['driver_id'] ?? null, fn ($q, $id) => $q->where('driver_id', $id))
            ->when($filters['status'] ?? null, fn ($q, $status) => $q->where('status', $status))
            ->with(self::RELATIONS)
            ->orderBy('driver_id')
            ->orderBy('sequence')
            ->orderBy('id')
            ->paginate($filters['per_page'] ?? 200);

        return SupervisorDeliveryResource::collection($deliveries);
    }

    /** GET /supervisor/deliveries/{id} */
    public function show(int $delivery): SupervisorDeliveryResource
    {
        return new SupervisorDeliveryResource(Delivery::with([...self::RELATIONS, 'scans'])->findOrFail($delivery));
    }

    /** POST /supervisor/deliveries -> 201 */
    public function store(SaveDeliveryRequest $request): JsonResponse
    {
        $delivery = DB::transaction(function () use ($request) {
            $delivery = Delivery::create($this->attributes($request) + [
                // Código provisional único; abajo se reemplaza por RP-000123 si no vino uno.
                'tracking_code' => $request->input('tracking_code') ?: 'TMP-'.uniqid('', true),
            ]);
            if (! $request->filled('tracking_code')) {
                $delivery->update(['tracking_code' => sprintf('RP-%06d', $delivery->id)]);
            }
            $this->syncPackages($delivery, $request);

            return $delivery;
        });

        return (new SupervisorDeliveryResource($delivery->load(self::RELATIONS)))->response()->setStatusCode(201);
    }

    /** PATCH /supervisor/deliveries/{id} — reasignar conductor, fecha u orden; cerrar o reabrir. */
    public function update(SaveDeliveryRequest $request, int $delivery): SupervisorDeliveryResource|JsonResponse
    {
        $model = Delivery::findOrFail($delivery);

        if ($model->status === DeliveryStatus::Delivered && $request->has('status')) {
            return response()->json(['message' => 'No se puede cambiar el estado de una entrega ya confirmada con firma.'], 409);
        }

        DB::transaction(function () use ($request, $model) {
            $attributes = $this->attributes($request);
            if ($request->has('status')) {
                $attributes['status'] = $request->input('status');
            }
            if ($request->filled('tracking_code')) {
                $attributes['tracking_code'] = $request->input('tracking_code');
            }
            $model->update($attributes);
            $this->syncPackages($model, $request);
        });

        return new SupervisorDeliveryResource($model->fresh(self::RELATIONS));
    }

    /** Pasa la forma anidada del JSON (customer, address, time_window) a columnas. Solo lo que vino. */
    private function attributes(SaveDeliveryRequest $request): array
    {
        $data = $request->validated();
        $map = [
            'driver_id' => 'driver_id',
            'route_date' => 'route_date',
            'sequence' => 'sequence',
            'cod_amount' => 'cod_amount',
            'notes' => 'notes',
            'customer.name' => 'customer_name',
            'customer.phone' => 'customer_phone',
            'customer.document' => 'customer_document',
            'address.line' => 'address_line',
            'address.district' => 'address_district',
            'address.reference' => 'address_reference',
            'address.lat' => 'lat',
            'address.lng' => 'lng',
        ];

        $attributes = [];
        foreach ($map as $key => $column) {
            if (Arr::has($data, $key)) {
                $attributes[$column] = Arr::get($data, $key);
            }
        }
        foreach (['from' => 'window_start', 'to' => 'window_end'] as $key => $column) {
            if (Arr::has($data, "time_window.{$key}")) {
                $value = Arr::get($data, "time_window.{$key}");
                $attributes[$column] = $value ? Carbon::parse($value)->utc() : null;
            }
        }
        if (! isset($attributes['sequence']) && $request->isMethod('post')) {
            $attributes['sequence'] = 0;
        }

        return $attributes;
    }

    /** Si vino "packages", la lista de bultos queda exactamente como la mandaron. */
    private function syncPackages(Delivery $delivery, SaveDeliveryRequest $request): void
    {
        if (! $request->has('packages')) {
            return;
        }
        $delivery->packages()->delete();
        foreach ($request->validated('packages', []) as $p) {
            $delivery->packages()->create(['code' => trim($p['code']), 'description' => $p['description'] ?? null]);
        }
    }
}
