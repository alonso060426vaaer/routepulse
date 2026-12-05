<?php

namespace App\Http\Middleware;

use App\Models\IdempotencyKey;
use Closure;
use Illuminate\Contracts\Cache\LockTimeoutException;
use Illuminate\Database\UniqueConstraintViolationException;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Cache;
use Symfony\Component\HttpFoundation\Response;

/**
 * La app manda cada operación de campo con "Idempotency-Key" (un UUID por operación) y la reintenta
 * hasta que llega. Si el servidor ya la procesó —el teléfono perdió la señal justo antes de recibir la
 * respuesta— aquí se devuelve la misma respuesta guardada, sin volver a registrar la entrega.
 */
class Idempotency
{
    public function handle(Request $request, Closure $next): Response
    {
        $key = trim((string) $request->header('Idempotency-Key'));
        $user = $request->user();

        if ($key === '' || $user === null) {
            return $next($request);
        }
        if (strlen($key) > 100) {
            return response()->json(['message' => 'La cabecera Idempotency-Key es demasiado larga.'], 400);
        }

        try {
            // Dos envíos simultáneos de la misma operación esperan su turno en vez de procesarse dos veces.
            return Cache::lock("idem:{$user->id}:".sha1($key), 60)
                ->block(15, fn () => $this->process($request, $next, $user->id, $key));
        } catch (LockTimeoutException) {
            return response()->json(['message' => 'Esta operación se está procesando. Reintenta en unos segundos.'], 409);
        }
    }

    private function process(Request $request, Closure $next, int $userId, string $key): Response
    {
        $previous = IdempotencyKey::where('user_id', $userId)->where('key', $key)->first();

        if ($previous) {
            if ($previous->method !== $request->method() || $previous->path !== $request->path()) {
                return response()->json(['message' => 'Esta Idempotency-Key ya se usó para otra operación.'], 409);
            }

            return response($previous->response, $previous->status_code, [
                'Content-Type' => 'application/json',
                'Idempotent-Replayed' => 'true',
            ]);
        }

        $response = $next($request);

        if ($response->isSuccessful()) {
            try {
                IdempotencyKey::create([
                    'user_id' => $userId,
                    'key' => $key,
                    'method' => $request->method(),
                    'path' => $request->path(),
                    'status_code' => $response->getStatusCode(),
                    'response' => (string) $response->getContent(),
                ]);
            } catch (UniqueConstraintViolationException) {
                // otro proceso la guardó primero: la operación igual quedó hecha una sola vez
            }
        }

        return $response;
    }
}
