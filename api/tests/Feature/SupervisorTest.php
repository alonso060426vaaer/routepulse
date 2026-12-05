<?php

namespace Tests\Feature;

use App\Models\Delivery;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Tests\TestCase;

class SupervisorTest extends TestCase
{
    use RefreshDatabase;

    private User $supervisor;

    protected function setUp(): void
    {
        parent::setUp();
        Storage::fake('local');
        $this->supervisor = User::factory()->supervisor()->create();
    }

    public function test_ve_a_cada_conductor_con_su_avance_y_si_esta_en_linea(): void
    {
        $luis = User::factory()->create(['name' => 'Luis']);
        User::factory()->create(['name' => 'Marco']);
        $today = now(config('routepulse.timezone'))->toDateString();
        Delivery::factory()->for($luis, 'driver')->count(3)->create(['route_date' => $today]);
        Delivery::factory()->for($luis, 'driver')->create(['route_date' => $today, 'status' => 'delivered']);
        $luis->forceFill(['last_lat' => -16.4, 'last_lng' => -71.5, 'last_location_at' => now()->subMinute()])->save();

        $this->asUser($this->supervisor)->getJson('/api/v1/supervisor/drivers')
            ->assertOk()
            ->assertJsonCount(2, 'data')
            ->assertJsonPath('data.0.name', 'Luis')
            ->assertJsonPath('data.0.online', true)
            ->assertJsonPath('data.0.summary.total', 4)
            ->assertJsonPath('data.0.summary.delivered', 1)
            ->assertJsonPath('data.0.summary.pending', 3)
            ->assertJsonPath('data.0.summary.progress', 0.25)
            ->assertJsonPath('data.1.online', false)
            ->assertJsonPath('data.1.last_position', null);
    }

    public function test_ve_la_firma_por_enlace_firmado_y_sin_firma_no_se_abre(): void
    {
        $driver = User::factory()->create();
        $delivery = Delivery::factory()->for($driver, 'driver')->create();
        $this->asUser($driver)->post("/api/v1/driver/deliveries/{$delivery->id}/complete", [
            'received_by' => 'Rosa',
            'completed_at' => now()->toIso8601String(),
            'signature' => UploadedFile::fake()->image('firma.png'),
        ], ['Accept' => 'application/json'])->assertCreated();

        $url = $this->asUser($this->supervisor)->getJson("/api/v1/supervisor/deliveries/{$delivery->id}")
            ->assertOk()
            ->assertJsonPath('data.proof.received_by', 'Rosa')
            ->assertJsonPath('data.driver.id', $driver->id)
            ->json('data.proof.signature_url');

        $this->get($url)->assertOk()->assertHeader('Content-Type', 'image/png');
        $this->get(strtok($url, '?'))->assertForbidden();
    }

    public function test_crea_una_entrega_y_aparece_en_la_ruta_del_conductor(): void
    {
        $driver = User::factory()->create();
        $today = now(config('routepulse.timezone'))->toDateString();

        $id = $this->asUser($this->supervisor)->postJson('/api/v1/supervisor/deliveries', [
            'driver_id' => $driver->id,
            'route_date' => $today,
            'sequence' => 4,
            'customer' => ['name' => 'Ferretería El Volcán', 'phone' => '959111222'],
            'address' => ['line' => 'Av. Cayma 420', 'district' => 'Cayma', 'lat' => -16.3792, 'lng' => -71.545],
            'cod_amount' => 89.9,
            'time_window' => ['from' => "{$today}T09:00:00-05:00", 'to' => "{$today}T11:00:00-05:00"],
            'packages' => [['code' => 'PKG-A'], ['code' => 'PKG-B']],
        ])
            ->assertCreated()
            ->assertJsonPath('data.packages_count', 2)
            ->assertJsonPath('data.time_window.from', "{$today}T09:00:00-05:00")
            ->json('data.id');

        $this->asUser($driver)->getJson('/api/v1/driver/deliveries')
            ->assertOk()
            ->assertJsonPath('data.0.id', $id)
            ->assertJsonPath('data.0.tracking_code', sprintf('RP-%06d', $id));
    }

    public function test_bultos_repetidos_o_conductor_inexistente_se_rechazan(): void
    {
        $this->asUser($this->supervisor)->postJson('/api/v1/supervisor/deliveries', [
            'driver_id' => 999,
            'route_date' => '2026-12-01',
            'customer' => ['name' => 'X'],
            'address' => ['line' => 'Y'],
            'packages' => [['code' => 'PKG-1'], ['code' => 'pkg-1']],
        ])->assertStatus(422)->assertJsonValidationErrors(['driver_id', 'packages.0.code']);
    }

    public function test_reasigna_y_cierra_como_no_entregada_pero_no_toca_una_ya_firmada(): void
    {
        $a = User::factory()->create();
        $b = User::factory()->create();
        $delivery = Delivery::factory()->for($a, 'driver')->create();
        $this->asUser($this->supervisor);

        $this->patchJson("/api/v1/supervisor/deliveries/{$delivery->id}", ['driver_id' => $b->id, 'status' => 'failed'])
            ->assertOk()
            ->assertJsonPath('data.status', 'failed')
            ->assertJsonPath('data.driver.id', $b->id);

        $firmada = Delivery::factory()->create(['status' => 'delivered']);
        $this->patchJson("/api/v1/supervisor/deliveries/{$firmada->id}", ['status' => 'pending'])->assertStatus(409);
        $this->patchJson("/api/v1/supervisor/deliveries/{$firmada->id}", ['status' => 'delivered'])->assertStatus(422);
    }

    public function test_cerrar_las_sesiones_de_un_conductor_lo_saca_de_la_app(): void
    {
        $driver = User::factory()->create();
        $jwt = $this->tokenFor($driver);

        $this->asUser($this->supervisor)->postJson("/api/v1/supervisor/drivers/{$driver->id}/revoke-sessions")
            ->assertOk()
            ->assertJsonPath('revoked', 1);

        $this->freshAuth()->withToken($jwt)->getJson('/api/v1/auth/me')->assertStatus(401);
    }

    public function test_recorrido_gps_del_dia(): void
    {
        $driver = User::factory()->create();
        $driver->trackingPoints()->create(['lat' => -16.4, 'lng' => -71.5, 'recorded_at' => now()]);
        $driver->trackingPoints()->create(['lat' => -16.5, 'lng' => -71.6, 'recorded_at' => now()->subDays(2)]);

        $this->asUser($this->supervisor)->getJson("/api/v1/supervisor/drivers/{$driver->id}/track")
            ->assertOk()
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.lat', -16.4);
    }
}
