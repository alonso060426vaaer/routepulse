<?php

return [
    // IPs de los proxies en los que se confía para X-Forwarded-For / X-Forwarded-Proto, separadas por coma.
    // "*" = cualquiera (solo si el servidor no es alcanzable sin pasar por el proxy).
    'proxies' => env('TRUSTED_PROXIES') === '*'
        ? '*'
        : array_values(array_filter(array_map('trim', explode(',', (string) env('TRUSTED_PROXIES', ''))))),
];
