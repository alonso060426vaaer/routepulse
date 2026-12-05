<?php

namespace Database\Seeders;

use App\Enums\UserRole;
use App\Models\Delivery;
use App\Models\User;
use Illuminate\Database\Seeder;
use Illuminate\Support\Carbon;

/**
 * Datos de DEMOSTRACIÓN para probar la app en local: un supervisor, dos conductores y su ruta de hoy
 * y de mañana en Arequipa. Clientes y direcciones son inventados.
 *
 *   php artisan migrate:fresh --seed
 *
 * Cuentas (todas con la clave DEMO_PASSWORD de abajo; no usar en producción):
 *   supervisor@routepulse.test · conductor1@routepulse.test · conductor2@routepulse.test
 */
class DatabaseSeeder extends Seeder
{
    public const DEMO_PASSWORD = 'RoutePulse.Demo26';

    /** [cliente, dirección, distrito, referencia, lat, lng, contra entrega, bultos] */
    private const STOPS = [
        ['Rosa Quispe Mamani', 'Calle Mercaderes 212', 'Cercado', 'Frente a la farmacia', -16.3984, -71.5355, null, 1],
        ['Jorge Salas Pinto', 'Av. Ejército 710, of. 302', 'Yanahuara', 'Edificio azul, tercer piso', -16.3907, -71.5442, 150.50, 2],
        ['Lucía Begazo Torres', 'Calle Misti 115', 'Yanahuara', null, -16.3876, -71.5418, null, 1],
        ['Ferretería El Volcán', 'Av. Cayma 420', 'Cayma', 'Portón verde', -16.3792, -71.5450, 89.90, 3],
        ['Miguel Chávez Ruiz', 'Urb. La Rinconada B-14', 'Cerro Colorado', 'Casa de dos pisos, rejas negras', -16.3680, -71.5612, null, 1],
        ['Andrea Valdivia León', 'Av. Dolores 305', 'José Luis Bustamante y Rivero', 'Al costado del grifo', -16.4223, -71.5225, 45.00, 1],
        ['Carlos Medina Flores', 'Calle Los Arces 118', 'Cayma', null, -16.3851, -71.5389, null, 2],
        ['Botica Santa Rosa', 'Av. Kennedy 1520', 'Paucarpata', 'Local esquina', -16.4280, -71.5110, null, 1],
    ];

    public function run(): void
    {
        $hash = bcrypt(self::DEMO_PASSWORD);

        User::updateOrCreate(['email' => 'supervisor@routepulse.test'], [
            'name' => 'Patricia Supervisora',
            'password' => $hash,
            'role' => UserRole::Supervisor,
            'phone' => '959000100',
            'company' => 'RoutePulse Demo',
        ]);

        $drivers = [
            User::updateOrCreate(['email' => 'conductor1@routepulse.test'], [
                'name' => 'Luis Conductor',
                'password' => $hash,
                'role' => UserRole::Driver,
                'phone' => '959000101',
                'vehicle_plate' => 'V2A-481',
                'company' => 'RoutePulse Demo',
            ]),
            User::updateOrCreate(['email' => 'conductor2@routepulse.test'], [
                'name' => 'Marco Conductor',
                'password' => $hash,
                'role' => UserRole::Driver,
                'phone' => '959000102',
                'vehicle_plate' => 'V3B-215',
                'company' => 'RoutePulse Demo',
            ]),
        ];

        $tz = config('routepulse.timezone');
        $today = Carbon::now($tz)->startOfDay();
        $code = 1000;

        foreach ([$today, $today->copy()->addDay()] as $day) {
            foreach ($drivers as $d => $driver) {
                // Paradas de dos en dos (0-1 y 4-5 al conductor 1; 2-3 y 6-7 al 2): ambos tienen alguna contra entrega.
                $stops = array_values(array_filter(self::STOPS, fn ($i) => intdiv($i, 2) % 2 === $d, ARRAY_FILTER_USE_KEY));
                foreach ($stops as $i => [$name, $line, $district, $ref, $lat, $lng, $cod, $bultos]) {
                    $code++;
                    $start = $day->copy()->setTime(9 + $i * 2, 0);
                    $delivery = Delivery::create([
                        'driver_id' => $driver->id,
                        'route_date' => $day->toDateString(),
                        'sequence' => $i + 1,
                        'tracking_code' => sprintf('RP-%06d', $code),
                        'customer_name' => $name,
                        'customer_phone' => '9'.str_pad((string) (59000200 + $code), 8, '0', STR_PAD_LEFT),
                        'customer_document' => str_pad((string) (40000000 + $code * 7), 8, '0', STR_PAD_LEFT),
                        'address_line' => $line,
                        'address_district' => $district,
                        'address_reference' => $ref,
                        'lat' => $lat,
                        'lng' => $lng,
                        'cod_amount' => $cod,
                        'notes' => $cod ? 'Cobrar en efectivo o Yape.' : null,
                        'window_start' => $start->copy()->utc(),
                        'window_end' => $start->copy()->addHours(2)->utc(),
                    ]);
                    for ($b = 1; $b <= $bultos; $b++) {
                        $delivery->packages()->create([
                            'code' => sprintf('PKG-%06d-%d', $code, $b),
                            'description' => "Bulto {$b} de {$bultos}",
                        ]);
                    }
                }
            }
        }
    }
}
