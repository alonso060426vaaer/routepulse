# RoutePulse Pro — Guía de instalación, compilación y arquitectura

App móvil (Android e iOS) para conductores y supervisores de última milla: rutas del día, escaneo QR / código de
barras, evidencia de entrega (foto + firma táctil), GPS en tiempo real y **modo sin conexión con sincronización
automática**.

Versiones con las que se construyó y probó (1 de diciembre de 2026):

| Pieza | Versión |
|---|---|
| Flutter | 3.50.1 (stable, 20/11/2026) — Dart 3.14.0 |
| Android Studio | Rabbit 2 Patch 3 (2026.2.2.11) — JDK 25 incluido (JBR) |
| Android SDK | plataforma android-36, build-tools 37.0.0 |
| iOS mínimo | 15.0 |

---

## PARTE 1 — Instalación y configuración (Windows)

### 1. Android Studio

1. Entra a <https://developer.android.com/studio> y descarga **Android Studio** para Windows
   (`.exe` con instalador, o el `.zip` si no tienes permisos de administrador).
2. Instala con las opciones por defecto (con el `.zip`: descomprime en `%LOCALAPPDATA%\Programs\Android Studio`
   y abre `bin\studio64.exe`).
3. Primer arranque → **Standard** → deja que descargue: *Android SDK*, *SDK Platform* (la más nueva),
   *Android SDK Build-Tools*, *Platform-Tools* y *Android Emulator*.
4. **Settings → Languages & Frameworks → Android SDK → SDK Tools**: marca también
   *Android SDK Command-line Tools (latest)*.

### 2. SDK de Flutter

1. Descarga el ZIP estable de Windows desde <https://docs.flutter.dev/install/archive>
   (en esta PC: `flutter_windows_3.50.1-stable.zip`).
2. Descomprímelo en una ruta **sin espacios ni tildes**: `C:\src\flutter`.
3. Agrega `C:\src\flutter\bin` a la variable **Path** del usuario (Configuración → Sistema → Acerca de →
   Configuración avanzada → Variables de entorno).
4. Abre una terminal nueva y ejecuta:

```powershell
flutter config --android-sdk "$env:LOCALAPPDATA\Android\Sdk"
flutter doctor --android-licenses
flutter doctor -v
```

`flutter doctor` debe mostrar en verde *Flutter* y *Android toolchain*. (Visual Studio solo hace falta para apps de
escritorio Windows; no para Android/iOS.)

### 3. Plugins dentro de Android Studio

**Settings → Plugins → Marketplace**: instala **Flutter** (instala también **Dart**). Reinicia Android Studio.
Luego **File → Open** y elige la carpeta `app`. Android Studio detecta el SDK de Flutter instalado.

> ¿Flutter o Kotlin Multiplatform? Para este proyecto se eligió **Flutter**: una sola base de código en Dart
> para la interfaz y la lógica, compila `.apk`/`.aab` en Windows y `.ipa` en una Mac en la nube, y tiene paquetes
> maduros para escáner, firma, GPS y almacenamiento cifrado. KMP comparte lógica pero la interfaz iOS sigue
> requiriendo más trabajo y una Mac.

### 4. Dependencias (`pubspec.yaml`)

| Paquete | Para qué |
|---|---|
| `material_ui` | Material Design 3. Desde Flutter 3.47 Material vive en este paquete oficial (`package:flutter/material.dart` quedó obsoleto). |
| `flutter_riverpod` 3.x | Manejo de estado e inyección de dependencias (sin generación de código). |
| `go_router` | Navegación con redirección según la sesión y navegación inferior con pestañas. |
| `dio` | Cliente HTTP: interceptores (JWT), tiempos de espera, multipart para fotos/firma. |
| `flutter_secure_storage` | JWT cifrado (Keystore en Android, Keychain en iOS). |
| `sqflite` + `path` | Base local SQLite: ruta del día y **cola de sincronización offline**. |
| `connectivity_plus` | Saber cuándo vuelve la señal para sincronizar al instante. |
| `mobile_scanner` | Escáner QR / código de barras (Code128, EAN-13, DataMatrix, PDF417…). |
| `signature` | Lienzo táctil de firma exportado a PNG. |
| `image_picker` | Foto de evidencia con la cámara, comprimida. |
| `geolocator` | Permisos, posición actual y rastreo continuo (servicio en primer plano). |
| `url_launcher` | Abrir la navegación GPS (Google Maps) y llamar al cliente. |
| `path_provider` | Carpeta privada para guardar firmas/fotos hasta que se envíen. |
| `uuid` | Id de cada operación (cabecera `Idempotency-Key`). |
| `intl` | Fechas, horas y soles en español. |

> **Isar** no se usó: su desarrollo oficial se detuvo y depende de forks de la comunidad. SQLite (`sqflite`) es la
> opción estable para producción.

