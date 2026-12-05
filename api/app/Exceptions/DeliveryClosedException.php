<?php

namespace App\Exceptions;

use App\Enums\DeliveryStatus;
use Exception;
use Illuminate\Http\JsonResponse;

/**
 * La entrega ya está cerrada (entregada o no entregada). Responde 409: la app lo toma como
 * "ya estaba registrada" y saca la operación de su cola sin insistir.
 */
class DeliveryClosedException extends Exception
{
    public function __construct(public readonly DeliveryStatus $status)
    {
        parent::__construct($status === DeliveryStatus::Delivered
            ? 'Esta entrega ya fue confirmada.'
            : 'Esta entrega ya fue cerrada como no entregada.');
    }

    public function render(): JsonResponse
    {
        return response()->json(['message' => $this->getMessage(), 'status' => $this->status->value], 409);
    }
}
