<?php

namespace Database\Factories;

use App\Models\Delivery;
use App\Models\User;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * @extends Factory<Delivery>
 */
class DeliveryFactory extends Factory
{
    public function definition(): array
    {
        return [
            'driver_id' => User::factory(),
            'route_date' => now(config('routepulse.timezone'))->toDateString(),
            'sequence' => fake()->numberBetween(1, 30),
            'tracking_code' => 'RP-'.fake()->unique()->numerify('######'),
            'status' => 'pending',
            'customer_name' => fake()->name(),
            'customer_phone' => '9'.fake()->numerify('########'),
            'customer_document' => fake()->numerify('########'),
            'address_line' => fake()->streetAddress(),
            'address_district' => 'Cercado',
            'address_reference' => null,
            'lat' => -16.39 + fake()->randomFloat(4, -0.03, 0.03),
            'lng' => -71.53 + fake()->randomFloat(4, -0.03, 0.03),
            'cod_amount' => null,
            'notes' => null,
        ];
    }

    public function cashOnDelivery(float $amount = 150.5): static
    {
        return $this->state(fn () => ['cod_amount' => $amount]);
    }

    public function withPackages(int $count = 1): static
    {
        return $this->afterCreating(function (Delivery $delivery) use ($count) {
            for ($i = 1; $i <= $count; $i++) {
                $delivery->packages()->create(['code' => "PKG-{$delivery->id}-{$i}"]);
            }
        });
    }
}
