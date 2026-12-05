<?php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

/**
 * Texto que no es UTF-8 (un cliente que manda Latin-1, por ejemplo) se rechaza con 422 claro.
 * Sin esto MySQL lo rechaza al guardar y el cliente recibe un 500 sin explicación.
 */
class RejectInvalidUtf8
{
    public function handle(Request $request, Closure $next): Response
    {
        $bad = null;
        $input = $request->input();
        array_walk_recursive($input, function ($value, $key) use (&$bad) {
            if ($bad === null && is_string($value) && ! mb_check_encoding($value, 'UTF-8')) {
                $bad = (string) $key;
            }
        });

        if ($bad !== null) {
            return response()->json([
                'message' => 'El texto enviado no está en UTF-8.',
                'errors' => [$bad => ['El texto de este campo no está en UTF-8.']],
            ], 422);
        }

        return $next($request);
    }
}