Instalar y comprobar:

```powershell
cd app
flutter pub get
flutter analyze
dart test test/domain_test.dart
```

### 5. Ejecutar en un teléfono o emulador

La dirección de la API **no está escrita en el código**: se pasa al compilar.

```powershell
flutter devices
flutter run --dart-define=API_URL=https://api.tuempresa.com/api/v1
```

Para un backend local de pruebas en la PC: desde el emulador la PC es `10.0.2.2`
(`--dart-define=API_URL=http://10.0.2.2:8000/api/v1`). El manifiesto tiene `usesCleartextTraffic="false"`:
para probar con `http://` cámbialo a `true` solo en tu copia de desarrollo; en producción usa siempre `https://`.

### 6. Generar el `.apk` y el `.aab` en tu PC

**a) Crear la clave de firma** (una sola vez; guárdala con su contraseña: sin ella no podrás actualizar la app):

```powershell
& "$env:LOCALAPPDATA\Programs\Android Studio\jbr\bin\keytool.exe" -genkeypair -v -keystore C:\claves\routepulse-release.jks -keyalg RSA -keysize 2048 -validity 10000 -alias routepulse
```

**b) Crear `android\key.properties`** (ya está en `.gitignore`, no se sube al repositorio):

```properties
storePassword=LA_CONTRASEÑA_DEL_ALMACEN
keyPassword=LA_CONTRASEÑA_DE_LA_CLAVE
keyAlias=routepulse
storeFile=C:\\claves\\routepulse-release.jks
```

**c) Compilar:**

```powershell
flutter build apk --release --dart-define=API_URL=https://api.tuempresa.com/api/v1
flutter build appbundle --release --dart-define=API_URL=https://api.tuempresa.com/api/v1
```

- `.apk` → `build\app\outputs\flutter-apk\app-release.apk` (para instalar directo en los teléfonos).
  Pesa unos 70 MB porque trae el motor para todos los procesadores. Con `--split-per-abi` salen
  tres `.apk` más livianos; casi todos los teléfonos actuales usan `app-arm64-v8a-release.apk`.
- `.aab` → `build\app\outputs\bundle\release\app-release.aab` (el que pide Google Play; la tienda
  entrega a cada teléfono solo lo que necesita, así que el tamaño no importa aquí).

Sin `key.properties` el `.apk` se firma con la clave de depuración: sirve para probar, no para publicar.

### 7. El `.ipa` de iOS sin tener Mac

Apple solo deja compilar iOS en macOS. La salida es usar una Mac en la nube. El proyecto trae las dos:

**Opción A — GitHub Actions** (`.github/workflows/compilar.yml`)

1. Sube la carpeta a un repositorio de GitHub (privado o público).
2. En **Settings → Secrets and variables → Actions** crea `API_URL` (y los de firma, ver abajo).
3. Cada `push` a `main` (o **Actions → Compilar RoutePulse Pro → Run workflow**) corre:
   análisis + pruebas → `.apk`/`.aab` en Ubuntu → `.ipa` en `macos-latest`.
4. Descarga los archivos desde la pestaña **Actions → (la ejecución) → Artifacts**.

Costo: gratis e ilimitado en repositorios públicos. En privados se descuenta del plan gratuito de minutos y
**cada minuto de macOS cuenta como 10**. Revisa el límite vigente en tu cuenta.

**Opción B — Codemagic** (`codemagic.yaml`)

1. Crea cuenta en <https://codemagic.io> y conecta el repositorio.
2. En *Environment variables* crea el grupo `routepulse` con `API_URL`.
3. Corre el flujo `ios-sin-firma` (o `ios-testflight` si tienes cuenta de Apple).

**Lo que hay que saber de la firma de iOS (sin vueltas):**

- Sin cuenta de **Apple Developer Program** (USD 99 al año) el `.ipa` sale **sin firmar**: comprueba que la app
  compila, pero **no se instala** en un iPhone normal.
- Con la cuenta: crea en <https://developer.apple.com> el certificado de distribución (`.p12`) y un perfil
  *Ad Hoc* (iPhones registrados) o usa **TestFlight** (hasta 10 000 probadores, sin registrar equipos).
  En GitHub carga `IOS_CERT_P12_BASE64`, `IOS_CERT_PASSWORD`, `IOS_PROFILE_BASE64`, `IOS_TEAM_ID`
  (en Windows: `[Convert]::ToBase64String([IO.File]::ReadAllBytes("cert.p12"))`).
  En Codemagic basta con conectar la clave API de App Store Connect y él gestiona certificados y perfiles.

---

## PARTE 2 — Arquitectura limpia

