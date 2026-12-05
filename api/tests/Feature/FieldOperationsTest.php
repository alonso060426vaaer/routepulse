<?php

namespace Tests\Feature;

use App\Models\Delivery;
use App\Models\TrackingPoint;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Tests\TestCase;

class FieldOperationsTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        Storage::fake('local');
    }

    public function test_incidencia_con_foto_deja_la_entrega_en_incidencia(): void
    {
        $driver = User::factory()->create();
        $delivery = Delivery::factory()->for($driver, 'driver')->create();

        $this->asUser($driver)->withHeader('Idempotency-Key', 'inc-1')
            ->post("/api/v1/driver/deliveries/{$delivery->id}/incidents", [
                'reason' => 'customer_absent',
                'notes' => 'Nadie abre',
                'reported_at' => now()->utc()->toIso8601String(),
                'photo' => UploadedFile::fake()->image('puerta.jpg'),
            ], ['Accept' => 'application/json'])
            ->assertCreated()
            ->assertJsonPath('data.status', 'incident');

        $this->assertDatabaseHas('delivery_incidents', ['delivery_id' => $delivery->id, 'reason' => 'customer_absent']);
    }

    public function test_motivo_otro_exige_descripcion_y_motivo_inventado_se_rechaza(): void
    {
        $driver = User::factory()->create();
        $delivery = Delivery::factory()->for($driver, 'driver')->create();
        $this->asUser($driver);

        $this->postJson("/api/v1/driver/deliveries/{$delivery->id}/incidents", ['reason' => 'other', 'reported_at' => now()->toIso8601String()])
            ->assertStatus(422)
            ->assertJsonValidationErrors('notes');

        $this->postJson("/api/v1/driver/deliveries/{$delivery->id}/incidents", ['reason' => 'lluvia', 'reported_at' => now()->toIso8601String()])
            ->assertStatus(422)
            ->assertJsonPath('errors.reason.0', 'El valor de el motivo no es válido.');
    }

    public function test_incidencia_sobre_entrega_cerrada_da_409(): void
    {
        $driver = User::factory()->create();
        $delivery = Delivery::factory()->for($driver, 'driver')->create(['status' => 'delivered']);

        $this->asUser($driver)->postJson("/api/v1/driver/deliveries/{$delivery->id}/incidents", ['reason' => 'rejected', 'reported_at' => now()->toIso8601String()])
            ->assertStatus(409);
    }

    public function test_escanear_un_bulto_lo_pone_en_camino_y_un_codigo_ajeno_se_rechaza(): void
    {
        $driver = User::factory()->create();
        $delivery = Delivery::factory()->for($driver, 'driver')->withPackages(2)->create();
        $code = strtolower($delivery->packages()->first()->code); // sin distinguir mayúsculas
        $this->asUser($driver);

        $this->postJson("/api/v1/driver/deliveries/{$delivery->id}/scans", ['code' => $code, 'lat' => -16.39, 'lng' => -71.53, 'scanned_at' => now()->toIso8601String()])
            ->assertCreated()
            ->assertJsonPath('data.delivery.status', 'in_transit');

        $this->postJson("/api/v1/driver/deliveries/{$delivery->id}/scans", ['code' => 'PKG-DE-OTRO'])
            ->assertStatus(422)
            ->assertJsonPath('errors.code.0', 'El código PKG-DE-OTRO no pertenece a esta entrega.');
    }

    public function test_rastreo_guarda_puntos_y_mueve_la_ultima_posicion_solo_hacia_adelante(): void
    {
        $driver = User::factory()->create();
        $this->asUser($driver);
        $t = now()->subMinutes(10);

        $this->postJson('/api/v1/driver/tracking', ['points' => [
            ['lat' => -16.40, 'lng' => -71.53, 'accuracy' => 8, 'speed' => 7.5, 'heading' => 90, 'recorded_at' => $t->toIso8601String()],
            ['lat' => -16.41, 'lng' => -71.54, 'accuracy' => 6, 'speed' => -1, 'heading' => -1, 'recorded_at' => $t->copy()->addMinute()->toIso8601String()],
        ]])->assertStatus(202)->assertJsonPath('accepted', 2);

        // Llega tarde un lote más viejo que se había quedado en la cola: se guarda, pero no retrocede la posición.
        $this->freshAuth()->postJson('/api/v1/driver/tracking', ['points' => [
            ['lat' => -16.30, 'lng' => -71.50, 'recorded_at' => $t->copy()->subHour()->toIso8601String()],
        ]])->assertStatus(202);

        $driver->refresh();
        $this->assertSame(3, TrackingPoint::count());
        $this->assertEqualsWithDelta(-16.41, $driver->last_lat, 0.00001);
        $this->assertNull(TrackingPoint::where('lat', -16.41)->first()->speed, 'velocidad -1 (desconocida) se guarda como null');
    }

    public function test_misma_idempotency_key_en_otra_ruta_da_409(): void
    {
        $driver = User::factory()->create();
        $delivery = Delivery::factory()->for($driver, 'driver')->withPackages()->create();
        $this->asUser($driver)->withHeader('Idempotency-Key', 'misma-clave');

        $this->postJson('/api/v1/driver/tracking', ['points' => [['lat' => -16.4, 'lng' => -71.5, 'recorded_at' => now()->toIso8601String()]]])
            ->assertStatus(202);
        $this->freshAuth()->postJson("/api/v1/driver/deliveries/{$delivery->id}/scans", ['code' => $delivery->tracking_code])
            ->assertStatus(409);
    }
}
