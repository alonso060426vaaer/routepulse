<?php

use App\Http\Middleware\EnsureRole;
use App\Http\Middleware\Idempotency;
use App\Http\Middleware\RejectInvalidUtf8;
use Illuminate\Auth\Access\AuthorizationException;
use Illuminate\Auth\AuthenticationException;
use Illuminate\Database\Eloquent\ModelNotFoundException;
use Illuminate\Foundation\Application;
use Illuminate\Foundation\Configuration\Exceptions;
use Illuminate\Foundation\Configuration\Middleware;
use Illuminate\Http\Request;
use Symfony\Component\HttpKernel\Exception\AccessDeniedHttpException;
use Symfony\Component\HttpKernel\Exception\MethodNotAllowedHttpException;
use Symfony\Component\HttpKernel\Exception\NotFoundHttpException;

return Application::configure(basePath: dirname(__DIR__))
    ->withRouting(
        web: __DIR__.'/../routes/web.php',
        api: __DIR__.'/../routes/api.php',
        apiPrefix: 'api/v1',
        commands: __DIR__.'/../routes/console.php',
        health: '/up',
    )
    ->withMiddleware(function (Middleware $middleware): void {
        $middleware->alias([
            'role' => EnsureRole::class,
            'idempotent' => Idempotency::class,
        ]);
        $middleware->api(prepend: [RejectInvalidUtf8::class]);
        // Sin sesión no hay a dónde redirigir: es una API. El 401 en JSON lo arma withExceptions.
        $middleware->redirectGuestsTo(fn (Request $request) => $request->is('api/*') ? null : '/');
        // Los proxies de confianza (cPanel, Cloudflare, Nginx) se leen de config/trustedproxy.php.
    })
    ->withExceptions(function (Exceptions $exceptions): void {
        $isApi = fn (Request $request) => $request->is('api/*') || $request->expectsJson();

        // Todo lo que pase bajo /api responde JSON, aunque el cliente olvide "Accept: application/json".
        $exceptions->shouldRenderJsonWhen(fn (Request $request) => $isApi($request));

        $exceptions->render(function (AuthenticationException $e, Request $request) use ($isApi) {
            if ($isApi($request)) {
                return response()->json(['message' => 'Tu sesión venció o no es válida. Vuelve a ingresar.'], 401);
            }
        });
        $exceptions->render(function (AuthorizationException|AccessDeniedHttpException $e, Request $request) use ($isApi) {
            if ($isApi($request)) {
                return response()->json(['message' => 'Tu usuario no tiene permiso para esta acción.'], 403);
            }
        });
        $exceptions->render(function (NotFoundHttpException $e, Request $request) use ($isApi) {
            if ($isApi($request)) {
                $message = $e->getPrevious() instanceof ModelNotFoundException
                    ? 'No se encontró ese registro o no está asignado a tu usuario.'
                    : 'Ruta no encontrada.';

                return response()->json(['message' => $message], 404);
            }
        });
        $exceptions->render(function (MethodNotAllowedHttpException $e, Request $request) use ($isApi) {
            if ($isApi($request)) {
                return response()->json(['message' => 'Método no permitido en esta ruta.'], 405);
            }
        });
    })->create();
