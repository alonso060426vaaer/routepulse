# RoutePulse Pro — API (Laravel 12)

Backend de la app [RoutePulse Pro](../app/GUIA.md): login con JWT, ruta del conductor,
confirmación de entrega con firma y foto, incidencias, escaneo de bultos, rastreo GPS y vista del supervisor.
Cumple el contrato de la sección «Contrato de la API REST» de `GUIA.md` (la app tiene una prueba que lo verifica).

- Laravel 12 · PHP 8.2+ · MySQL 8 / MariaDB 10.4+
- JWT HS256 con `firebase/php-jwt`, revocable (cada token tiene su fila en `api_tokens`)
- Pruebas: `php artisan test` (37) y `herramientas/prueba-punta-a-punta.sh` contra el servidor real

---

## 1. Levantarlo en local

```powershell
cd api
composer install
copy .env.example .env
php artisan key:generate
php artisan migrate:fresh --seed
php -S 0.0.0.0:8780 -t public dev-server.php
```

- En `.env` pon los datos de tu MySQL/MariaDB (`DB_HOST`, `DB_PORT`, `DB_DATABASE`, `DB_USERNAME`, `DB_PASSWORD`).
- `migrate:fresh --seed` borra y vuelve a crear todo con datos de demostración: un supervisor y dos
  conductores con su ruta de hoy y de mañana en Arequipa. Los correos y la clave de prueba están en
  `database/seeders/DatabaseSeeder.php`. **Esas cuentas son solo para probar.**
- Con `0.0.0.0` lo ve un teléfono en la misma red WiFi (Windows puede pedir permiso de firewall para `php.exe`).
  Para usarlo solo en la PC: `127.0.0.1`.

## 2. Conectar la app

```powershell
cd app
flutter run --dart-define=API_URL=http://192.168.1.50:8780/api/v1
```

- Cambia `192.168.1.50` por la IP de esta PC (`ipconfig` → «Dirección IPv4»). En el emulador de Android: `10.0.2.2`.
- `http://` solo funciona en compilaciones de **depuración** (`flutter run`). El `.apk` de release exige `https://`.

## 3. Endpoints (`/api/v1`)

Todo responde JSON. Con sesión: cabecera `Authorization: Bearer <token>`.

| Ruta | Quién | Qué hace |
|---|---|---|
| `POST /auth/login` | todos | `{email, password, device_name}` → `{token, token_type, expires_at, user}` (5 intentos/minuto) |
| `GET /auth/me` · `POST /auth/logout` | todos | perfil · revoca el token de este teléfono (204) |
| `GET /driver/deliveries?date=YYYY-MM-DD` | conductor | su ruta del día en orden de parada |
| `GET /driver/deliveries/{id}` | conductor | una entrega suya (404 si es de otro) |
| `POST /driver/deliveries/{id}/scans` | conductor | `{code, lat, lng, scanned_at}`; el primer escaneo la pone «en camino» |
| `POST /driver/deliveries/{id}/complete` | conductor | multipart: `received_by`, `receiver_document`, `notes`, `lat`, `lng`, `collected_amount`, `completed_at`, `signature` (PNG), `photo` (opcional) |
| `POST /driver/deliveries/{id}/incidents` | conductor | multipart: `reason`, `notes`, `lat`, `lng`, `reported_at`, `photo` (opcional) |
| `POST /driver/tracking` | conductor | `{points:[{lat, lng, accuracy, speed, heading, recorded_at}]}` → 202 |
| `GET /supervisor/drivers?date=` | supervisor | cada conductor: en línea, última posición y avance |
| `GET /supervisor/drivers/{id}/track?date=` | supervisor | recorrido GPS del día |
| `POST /supervisor/drivers/{id}/revoke-sessions` | supervisor | saca al conductor de todos sus teléfonos (equipo perdido) |
| `GET /supervisor/deliveries?date=&driver_id=&status=` | supervisor | entregas con prueba, firma y foto (enlaces que vencen en 30 min) |
| `POST /supervisor/deliveries` · `PATCH /supervisor/deliveries/{id}` | supervisor | crear, asignar, reordenar, cerrar como no entregada o reabrir |

