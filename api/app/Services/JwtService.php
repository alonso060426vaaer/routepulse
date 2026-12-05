<?php

namespace App\Services;

use App\Models\ApiToken;
use App\Models\User;
use Firebase\JWT\JWT;
use Firebase\JWT\Key;
use Illuminate\Support\Str;
use Throwable;

/**
 * JWT HS256 con revocación: el token lleva "jti" = id de su fila en api_tokens.
 * Para aceptar un token no basta la firma: la fila debe existir, no estar revocada ni vencida,
 * y el usuario debe seguir activo.
 */
class JwtService
{
    private const ALGO = 'HS256';

    /** Segundos de tolerancia entre el reloj del servidor y el del emisor. */
    private const LEEWAY = 60;

    /** @return array{0: string, 1: ApiToken} */
    public function issue(User $user, ?string $deviceName = null, ?string $ip = null): array
    {
        $now = now();
        $expires = $now->copy()->addHours(max(1, (int) config('routepulse.jwt.ttl_hours')));

        $token = $user->apiTokens()->create([
            'device_name' => $deviceName ? Str::limit($deviceName, 117) : null,
            'ip_address' => $ip,
            'expires_at' => $expires,
            'last_used_at' => $now,
        ]);

        $jwt = JWT::encode([
            'iss' => config('routepulse.jwt.issuer'),
            'sub' => (string) $user->id,
            'jti' => $token->id,
            'role' => $user->role->value,
            'iat' => $now->getTimestamp(),
            'nbf' => $now->getTimestamp(),
            'exp' => $expires->getTimestamp(),
        ], $this->key(), self::ALGO);

        return [$jwt, $token];
    }

    /** Devuelve el token vigente o null si el JWT no sirve por cualquier motivo. */
    public function validate(string $jwt): ?ApiToken
    {
        try {
            JWT::$leeway = self::LEEWAY;
            $claims = JWT::decode($jwt, new Key($this->key(), self::ALGO));
        } catch (Throwable) {
            return null; // firma mala, vencido, mal formado…
        }

        if (($claims->iss ?? null) !== config('routepulse.jwt.issuer') || empty($claims->jti) || empty($claims->sub)) {
            return null;
        }

        $token = ApiToken::with('user')->find($claims->jti);
        if (! $token || ! $token->isUsable() || (string) $token->user_id !== (string) $claims->sub) {
            return null;
        }
        if (! $token->user || ! $token->user->is_active) {
            return null;
        }

        // Registrar el uso como máximo cada 5 minutos para no escribir en cada pedido.
        if (! $token->last_used_at || $token->last_used_at->lt(now()->subMinutes(5))) {
            $token->forceFill(['last_used_at' => now()])->saveQuietly();
        }

        return $token;
    }

    public function revoke(ApiToken $token): void
    {
        $token->forceFill(['revoked_at' => now()])->save();
    }

    /** Cierra todas las sesiones de un usuario (al desactivarlo o cambiarle la clave). */
    public function revokeAll(User $user): int
    {
        return $user->apiTokens()->whereNull('revoked_at')->update(['revoked_at' => now()]);
    }

    private function key(): string
    {
        $secret = config('routepulse.jwt.secret');
        if (is_string($secret) && strlen($secret) >= 32) {
            return $secret;
        }

        // Sin JWT_SECRET propio: se deriva uno de APP_KEY (32 bytes, lo que pide HS256).
        $appKey = (string) config('app.key');
        if (str_starts_with($appKey, 'base64:')) {
            $appKey = base64_decode(substr($appKey, 7));
        }

        return hash_hmac('sha256', 'routepulse-jwt', $appKey, true);
    }
}
