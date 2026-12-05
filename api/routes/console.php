<?php

use Illuminate\Support\Facades\Schedule;

// Limpieza diaria: respuestas idempotentes viejas, puntos GPS fuera de la retención y tokens vencidos.
// En el servidor necesita el cron de Laravel:  * * * * * php /ruta/artisan schedule:run
Schedule::command('model:prune')->dailyAt('03:15')->timezone(config('routepulse.timezone'));
