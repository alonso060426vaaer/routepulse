<?php

namespace Tests\Feature;

use App\Models\Delivery;
use App\Models\DeliveryProof;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Tests\TestCase;

/** Confirmar entrega tal como lo manda la app: multipart con firma PNG, foto JPG e Idempotency-Key. */
class CompleteDeliveryTest extends TestCase
{
    use RefreshDatabase;

    private User $driver;

    private Delivery $delivery;

    protected function setUp(): void
    {
        parent::setUp();
        Storage::fake('local');
        $this->driver = User::factory()->create();
        $this->delivery = Delivery::factory()->for($this->driver, 'driver')->withPackages()->create();
    }

    private function payload(array $overrides = []): array
    {
        return array_merge([
            'received_by' => 'Rosa Quispe',
            'receiver_document' => '40123456',
            'notes' => 'Dejado en recepción',
            'lat' => '-16.3984',
            'lng' => '-71.5355',
            'completed_at' => now()->subMinutes(3)->utc()->format('Y-m-d\TH:i:s.u\Z'),
            'signature' => UploadedFile::fake()->image('firma.png', 600, 300),
            'photo' => UploadedFile::fake()->image('foto.jpg', 1200, 900),
        ], $overrides);
    }

    private function complete(array $payload, string $key = 'op-1')
    {
        return $this->withHeader('Idempotency-Key', $key)
            ->post("/api/v1/driver/deliveries/{$this->delivery->id}/complete", $payload, ['Accept' => 'application/json']);
    }

    public function test_confirma_la_entrega_guarda_firma_y_foto_y_la_cierra(): void
    {
        $this->asUser($this->driver);

        $this->complete($this->payload())
            ->assertCreated()
            ->assertJsonPath('data.status', 'delivered')
            ->assertJsonPath('data.id', $this->delivery->id);

        $proof = DeliveryProof::firstOrFail();
        $this->assertSame('Rosa Quispe', $proof->received_by);
        $this->assertSame($this->driver->id, $proof->driver_id);
        Storage::disk('local')->assertExists($proof->signature_path);
        Storage::disk('local')->assertExists($proof->photo_path);
        $this->assertStringStartsWith("evidencias/", $proof->signature_path);
        $this->assertNotNull($this->delivery->fresh()->delivered_at);
    }

    public function test_reenviar_la_misma_operacion_devuelve_la_misma_respuesta_sin_duplicar(): void
    {
        $this->asUser($this->driver);
        $first = $this->complete($this->payload())->assertCreated();

        // El teléfono perdió la respuesta y reintenta con la misma clave.
        $this->freshAuth();
        $second = $this->complete($this->payload())->assertCreated()->assertHeader('Idempotent-Replayed', 'true');

        $this->assertSame($first->json(), $second->json());
        $this->assertSame(1, DeliveryProof::count());
        $this->assertCount(2, Storage::disk('local')->allFiles('evidencias'), 'el reintento no debe guardar archivos nuevos');
    }

    public function test_otra_confirmacion_de_una_entrega_ya_cerrada_da_409(): void
    {
        $this->asUser($this->driver);
        $this->complete($this->payload(), 'op-1')->assertCreated();

        $this->freshAuth();
        $this->complete($this->payload(), 'op-2')
            ->assertStatus(409)
            ->assertJsonPath('message', 'Esta entrega ya fue confirmada.');
        $this->assertSame(1, DeliveryProof::count());
    }

    public function test_sin_firma_no_se_confirma(): void
    {
        $payload = $this->payload();
        unset($payload['signature']);

        $this->asUser($this->driver)->complete($payload)
            ->assertStatus(422)
            ->assertJsonPath('errors.signature.0', 'Falta la firma.');
        $this->assertSame('pending', $this->delivery->fresh()->status->value);
    }

    public function test_texto_que_no_es_utf8_se_rechaza_con_422_y_no_con_500(): void
    {
        $this->asUser($this->driver)->complete($this->payload(['notes' => "Recibi\xF3 en la puerta"])) // Latin-1
            ->assertStatus(422)
            ->assertJsonPath('errors.notes.0', 'El texto de este campo no está en UTF-8.');
        $this->assertSame(0, DeliveryProof::count());
    }

    public function test_contra_entrega_con_monto_distinto_se_acepta_y_queda_marcado_para_el_supervisor(): void
    {
        $this->delivery->update(['cod_amount' => 150.50]);
        $this->asUser($this->driver)->complete($this->payload(['collected_amount' => '100']))->assertCreated();

        $supervisor = User::factory()->supervisor()->create();
        $this->asUser($supervisor)->getJson("/api/v1/supervisor/deliveries/{$this->delivery->id}")
            ->assertOk()
            ->assertJsonPath('data.proof.collected_amount', 100)
            ->assertJsonPath('data.proof.cod_mismatch', true);
    }

    public function test_se_puede_entregar_despues_de_una_incidencia(): void
    {
        $this->delivery->update(['status' => 'incident']);

        $this->asUser($this->driver)->complete($this->payload())->assertCreated()->assertJsonPath('data.status', 'delivered');
    }

    public function test_respeta_la_hora_del_telefono_pero_no_acepta_horas_futuras(): void
    {
        $this->asUser($this->driver);
        $hace2h = now()->subHours(2)->startOfSecond();
        $this->complete($this->payload(['completed_at' => $hace2h->toIso8601String()]))->assertCreated();
        $this->assertTrue(DeliveryProof::first()->completed_at->equalTo($hace2h));

        $otra = Delivery::factory()->for($this->driver, 'driver')->create();
        $this->freshAuth()->withHeader('Idempotency-Key', 'op-futuro')
            ->post("/api/v1/driver/deliveries/{$otra->id}/complete", $this->payload(['completed_at' => now()->addDay()->toIso8601String()]), ['Accept' => 'application/json'])
            ->assertCreated();
        $this->assertTrue($otra->fresh()->delivered_at->lessThanOrEqualTo(now()->addMinute()));
    }

    public function test_no_puede_confirmar_la_entrega_de_otro(): void
    {
        $intruso = User::factory()->create();

        $this->asUser($intruso)->complete($this->payload())->assertNotFound();
        Storage::disk('local')->assertDirectoryEmpty('/');
    }
}
