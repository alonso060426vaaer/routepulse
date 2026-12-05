# RoutePulse Pro

App móvil para repartidores y su supervisor: ruta del día, confirmación de entrega con firma y foto,
incidencias, escaneo de bultos y rastreo GPS. Funciona aunque el conductor se quede sin señal:
guarda todo en el teléfono y lo envía cuando vuelve la conexión, sin duplicar nada.

| Carpeta | Qué es |
|---|---|
| [`app/`](app) | App en **Flutter** (Android, iOS y web) |
| [`api/`](api) | Backend en **Laravel 12** + MySQL con login JWT |

## Lo que resuelve

**Para el conductor**
- Ve su ruta del día en orden de parada, con avance y filtros.
- Escanea el código del bulto antes de entregarlo (la entrega pasa a «en camino»).
- Confirma la entrega con nombre y documento de quien recibe, firma en pantalla, foto y monto cobrado si es contra entrega.
- Reporta incidencias: cliente ausente, dirección errada, rechazo, paquete dañado, zona insegura u otra.

**Para el supervisor** (endpoints de la API; la app de esta versión es la del conductor)
- Ve a cada conductor: si está en línea, su última posición y cuántas entregas lleva.
- Revisa el recorrido GPS del día y las pruebas de entrega (firmas y fotos con enlaces que vencen).
- Crea, asigna y reordena entregas; puede cerrar sesión a un conductor en todos sus teléfonos si pierde uno.

## Decisiones técnicas

- **Modo sin conexión**: las operaciones se guardan en SQLite (`sqflite`) y se envían en cola al volver la señal.
- **Sin duplicados**: cada envío lleva una `Idempotency-Key`; si el teléfono reintenta, el servidor devuelve la misma respuesta sin registrar dos veces.
- **Sesión segura**: JWT revocable guardado en `flutter_secure_storage`; el supervisor puede invalidarlo.
- **Evidencias privadas**: firmas y fotos fuera de la carpeta pública, solo visibles con enlaces firmados.
- **Arquitectura limpia** en la app (`core`, `features/auth`, `features/deliveries`, `features/scanner`, `shared`).
- **Contrato verificado**: la app tiene una prueba que compara sus modelos con respuestas reales del backend (`app/test/fixtures`).

## Tecnología

Flutter · Dart · Dio · sqflite · mobile_scanner · geolocator · signature ·
Laravel 12 · PHP 8.2 · MySQL / MariaDB · JWT (`firebase/php-jwt`) · PHPUnit (37 pruebas)

## Probarlo

1. Levanta el backend: instrucciones en [`api/README.md`](api/README.md).
2. Corre la app apuntando a ese backend: [`app/GUIA.md`](app/GUIA.md) explica instalación, emulador, `.apk`, `.aab` y `.ipa`.

El flujo de GitHub Actions para compilar está en `app/.github/workflows`; se activa si publicas `app/` como repositorio propio.

## Autor

**Kelvin Alonso Campaña Salón** — Desarrollo de Software (SENATI)
