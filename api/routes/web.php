<?php

use Illuminate\Support\Facades\Route;

// Es una API: la raíz solo confirma que el servicio responde (la salud completa está en /up).
Route::get('/', fn () => response()->json([
    'service' => 'RoutePulse Pro API',
    'version' => 'v1',
    'base' => url('/api/v1'),
]));
