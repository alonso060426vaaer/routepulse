<?php

namespace App\Http\Controllers\Api\Driver;

use App\Enums\DeliveryStatus;
use App\Exceptions\DeliveryClosedException;
use App\Http\Controllers\Controller;
use App\Http\Requests\CompleteDeliveryRequest;
use App\Http\Requests\RegisterScanRequest;
use App\Http\Requests\ReportIncidentRequest;
use App\Http\Resources\DeliveryResource;
use App\Models\Delivery;
use App\Services\EvidenceStorage;
use App\Support\ClientTime;
use Illuminate\Http\JsonResponse;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;
use Throwable;

/**
 * Lo que el conductor hace en campo. Todas estas rutas pasan por el middleware "idempotent":
 * si el teléfono reenvía la misma operación, recibe la respuesta original sin duplicar nada.
 */
class FieldOperationController extends Controller
{
    public function __construct(private readonly EvidenceStorage $evidence) {}

    /** POST /driver/deliveries/{id}/complete (multipart con firma y foto) -> 201 {data:Entrega} */
    public function complete(CompleteDeliveryRequest $request, int $delivery): JsonResponse
    {
        $driver = $request->user();
        $model = $this->findForDriver($driver->id, $delivery);
        if ($model->status->isClosed()) {
            throw new DeliveryClosedException($model->status);
        }

        $completedAt = ClientTime::parse($request->input('completed_at'));
        $signature = $this->evidence->store($request->file('signature'), $model, 'firma');
        $photo = $request->hasFile('photo') ? $this->evidence->store($request->file('photo'), $model, 'foto') : null;

        try {
            DB::transaction(function () use ($request, $model, $driver, $completedAt, $signature, $photo) {
                // Bloqueo de la fila: dos confirmaciones simultáneas no pueden pasar las dos.
                $locked = Delivery::whereKey($model->id)->lockForUpdate()->firstOrFail();
                if ($locked->status->isClosed()) {
                    throw new DeliveryClosedException($locked->status);
                }

                $locked->proof()->create([
                    'driver_id' => $driver->id,
                    'received_by' => $request->input('received_by'),
                    'receiver_document' => $request->input('receiver_document'),
                    'notes' => $request->input('notes'),
                    'collected_amount' => $request->input('collected_amount'),
                    'lat' => $request->input('lat'),
                    'lng' => $request->input('lng'),
                    'completed_at' => $completedAt,
                    'signature_path' => $signature,
                    'photo_path' => $photo,
                ]);
                $locked->update(['status' => DeliveryStatus::Delivered, 'delivered_at' => $completedAt]);
            });
        } catch (Throwable $e) {
            $this->evidence->delete([$signature, $photo]); // sin registro no deben quedar archivos huérfanos
            throw $e;
        }

        return (new DeliveryResource($model->fresh('packages')))->response()->setStatusCode(201);
    }

    /** POST /driver/deliveries/{id}/incidents (multipart, foto opcional) -> 201 {data:Entrega} */
    public function incident(ReportIncidentRequest $request, int $delivery): JsonResponse
    {
        $driver = $request->user();
        $model = $this->findForDriver($driver->id, $delivery);
        if ($model->status->isClosed()) {
            throw new DeliveryClosedException($model->status);
        }

        $photo = $request->hasFile('photo') ? $this->evidence->store($request->file('photo'), $model, 'incidencia') : null;

        try {
            DB::transaction(function () use ($request, $model, $driver, $photo) {
                $locked = Delivery::whereKey($model->id)->lockForUpdate()->firstOrFail();
                if ($locked->status->isClosed()) {
                    throw new DeliveryClosedException($locked->status);
                }

                $locked->incidents()->create([
                    'driver_id' => $driver->id,
                    'reason' => $request->input('reason'),
                    'notes' => $request->input('notes'),
                    'lat' => $request->input('lat'),
                    'lng' => $request->input('lng'),
                    'reported_at' => ClientTime::parse($request->input('reported_at')),
                    'photo_path' => $photo,
                ]);
                // Sigue abierta: si el cliente aparece, el conductor aún puede entregarla.
                $locked->update(['status' => DeliveryStatus::Incident]);
            });
        } catch (Throwable $e) {
            $this->evidence->delete([$photo]);
            throw $e;
        }

        return (new DeliveryResource($model->fresh('packages')))->response()->setStatusCode(201);
    }

    /** POST /driver/deliveries/{id}/scans {code, lat, lng, scanned_at} -> 201 */
    public function scan(RegisterScanRequest $request, int $delivery): JsonResponse
    {
        $driver = $request->user();
        $model = $this->findForDriver($driver->id, $delivery);
        $code = trim($request->input('code'));

        if (! $model->matchesCode($code)) {
            throw ValidationException::withMessages(['code' => "El código {$code} no pertenece a esta entrega."]);
        }

        $scan = DB::transaction(function () use ($request, $model, $driver, $code) {
            $scan = $model->scans()->create([
                'driver_id' => $driver->id,
                'code' => $code,
                'lat' => $request->input('lat'),
                'lng' => $request->input('lng'),
                'scanned_at' => ClientTime::parse($request->input('scanned_at')),
            ]);
            // El paquete ya está en manos del conductor: pasa a "en camino".
            if ($model->status === DeliveryStatus::Pending) {
                $model->update(['status' => DeliveryStatus::InTransit]);
            }

            return $scan;
        });

        return response()->json([
            'data' => [
                'id' => $scan->id,
                'code' => $scan->code,
                'scanned_at' => ClientTime::iso($scan->scanned_at),
                'delivery' => new DeliveryResource($model->fresh('packages')),
            ],
        ], 201);
    }

    private function findForDriver(int $driverId, int $deliveryId): Delivery
    {
        return Delivery::forDriver($driverId)->with('packages')->findOrFail($deliveryId);
    }
}
