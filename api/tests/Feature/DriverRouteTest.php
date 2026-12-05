<?php

namespace Tests\Feature;

use App\Models\Delivery;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class DriverRouteTest extends TestCase
{
    use RefreshDatabase;

    public function test_la_ruta_trae_solo_lo_del_conductor_en_orden_y_con_la_forma_del_contrato(): void
    {
        $driver = User::factory()->create();
        $other = User::factory()->create();
        $today = now(config('routepulse.timezone'))->toDateString();

        Delivery::factory()->for($driver, 'driver')->withPackages(2)->cashOnDelivery(150.5)->create(['sequence' => 2, 'route_date' => $today]);
        Delivery::factory()->for($driver, 'driver')->create(['sequence' => 1, 'route_date' => $today]);
        Delivery::factory()->for($driver, 'driver')->create(['sequence' => 1, 'route_date' => now()->addDays(3)->toDateString()]);
        Delivery::factory()->for($other, 'driver')->create(['route_date' => $today]);

        $response = $this->asUser($driver)->getJson("/api/v1/driver/deliveries?date={$today}")->assertOk();

        $response->assertJsonCount(2, 'data')
            ->assertJsonPath('data.0.sequence', 1)
            ->assertJsonPath('data.1.sequence', 2)
            ->assertJsonPath('data.1.cod_amount', 150.5)
            ->assertJsonPath('data.1.packages_count', 2)
            ->assertJsonPath('data.1.status', 'pending')
            ->assertJsonPath('data.1.packages.0.code', fn ($code) => str_starts_with($code, 'PKG-'))
            ->assertJsonStructure(['data' => ['*' => [
                'id', 'tracking_code', 'sequence', 'status',
                'customer' => ['name', 'phone', 'document'],
                'address' => ['line', 'district', 'reference', 'lat', 'lng'],
                'packages' => ['*' => ['code']],
                'packages_count', 'cod_amount', 'notes',
                'time_window' => ['from', 'to'],
                'delivered_at', 'updated_at',
            ]]]);
    }

    public function test_sin_fecha_usa_el_dia_de_hoy_del_negocio(): void
    {
        $driver = User::factory()->create();
        Delivery::factory()->for($driver, 'driver')->create(['route_date' => now(config('routepulse.timezone'))->toDateString()]);

        $this->asUser($driver)->getJson('/api/v1/driver/deliveries')->assertOk()->assertJsonCount(1, 'data');
    }

    public function test_fecha_mal_escrita_da_422(): void
    {
        $this->asUser(User::factory()->create())->getJson('/api/v1/driver/deliveries?date=01-12-2026')
            ->assertStatus(422)
            ->assertJsonValidationErrors('date');
    }

    public function test_no_puede_ver_la_entrega_de_otro_conductor(): void
    {
        $driver = User::factory()->create();
        $ajena = Delivery::factory()->create();

        $this->asUser($driver)->getJson("/api/v1/driver/deliveries/{$ajena->id}")
            ->assertNotFound()
            ->assertJsonPath('message', 'No se encontró ese registro o no está asignado a tu usuario.');
    }

    public function test_un_conductor_no_entra_a_lo_del_supervisor(): void
    {
        $this->asUser(User::factory()->create())->getJson('/api/v1/supervisor/drivers')
            ->assertForbidden()
            ->assertJsonPath('message', 'Tu usuario no tiene permiso para esta acción.');
    }
}
