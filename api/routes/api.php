<?php

use App\Http\Controllers\Api\AuthController;
use App\Http\Controllers\Api\Driver\DeliveryController as DriverDeliveryController;
use App\Http\Controllers\Api\Driver\FieldOperationController;
use App\Http\Controllers\Api\Driver\TrackingController;
use App\Http\Controllers\Api\EvidenceController;
use App\Http\Controllers\Api\Supervisor\DeliveryController as SupervisorDeliveryController;
use App\Http\Controllers\Api\Supervisor\DriverController;
use Illuminate\Support\Facades\Route;

/*
| Todas bajo /api/v1 (bootstrap/app.php). La app usa API_URL = https://tu-dominio/api/v1
*/

Route::post('auth/login', [AuthController::class, 'login'])->middleware('throttle:login');

// Firma o foto con enlace firmado que vence (lo arma la vista del supervisor).
Route::get('evidence/{path}', EvidenceController::class)
    ->where('path', '.*')
    ->middleware('signed')
    ->name('evidence.show');

Route::middleware(['auth:api', 'throttle:api'])->group(function () {
    Route::get('auth/me', [AuthController::class, 'me']);
    Route::post('auth/logout', [AuthController::class, 'logout']);

    // Conductor: cada uno solo ve y toca las entregas que tiene asignadas.
    Route::prefix('driver')->group(function () {
        Route::get('deliveries', [DriverDeliveryController::class, 'index']);
        Route::get('deliveries/{delivery}', [DriverDeliveryController::class, 'show'])->whereNumber('delivery');

        Route::middleware('idempotent')->group(function () {
            Route::post('deliveries/{delivery}/scans', [FieldOperationController::class, 'scan'])->whereNumber('delivery');
            Route::post('deliveries/{delivery}/complete', [FieldOperationController::class, 'complete'])->whereNumber('delivery');
            Route::post('deliveries/{delivery}/incidents', [FieldOperationController::class, 'incident'])->whereNumber('delivery');
            Route::post('tracking', [TrackingController::class, 'store']);
        });
    });

    // Supervisor: monitoreo en vivo y armado de rutas.
    Route::prefix('supervisor')->middleware('role:supervisor')->group(function () {
        Route::get('drivers', [DriverController::class, 'index']);
        Route::get('drivers/{driver}/track', [DriverController::class, 'track'])->whereNumber('driver');
        Route::post('drivers/{driver}/revoke-sessions', [DriverController::class, 'revokeSessions'])->whereNumber('driver');

        Route::get('deliveries', [SupervisorDeliveryController::class, 'index']);
        Route::post('deliveries', [SupervisorDeliveryController::class, 'store']);
        Route::get('deliveries/{delivery}', [SupervisorDeliveryController::class, 'show'])->whereNumber('delivery');
        Route::patch('deliveries/{delivery}', [SupervisorDeliveryController::class, 'update'])->whereNumber('delivery');
    });
});
