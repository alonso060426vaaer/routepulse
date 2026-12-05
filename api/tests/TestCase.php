<?php

namespace Tests;

use App\Models\User;
use App\Services\JwtService;
use Illuminate\Foundation\Testing\TestCase as BaseTestCase;

abstract class TestCase extends BaseTestCase
{
    /** JWT real (firma + fila en api_tokens), no un atajo de Laravel: así se prueba el guard completo. */
    protected function tokenFor(User $user): string
    {
        [$jwt] = app(JwtService::class)->issue($user, 'phpunit');

        return $jwt;
    }

    /** Los siguientes pedidos van con el token de este usuario. */
    protected function asUser(User $user): static
    {
        return $this->freshAuth()->withToken($this->tokenFor($user));
    }

    /**
     * El guard guarda al usuario durante toda la prueba (en producción cada pedido es nuevo).
     * Olvidarlo obliga a validar el token otra vez, como pasa entre dos pedidos reales.
     */
    protected function freshAuth(): static
    {
        $this->app['auth']->forgetGuards();

        return $this;
    }
}
