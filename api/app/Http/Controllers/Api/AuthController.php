<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\LoginRequest;
use App\Http\Resources\UserResource;
use App\Models\User;
use App\Services\JwtService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Response;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Str;
use Illuminate\Validation\ValidationException;

class AuthController extends Controller
{
    public function __construct(private readonly JwtService $jwt) {}

    /** POST /auth/login {email, password, device_name} -> {token, token_type, expires_at, user} */
    public function login(LoginRequest $request): JsonResponse
    {
        $email = Str::lower(trim((string) $request->input('email')));
        $password = (string) $request->input('password');
        $user = User::where('email', $email)->first();

        // Mismo mensaje si el correo no existe o la clave está mal: no se revela qué cuentas existen.
        if (! $user || ! Hash::check($password, $user->password)) {
            throw ValidationException::withMessages(['email' => 'Correo o contraseña incorrectos.']);
        }
        if (! $user->is_active) {
            throw ValidationException::withMessages(['email' => 'Tu usuario está desactivado. Habla con tu supervisor.']);
        }

        if (Hash::needsRehash($user->password)) {
            $user->forceFill(['password' => $password])->save();
        }

        [$jwt, $token] = $this->jwt->issue($user, $request->input('device_name'), $request->ip());

        return response()->json([
            'token' => $jwt,
            'token_type' => 'Bearer',
            'expires_at' => $token->expires_at->toIso8601String(),
            'user' => new UserResource($user),
        ]);
    }

    /** GET /auth/me -> {user} */
    public function me(Request $request): JsonResponse
    {
        return response()->json(['user' => new UserResource($request->user())]);
    }

    /** POST /auth/logout -> 204. Revoca solo el token de este teléfono. */
    public function logout(Request $request): Response
    {
        $token = $request->attributes->get('api_token');
        if ($token) {
            $this->jwt->revoke($token);
        }

        return response()->noContent();
    }
}
