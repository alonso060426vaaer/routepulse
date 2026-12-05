<?php

/*
 * Router para el servidor de desarrollo de PHP (lo mismo que hace "php artisan serve", pero sin
 * depender de la carpeta desde donde se lance). Solo para probar en local:
 *
 *   php -S 0.0.0.0:8780 -t public dev-server.php
 *
 * En producción el servidor web (Apache/Nginx) apunta directo a la carpeta public/.
 */
chdir(__DIR__.'/public');

$uri = urldecode(parse_url($_SERVER['REQUEST_URI'], PHP_URL_PATH) ?? '');
if ($uri !== '/' && is_file(__DIR__.'/public'.$uri)) {
    return false;
}

require __DIR__.'/public/index.php';
