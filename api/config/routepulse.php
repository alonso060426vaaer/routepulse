<?php

return [

    'jwt' => [
        // Si no se define, se deriva de APP_KEY. Definirlo aparte permite rotarlo sin tocar APP_KEY
        // (rotarlo cierra la sesión de todos los teléfonos).
        'secret' => env('JWT_SECRET'),
        // Un conductor puede pasar el día entero sin señal: el token dura una semana por defecto.
        // Igual se puede cortar antes: cada token tiene su fila en api_tokens y se revoca ahí.
        'ttl_hours' => (int) env('JWT_TTL_HOURS', 168),
        'issuer' => env('JWT_ISSUER', env('APP_URL', 'routepulse')),
    ],

    // Zona horaria del negocio: define qué es "hoy" para una ruta y cómo se muestran las horas.
    // Las fechas se guardan en UTC.
    'timezone' => env('ROUTEPULSE_TIMEZONE', 'America/Lima'),

    // Días que se guardan las respuestas por Idempotency-Key (la app pide al menos 7).
    'idempotency_days' => (int) env('IDEMPOTENCY_DAYS', 10),

    // Días que se guardan los puntos GPS de los conductores.
    'tracking_days' => (int) env('TRACKING_RETENTION_DAYS', 90),

    // Disco donde se guardan firmas y fotos. "local" = storage/app/private (no es público).
    'evidence_disk' => env('EVIDENCE_DISK', 'local'),

    // Minutos que dura un enlace firmado a una firma o foto (vista del supervisor).
    'evidence_url_minutes' => (int) env('EVIDENCE_URL_MINUTES', 30),

    // Un conductor se considera "en línea" si mandó GPS en estos últimos minutos.
    'online_minutes' => (int) env('ONLINE_MINUTES', 5),
];
