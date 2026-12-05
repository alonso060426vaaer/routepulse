<?php

namespace Tests\Feature;

use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class AuthTest extends TestCase
{
    use RefreshDatabase;

    private function driver(array $attrs = []): User
    {
        return User::factory()->create(['email' => 'luis@routepulse.test', 'password' => 'Secreta.2026'] + $attrs);
    }

    public function test_login_devuelve_token_y_usuario_con_la_forma_que_lee_la_app(): void
    {
        $user = $this->driver(['vehicle_plate' => 'V2A-481']);

        $this->postJson('/api/v1/auth/login', [
            'email' => 'LUIS@routepulse.test ',
            'password' => 'Secreta.2026',
            'device_name' => 'RoutePulse android',
        ])
            ->assertOk()
            ->assertJsonStructure(['token', 'token_type', 'expires_at', 'user' => ['id', 'name', 'email', 'role', 'phone', 'vehicle_plate', 'company']])
            ->assertJsonPath('user.id', $user->id)
            ->assertJsonPath('user.role', 'driver')
            ->assertJsonPath('user.vehicle_plate', 'V2A-481');

        $this->assertDatabaseHas('api_tokens', ['user_id' => $user->id, 'device_name' => 'RoutePulse android']);
    }

    public function test_clave_incorrecta_da_422_con_mensaje_en_espanol(): void
    {
        $this->driver();

        $this->postJson('/api/v1/auth/login', ['email' => 'luis@routepulse.test', 'password' => 'otra'])
            ->assertStatus(422)
            ->assertJsonPath('errors.email.0', 'Correo o contraseña incorrectos.');
    }

    public function test_correo_vacio_da_error_de_validacion_en_espanol(): void
    {
        $this->postJson('/api/v1/auth/login', ['password' => 'x'])
            ->assertStatus(422)
            ->assertJsonPath('errors.email.0', 'Falta el correo.');
    }

    public function test_usuario_desactivado_no_entra(): void
    {
        $this->driver(['is_active' => false]);

        $this->postJson('/api/v1/auth/login', ['email' => 'luis@routepulse.test', 'password' => 'Secreta.2026'])
            ->assertStatus(422)
            ->assertJsonPath('errors.email.0', 'Tu usuario está desactivado. Habla con tu supervisor.');
    }

    public function test_me_sin_token_da_401_json(): void
    {
        $this->getJson('/api/v1/auth/me')
            ->assertStatus(401)
            ->assertJsonPath('message', 'Tu sesión venció o no es válida. Vuelve a ingresar.');

        // Aunque el cliente no pida JSON, bajo /api la respuesta sigue siendo JSON.
        $this->get('/api/v1/auth/me')->assertStatus(401)->assertHeader('Content-Type', 'application/json');
    }

    public function test_me_con_token_devuelve_el_usuario(): void
    {
        $user = $this->driver();

        $this->asUser($user)->getJson('/api/v1/auth/me')->assertOk()->assertJsonPath('user.email', 'luis@routepulse.test');
    }

    public function test_logout_revoca_el_token(): void
    {
        $user = $this->driver();
        $this->asUser($user)->postJson('/api/v1/auth/logout')->assertNoContent();

        $this->freshAuth()->getJson('/api/v1/auth/me')->assertStatus(401);
    }

    public function test_token_alterado_o_vencido_no_sirve(): void
    {
        $user = $this->driver();
        $jwt = $this->tokenFor($user);

        $this->freshAuth()->withToken($jwt.'x')->getJson('/api/v1/auth/me')->assertStatus(401);

        $this->travel(config('routepulse.jwt.ttl_hours') + 1)->hours();
        $this->freshAuth()->withToken($jwt)->getJson('/api/v1/auth/me')->assertStatus(401);
    }

    public function test_desactivar_al_conductor_corta_su_sesion_en_el_siguiente_pedido(): void
    {
        $user = $this->driver();
        $this->asUser($user)->getJson('/api/v1/auth/me')->assertOk();

        $user->update(['is_active' => false]);

        $this->freshAuth()->getJson('/api/v1/auth/me')->assertStatus(401);
    }

    public function test_login_se_frena_tras_cinco_intentos(): void
    {
        $this->driver();
        for ($i = 0; $i < 5; $i++) {
            $this->postJson('/api/v1/auth/login', ['email' => 'luis@routepulse.test', 'password' => 'mal'])->assertStatus(422);
        }

        $this->postJson('/api/v1/auth/login', ['email' => 'luis@routepulse.test', 'password' => 'Secreta.2026'])
            ->assertStatus(429)
            ->assertJsonPath('message', 'Demasiados intentos. Espera un minuto y vuelve a probar.');
    }
}
