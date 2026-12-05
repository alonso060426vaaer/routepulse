<?php

namespace App\Http\Controllers\Api\Driver;

use App\Http\Controllers\Controller;
use App\Http\Resources\DeliveryResource;
use App\Models\Delivery;
use App\Support\ClientTime;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

/** Ruta del conductor autenticado. Solo ve lo que tiene asignado. */
class DeliveryController extends Controller
{
    /** GET /driver/deliveries?date=YYYY-MM-DD -> {data:[Entrega…]} en orden de parada */
    public function index(Request $request): AnonymousResourceCollection
    {
        $data = $request->validate(['date' => ['nullable', 'date_format:Y-m-d']]);

        $deliveries = Delivery::query()
            ->forDriver($request->user()->id)
            ->onDate($data['date'] ?? ClientTime::today())
            ->with('packages')
            ->orderBy('sequence')
            ->orderBy('id')
            ->get();

        return DeliveryResource::collection($deliveries);
    }

    /** GET /driver/deliveries/{id} -> {data:Entrega} */
    public function show(Request $request, int $delivery): DeliveryResource
    {
        return new DeliveryResource(
            Delivery::forDriver($request->user()->id)->with('packages')->findOrFail($delivery)
        );
    }
}
