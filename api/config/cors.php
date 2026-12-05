<?php

/*
 * La app móvil no necesita CORS (no es un navegador). Esto es para la versión web de la app o un panel web.
 * La API usa token Bearer, no cookies: permitir "*" no abre ataques CSRF. En producción conviene igual
 * limitarlo a los dominios propios: CORS_ALLOWED_ORIGINS=https://app.tuempresa.com,https://panel.tuempresa.com
 */
return [
    'paths' => ['api/*'],
    'allowed_methods' => ['*'],
    'allowed_origins' => array_values(array_filter(array_map('trim', explode(',', (string) env('CORS_ALLOWED_ORIGINS', '*'))))),
    'allowed_origins_patterns' => [],
    'allowed_headers' => ['*'],
    'exposed_headers' => ['Idempotent-Replayed'],
    'max_age' => 3600,
    'supports_credentials' => false,
];