```
lib/
├── main.dart                         arranque: abre SQLite, idioma, ProviderScope
├── app/
│   ├── app.dart                      MaterialApp.router, tema claro/oscuro, localización es-PE
│   └── router.dart                   go_router: /splash /login · pestañas /ruta /escanear /cuenta · /entrega/:id /verificar
├── core/                             lo que usan todas las funciones
│   ├── config/env.dart               API_URL y ajustes por --dart-define
│   ├── theme/app_theme.dart          sistema de diseño (paleta, tipografía, tarjetas, StatusColors)
│   ├── theme/theme_mode_controller.dart
│   ├── network/api_client.dart       Dio + JWT + timeouts + sendOrQueue (cola offline)
│   ├── network/api_exception.dart    errores de red/servidor/validación en un solo tipo
│   ├── network/connectivity.dart     en línea / sin señal
│   ├── storage/local_database.dart   SQLite: deliveries, sync_queue, settings
│   ├── storage/session_storage.dart  JWT y usuario cifrados
│   ├── storage/evidence_storage.dart firmas y fotos hasta que se envían
│   ├── sync/queued_request.dart      operación pendiente (con Idempotency-Key)
│   ├── sync/sync_queue.dart          cola persistente con reintentos crecientes
│   ├── sync/sync_service.dart        vacía la cola: cada 45 s, al volver la señal y a pedido
│   ├── location/location_service.dart       permisos y lecturas GPS
│   ├── location/tracking_controller.dart    rastreo en vivo en lotes
│   └── utils/formatters.dart
├── features/
│   ├── auth/
│   │   ├── domain/   entities/app_user.dart · repositories/auth_repository.dart · usecases/login_user.dart
│   │   ├── data/     models/app_user_model.dart · datasources/auth_remote_datasource.dart · repositories/auth_repository_impl.dart
│   │   └── presentation/ controllers/auth_controller.dart · pages/login_page.dart, splash_page.dart, account_page.dart
│   ├── deliveries/
│   │   ├── domain/   entities/delivery.dart, delivery_evidence.dart, route_summary.dart · repositories/ · usecases/delivery_usecases.dart
│   │   ├── data/     models/delivery_model.dart · datasources/ (remota y local) · repositories/delivery_repository_impl.dart
│   │   └── presentation/ controllers/route_controller.dart · pages/dashboard_page.dart, delivery_detail_page.dart · widgets/
│   └── scanner/
│       └── presentation/pages/scanner_page.dart
└── shared/widgets/                   home_shell, app_logo, sync_status_chip, state_views
```

**Reglas de dependencia:** `presentation → domain ← data`. El dominio (entidades, contratos de repositorio y casos
de uso con las reglas de negocio) no importa Flutter, Dio ni SQLite; por eso sus pruebas corren con `dart test`.

### Cómo funciona el modo sin conexión

1. La ruta del día se guarda en SQLite cada vez que llega del servidor. Sin señal se muestra esa copia con un
   aviso.
2. Confirmar entrega, reportar incidencia, escanear y los puntos GPS pasan por `ApiClient.sendOrQueue()`:
   - con señal → se envían y listo;
   - sin señal o sin respuesta → quedan en `sync_queue` (con las rutas de la firma y la foto) y la entrega se marca
     en el teléfono como *entregada · por enviar*.
3. `SyncService` reintenta cada 45 s, en cuanto vuelve la red y cuando el conductor toca el indicador
   *«N por enviar»*. Espera creciente: 15 s, 30 s, 1 min… hasta 15 min.
4. Cada operación lleva `Idempotency-Key`: si el servidor ya la recibió (por un reintento) responde 409 o la
   ignora, y la app no la duplica.
5. Los rechazos del servidor (422, 403) no se reintentan solos: quedan visibles en **Cuenta → rechazadas**.

### Contrato de la API REST (Laravel o .NET)

Base: `API_URL` (ej. `https://api.tuempresa.com/api/v1`). JSON, `Authorization: Bearer <JWT>`.

| Método y ruta | Cuerpo | Respuesta |
|---|---|---|
| `POST /auth/login` | `{email, password, device_name}` | `{token, user:{id, name, email, role:"driver"\|"supervisor", phone, vehicle_plate}}` |
| `GET /auth/me` | — | `{user:{…}}` |
| `POST /auth/logout` | — | 204 |
| `GET /driver/deliveries?date=YYYY-MM-DD` | — | `{data:[Entrega…]}` |
| `GET /driver/deliveries/{id}` | — | `{data:Entrega}` |
| `POST /driver/deliveries/{id}/scans` | `{code, lat, lng, scanned_at}` | 201 |
| `POST /driver/deliveries/{id}/complete` | **multipart**: `received_by`, `receiver_document`, `notes`, `lat`, `lng`, `collected_amount`, `completed_at`, archivos `signature` (PNG) y `photo` (JPG) | 200/201 |
| `POST /driver/deliveries/{id}/incidents` | multipart: `reason`, `notes`, `lat`, `lng`, `reported_at`, `photo` opcional | 201 |
| `POST /driver/tracking` | `{points:[{lat, lng, accuracy, speed, heading, recorded_at}]}` | 202 |

