# RoutePulse Pro

Gestión logística y control de entregas en última milla — Flutter 3.50 (Android e iOS).

- Login corporativo con JWT cifrado
- Dashboard del conductor con KPIs, avance y filtros
- Detalle de entrega con navegación GPS, verificación por escáner, foto y firma táctil
- Rastreo GPS en vivo y modo sin conexión con sincronización automática
- Clean Architecture (`core`, `features/auth`, `features/deliveries`, `features/scanner`, `shared`)

```powershell
flutter pub get
flutter run --dart-define=API_URL=https://api.tuempresa.com/api/v1
```

Instalación, compilación del `.apk`/`.aab`, `.ipa` sin Mac (GitHub Actions / Codemagic), arquitectura y contrato
de la API: ver **[GUIA.md](GUIA.md)**.

Backend (Laravel 12 + MySQL) que cumple ese contrato: carpeta **`api/`** de este repositorio (ver su `README.md`).

Sistema de diseño (tokens, componentes y composición de pantallas): **[DISENO.md](DISENO.md)**.
