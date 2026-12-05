#!/usr/bin/env bash
# Prueba de punta a punta contra el servidor corriendo, con los mismos pedidos que arma la app
# (multipart con firma PNG y foto JPG, Idempotency-Key, horas con microsegundos como Dart).
#
#   php artisan migrate:fresh --seed            # datos demo limpios
#   bash herramientas/prueba-punta-a-punta.sh   # [url base, por defecto http://127.0.0.1:8780]
#   php artisan migrate:fresh --seed            # dejarlos limpios otra vez (la prueba entrega y reporta)
#
# Además guarda las respuestas reales en ../routepulse_pro/test/fixtures/ para la prueba de contrato de la app.
# Necesita bash (Git Bash), curl y python.
set -u
export PYTHONIOENCODING=utf-8
B=${1:-http://127.0.0.1:8780}/api/v1
API=$(cd "$(dirname "$0")/.." && pwd)
PHP=${PHP:-php}
command -v "$PHP" > /dev/null 2>&1 || PHP=php
FIXTURE="$API/../routepulse_pro/test/fixtures/api_route.json"
cd "$(mktemp -d)"

json() { python -c "import sys,json; d=json.load(sys.stdin); print(eval(sys.argv[1], {'d': d}))" "$1"; }
paso() { echo; echo "== $*"; }
# Hora como la manda Dart: toUtc().toIso8601String() -> microsegundos y Z
hora_dart() { python -c "from datetime import datetime,timezone,timedelta; print((datetime.now(timezone.utc)-timedelta(minutes=$1)).strftime('%Y-%m-%dT%H:%M:%S.%fZ'))"; }

PASS=$(cd "$API" && $PHP -r "require 'vendor/autoload.php'; echo Database\\Seeders\\DatabaseSeeder::DEMO_PASSWORD;")

$PHP -r '$i=imagecreatetruecolor(600,300); imagefill($i,0,0,imagecolorallocate($i,255,255,255)); imagesetthickness($i,4); imageline($i,30,200,570,90,imagecolorallocate($i,20,30,90)); imagepng($i,"firma.png"); $j=imagecreatetruecolor(1200,900); imagefill($j,0,0,imagecolorallocate($j,90,120,160)); imagejpeg($j,"foto.jpg",80);'
# Los textos con tildes van desde archivo: en Windows, curl convierte sus argumentos a Latin-1
# y eso no es lo que manda la app (Dio siempre manda UTF-8).
printf '%s' 'Recibió en la puerta, señora Quispe' > notas-entrega.txt
printf '%s' 'Nadie abre, se tocó 3 veces' > notas-incidencia.txt

paso "Raíz y salud"
curl -s "$B/../../" ; echo
curl -s -o /dev/null -w "GET /up -> %{http_code}\n" http://127.0.0.1:8780/up

paso "Login conductor 1 (como la app: device_name 'RoutePulse android')"
R=$(curl -s -H 'Accept: application/json' -H 'Content-Type: application/json' \
  -d "{\"email\":\"conductor1@routepulse.test\",\"password\":\"$PASS\",\"device_name\":\"RoutePulse android\"}" "$B/auth/login")
T1=$(echo "$R" | json "d['token']")
mkdir -p "$(dirname "$FIXTURE")"
echo "$R" | python -c "import sys,json; d=json.load(sys.stdin); d['token']='<jwt-quitado>'; json.dump(d, open(sys.argv[1],'w',encoding='utf-8'), ensure_ascii=False, indent=2)" "$(dirname "$FIXTURE")/api_login.json"
echo "$R" | json "'usuario: ' + d['user']['name'] + ' · rol ' + d['user']['role'] + ' · placa ' + str(d['user']['vehicle_plate']) + ' · vence ' + d['expires_at']"
echo "token: ${#T1} caracteres, 3 partes: $(echo "$T1" | awk -F. '{print NF}')"

paso "Ruta de hoy"
HOY=$(python -c "from datetime import datetime,timezone,timedelta; print((datetime.now(timezone.utc)-timedelta(hours=5)).strftime('%Y-%m-%d'))")
R=$(curl -s -H 'Accept: application/json' -H "Authorization: Bearer $T1" "$B/driver/deliveries?date=$HOY")
echo "$R" | json "'\n'.join('  #%s %s %s · %s · bultos %s · COD %s · %s-%s' % (x['sequence'], x['tracking_code'], x['status'], x['customer']['name'], x['packages_count'], x['cod_amount'], x['time_window']['from'][11:16], x['time_window']['to'][11:16]) for x in d['data'])"
D1=$(echo "$R" | json "d['data'][0]['id']")
PKG=$(echo "$R" | json "d['data'][0]['packages'][0]['code']")
D2=$(echo "$R" | json "d['data'][1]['id']")
COD2=$(echo "$R" | json "d['data'][1]['cod_amount']")

paso "Escaneo del bulto $PKG (entrega $D1)"
curl -s -w "  -> HTTP %{http_code}\n" -H 'Accept: application/json' -H "Authorization: Bearer $T1" -H 'Idempotency-Key: smoke-scan-1' \
  -H 'Content-Type: application/json' -d "{\"code\":\"$PKG\",\"lat\":-16.3984,\"lng\":-71.5355,\"scanned_at\":\"$(hora_dart 1)\"}" \
  "$B/driver/deliveries/$D1/scans" | sed -E 's/.*"status":"([a-z_]+)".*-> (HTTP [0-9]+)/  estado: \1 \2/'

paso "Confirmar entrega $D1 (multipart: firma PNG + foto JPG)"
COMPLETADA=$(hora_dart 2)
confirmar() {
  curl -s -D cabeceras.txt -o respuesta.json -w "%{http_code}" -H 'Accept: application/json' -H "Authorization: Bearer $T1" -H "Idempotency-Key: $1" \
    --form-string 'received_by=Rosa Quispe' --form-string 'receiver_document=40123456' -F 'notes=<notas-entrega.txt' \
    --form-string 'lat=-16.3984' --form-string 'lng=-71.5355' --form-string "completed_at=$COMPLETADA" \
    -F 'signature=@firma.png;type=image/png' -F 'photo=@foto.jpg;type=image/jpeg' \
    "$B/driver/deliveries/$D1/complete"
}
echo "  primera vez -> HTTP $(confirmar smoke-complete-1) · estado $(json "d['data']['status']" < respuesta.json) · entregada $(json "d['data']['delivered_at']" < respuesta.json)"
echo "  reintento misma clave -> HTTP $(confirmar smoke-complete-1) · $(grep -i 'Idempotent-Replayed' cabeceras.txt | tr -d '\r')"
echo "  otra clave (entrega ya cerrada) -> HTTP $(confirmar smoke-complete-2) · $(json "d['message']" < respuesta.json)"

paso "Incidencia en la entrega $D2 (cliente ausente)"
curl -s -o respuesta.json -w "  -> HTTP %{http_code}" -H 'Accept: application/json' -H "Authorization: Bearer $T1" -H 'Idempotency-Key: smoke-inc-1' \
  --form-string 'reason=customer_absent' -F 'notes=<notas-incidencia.txt' --form-string "reported_at=$(hora_dart 0)" \
  -F 'photo=@foto.jpg;type=image/jpeg' "$B/driver/deliveries/$D2/incidents"
echo " · estado $(json "d['data']['status']" < respuesta.json)"

paso "Rastreo GPS (lote de 3 puntos, iOS manda -1 si no sabe la velocidad)"
curl -s -w "  -> HTTP %{http_code}\n" -H 'Accept: application/json' -H "Authorization: Bearer $T1" -H 'Idempotency-Key: smoke-track-1' -H 'Content-Type: application/json' \
  -d "{\"points\":[{\"lat\":-16.3990,\"lng\":-71.5360,\"accuracy\":8.5,\"speed\":6.2,\"heading\":45,\"recorded_at\":\"$(hora_dart 3)\"},{\"lat\":-16.3986,\"lng\":-71.5357,\"accuracy\":5,\"speed\":-1,\"heading\":-1,\"recorded_at\":\"$(hora_dart 2)\"},{\"lat\":-16.3984,\"lng\":-71.5355,\"accuracy\":4,\"speed\":0,\"heading\":0,\"recorded_at\":\"$(hora_dart 1)\"}]}" \
  "$B/driver/tracking"

paso "Contrato: guardo la ruta real como fixture para la prueba de la app"
mkdir -p "$(dirname "$FIXTURE")"
curl -s -H 'Accept: application/json' -H "Authorization: Bearer $T1" "$B/driver/deliveries?date=$HOY" | python -c "import sys,json; json.dump(json.load(sys.stdin), open(sys.argv[1],'w',encoding='utf-8'), ensure_ascii=False, indent=2)" "$FIXTURE"
echo "  $FIXTURE ($(wc -c < "$FIXTURE") bytes)"

paso "Texto en Latin-1 (cliente mal hecho) -> debe ser 422, no 500"
D3=$(curl -s -H 'Accept: application/json' -H "Authorization: Bearer $T1" "$B/driver/deliveries?date=$HOY" | json "d['data'][2]['id']")
curl -s -o respuesta.json -w "  -> HTTP %{http_code}" -H 'Accept: application/json' -H "Authorization: Bearer $T1" \
  --form-string 'reason=other' -F "notes=<$(printf 'Se rompi\xf3 la caja' > latin1.txt; echo latin1.txt)" --form-string "reported_at=$(hora_dart 0)" "$B/driver/deliveries/$D3/incidents"
echo " · $(json "d['message']" < respuesta.json)"

paso "Supervisor"
R=$(curl -s -H 'Accept: application/json' -H 'Content-Type: application/json' -d "{\"email\":\"supervisor@routepulse.test\",\"password\":\"$PASS\"}" "$B/auth/login")
T2=$(echo "$R" | json "d['token']")
curl -s -H 'Accept: application/json' -H "Authorization: Bearer $T2" "$B/supervisor/drivers" | json "'\n'.join('  %s · en línea %s · última %s · %s' % (x['name'], x['online'], (x['last_position'] or {}).get('at'), x['summary']) for x in d['data'])"
R=$(curl -s -H 'Accept: application/json' -H "Authorization: Bearer $T2" "$B/supervisor/deliveries/$D1")
echo "$R" | json "'  entrega %s: recibió %s · escaneos %d · firma %s' % (d['data']['tracking_code'], d['data']['proof']['received_by'], len(d['data']['scans']), 'con enlace firmado' if 'signature=' in d['data']['proof']['signature_url'] else 'SIN FIRMA')"
FIRMA=$(echo "$R" | json "d['data']['proof']['signature_url']")
curl -s -o firma-bajada.png -w "  firma por enlace firmado -> HTTP %{http_code} · %{content_type} · %{size_download} bytes\n" "$FIRMA"
cmp -s firma.png firma-bajada.png && echo "  es exactamente la firma que mandó el teléfono" || echo "  OJO: la firma bajada no coincide"
curl -s -o /dev/null -w "  mismo enlace sin la firma de la URL -> HTTP %{http_code}\n" "${FIRMA%%\?*}"
curl -s -o /dev/null -w "  conductor pidiendo lo del supervisor -> HTTP %{http_code}\n" -H 'Accept: application/json' -H "Authorization: Bearer $T1" "$B/supervisor/drivers"
curl -s -H 'Accept: application/json' -H "Authorization: Bearer $T2" "$B/supervisor/drivers/$(curl -s -H 'Accept: application/json' -H "Authorization: Bearer $T1" "$B/auth/me" | json "d['user']['id']")/track" | json "'  recorrido de hoy: %d puntos' % len(d['data'])"

paso "Cerrar sesión del conductor"
curl -s -o /dev/null -w "  logout -> HTTP %{http_code}\n" -X POST -H 'Accept: application/json' -H "Authorization: Bearer $T1" "$B/auth/logout"
curl -s -w "  /auth/me con el token viejo -> HTTP %{http_code}\n" -H 'Accept: application/json' -H "Authorization: Bearer $T1" "$B/auth/me"