Entrega:

```json
{
  "id": 981,
  "tracking_code": "RP-000981",
  "sequence": 3,
  "status": "pending | in_transit | delivered | incident | failed",
  "customer": {"name": "…", "phone": "…", "document": "…"},
  "address": {"line": "…", "district": "…", "reference": "…", "lat": -16.39, "lng": -71.54},
  "packages": [{"code": "PKG-1"}],
  "cod_amount": 150.5,
  "notes": "…",
  "time_window": {"from": "2026-12-01T09:00:00-05:00", "to": "2026-12-01T11:00:00-05:00"},
  "delivered_at": null,
  "updated_at": "…"
}
```

Errores esperados: `401` (token vencido → la app pide ingresar de nuevo **sin borrar lo pendiente**; si vuelve
a entrar el mismo conductor, la cola se envía sola; si entra otro, se descarta), `422` con `{message, errors:{campo:[…]}}`
(formato Laravel; también lee ProblemDetails de .NET), `409` si la operación ya existía.
Fechas en ISO‑8601 (UTC desde la app). El servidor debe guardar `Idempotency-Key` por al menos 7 días.

**Backend listo:** la carpeta `api/` (Laravel 12 + MySQL) cumple este contrato, más una
parte de supervisor (posiciones en vivo, recorrido, firmas y fotos, armado de rutas). Cómo levantarlo y conectar
la app: su `README.md`. `test/contract_test.dart` lee respuestas reales guardadas de ese backend
(`test/fixtures/`) y falla si algún campo deja de calzar con lo que la app espera.

### Pantallas

- **Login corporativo:** validación de correo/contraseña, estados de carga y error, JWT cifrado, sesión que
  sobrevive al reinicio (se revalida con `/auth/me` si hay señal).
- **Dashboard del conductor:** tarjetas KPI (totales, completadas, pendientes, incidencias; al tocarlas filtran),
  barra de avance animada, filtros por estado, lista de pedidos con color por estado, *deslizar para actualizar*,
  aviso de copia offline e indicador de sincronización.
- **Detalle y evidencia:** datos del cliente (llamar), dirección y referencia con botón **Navegar con GPS**,
  verificación de paquetes con el escáner, nombre/DNI de quien recibe, monto cobrado (contra entrega), foto,
  **firma táctil**, observaciones, **Confirmar entrega** (envía a la API con coordenadas) y **Reportar incidencia**.
- **Escáner:** QR y códigos de barras con linterna; abre la entrega de la ruta o verifica un paquete.
- **Cuenta:** compartir ubicación en vivo, cola de sincronización (enviar ya / reintentar rechazadas), tema
  claro/oscuro/sistema y cierre de sesión (avisa si hay pendientes).

### Comandos útiles

```powershell
flutter analyze
dart test test/domain_test.dart test/contract_test.dart
# contra el backend local (solo depuración admite http; IP de la PC según ipconfig)
flutter run --dart-define=API_URL=http://192.168.1.50:8780/api/v1
flutter run --dart-define=API_URL=https://api.tuempresa.com/api/v1
flutter build apk --release --dart-define=API_URL=https://api.tuempresa.com/api/v1
flutter build appbundle --release --dart-define=API_URL=https://api.tuempresa.com/api/v1
```

### Probarla en el navegador (versión web)

Sirve para ver y probar la app en una laptop, sin teléfono. Se ve con el ancho de un celular, centrada.

```powershell
flutter build web --release --dart-define=API_URL=http://127.0.0.1:8780/api/v1
python herramientas\servir_web.py 8781
```

(`servir_web.py` manda `Cache-Control: no-cache`: tras recompilar, una recarga normal muestra la versión nueva.
Con `python -m http.server` el navegador puede seguir mostrando la compilación anterior.)

Luego abrir `http://localhost:8781` (con el backend corriendo en el 8780). En Claude están las vistas previas
**routepulse-api** y **routepulse-web**.

Diferencias con el teléfono (la versión de producción sigue siendo Android/iOS):

- La base local es SQLite compilado a WebAssembly (`web/sqlite3.wasm`, guardado en el navegador).
- Firmas y fotos se guardan en memoria hasta enviarse: si se recarga la página con entregas sin enviar, esas
  entregas pierden su firma. En el teléfono van a disco y no pasa.
- El GPS solo funciona con la pestaña abierta, y la cámara solo si el navegador da permiso; si no hay cámara,
  el escáner ofrece **Escribir código** (también útil en el teléfono con etiquetas dañadas).
