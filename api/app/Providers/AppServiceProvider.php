<?php

namespace App\Providers;

use App\Services\JwtService;
use Illuminate\Cache\RateLimiting\Limit;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Auth;
use Illuminate\Support\Facades\RateLimiter;
use Illuminate\Support\ServiceProvider;
use Illuminate\Support\Str;

class AppServiceProvider extends ServiceProvider
{
    public function register(): void
    {
        $this->app->singleton(JwtService::class);
    }

    public function boot(): void
    {
        // Guard "api": lee el Bearer, lo valida contra api_tokens y deja el token a mano para /auth/logout.
        Auth::viaRequest('jwt', function (Request $request) {
            $bearer = $request->bearerToken();
            if (! $bearer) {
                return null;
            }
            $token = app(JwtService::class)->validate($bearer);
            if (! $token) {
                return null;
            }
            $request->attributes->set('api_token', $token);

            return $token->user;
        });

        // 5 intentos por minuto por correo + IP: frena a quien prueba claves.
        RateLimiter::for('login', function (Request $request) {
            $email = Str::lower((string) $request->input('email'));

            return Limit::perMinute(5)->by($email.'|'.$request->ip())->response(fn () => response()->json([
                'message' => 'Demasiados intentos. Espera un minuto y vuelve a probar.',
            ], 429));
        });

        // Holgado para la app: la cola puede vaciar decenas de operaciones al recuperar señal.
        RateLimiter::for('api', fn (Request $request) => Limit::perMinute(240)->by($request->user()?->id ?: $request->ip()));
    }
}