Motivos de incidencia: `customer_absent`, `wrong_address`, `rejected`, `damaged_package`, `unsafe_zone`, `other` (este exige `notes`).

## 4. Decisiones que importan

- **Nada se pierde ni se duplica.** Las operaciones de campo pasan por el middleware `idempotent`: si el
  teléfono reenvía la misma `Idempotency-Key` (se cortó la señal antes de la respuesta) recibe la misma respuesta
  sin registrar dos veces. Las claves se guardan 10 días.
- **409 = ya estaba.** Confirmar o reportar una entrega ya cerrada responde 409; la app lo toma como enviado.
- **El servidor no es más estricto que la app.** Si rechazara algo que la app aceptó sin señal, esa entrega se
  quedaría atascada en el teléfono con su firma. Por eso un monto cobrado distinto al contra entrega se **acepta**
  y se marca `cod_mismatch: true` para que el supervisor lo revise.
- **Se respeta la hora del teléfono** (la entrega pudo firmarse horas antes de llegar), salvo que venga en el futuro.
- **Sesión de 7 días** (`JWT_TTL_HOURS`) para cubrir una jornada sin señal; se corta antes con logout,
  `revoke-sessions` o desactivando al usuario (`is_active = 0`), que surte efecto en el siguiente pedido.
- **Firmas y fotos son privadas**: `storage/app/private/evidencias/AAAA/MM/<entrega>/`. Solo se ven con enlaces
  firmados que vencen. Si falla el guardado en la base, los archivos se borran.
- **Texto que no es UTF-8 → 422** con el campo señalado, en vez de un 500.

## 5. Pasar a producción

1. Servidor con PHP 8.2+ (`pdo_mysql`, `mbstring`, `openssl`, `fileinfo`), MySQL/MariaDB y **HTTPS**.
2. La raíz web debe apuntar a la carpeta **`public/`** (nunca a la raíz del proyecto).
3. `composer install --no-dev --optimize-autoloader`
4. Copia `.env.example` a `.env`, completa la base y el dominio, y genera la llave: `php artisan key:generate`.
   Deja `APP_ENV=production` y `APP_DEBUG=false`. Usa un usuario de base propio, no `root`.
5. `php artisan migrate --force` (sin `--seed`: los datos de demostración no van a producción).
6. Crea los usuarios reales con `php artisan tinker` o un seeder propio.
7. `php artisan config:cache && php artisan route:cache`
8. Cron cada minuto: `* * * * * php /ruta/artisan schedule:run` (limpieza diaria de claves, GPS viejo y tokens).
9. `php.ini`: `upload_max_filesize` ≥ 16M y `post_max_size` ≥ 20M (la foto admite hasta 15 MB).
10. Respaldos: la base **y** la carpeta `storage/app/private/evidencias`.
11. Detrás de Cloudflare o un balanceador: `TRUSTED_PROXIES` en `.env`.

## 6. Pruebas

```powershell
php artisan test
```

37 pruebas sobre SQLite en memoria: login, token vencido o alterado, revocación, ruta solo del conductor,
confirmación con firma y foto, reintento idempotente, 409, contra entrega distinta, incidencias, escaneo,
GPS fuera de orden, supervisor, enlaces firmados, UTF-8.

Contra el servidor real (MySQL) — en Git Bash, con el servidor corriendo:

```bash
bash herramientas/prueba-punta-a-punta.sh
```

Esta prueba usa los datos demo y los modifica (confirma y reporta entregas). Al terminar, vuelve a correr
`php artisan migrate:fresh --seed`. También regenera las respuestas que usa la prueba de contrato de la app
(`app/test/fixtures`).
