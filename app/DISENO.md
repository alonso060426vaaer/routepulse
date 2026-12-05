# RoutePulse Pro — Sistema de diseño

Software de trabajo, no una vitrina: se usa de pie, al sol, con una mano y apuro. Por eso el diseño es
**neutro, plano y legible**, inspirado en la claridad de Linear, Stripe y las apps nativas de Apple.

- Tokens: [`lib/core/theme/app_theme.dart`](lib/core/theme/app_theme.dart)
- Componentes: [`lib/shared/ui/`](lib/shared/ui/) (se importan juntos con `shared/ui/ui.dart`)
- En el código: `context.palette`, `context.tones`, `context.text`, y las constantes `AppSpace`, `AppRadius`, `AppSize`.

## 1. Principios

1. **Un solo acento.** El azul pizarra se usa solo en el botón principal de cada pantalla y en lo que está
   activo (pestaña, filtro, foco). Nada más lleva azul.
2. **La jerarquía la da el texto**, por tamaño y peso, no por cajas ni colores.
3. **Superficies planas.** Tarjetas blancas con borde de 1 px (`#E2E8F0`) y radio de 12 px. Sin sombras,
   degradados ni vidrio.
4. **Los estados son apagados.** Fondo pastel, borde del mismo tono y texto oscuro del tono. Fuera de los
   badges, el estado aparece solo como un punto de 8 px.
5. **Grilla de 8 pt.** Entre bloques: 8, 16, 24, 32. Los medios pasos (4, 12) solo dentro de un componente.
6. **Etiquetas que dicen la acción:** «Confirmar entrega», «Abrir en Maps», «Registrar incidencia». Nunca
   «Aceptar» o «Continuar» sueltos.
7. **Sin relleno.** Ni saludos, ni lemas, ni ilustraciones, ni textos decorativos. Si un texto no ayuda a
   decidir o actuar, se quita.

## 2. Tokens

### Color — superficies y texto (`context.palette`)

| Token | Claro | Oscuro | Uso |
|---|---|---|---|
| `background` | `#F8FAFC` | `#0F172A` | Fondo de pantalla (nunca `#000`) |
| `surface` | `#FFFFFF` | `#1E293B` | Tarjetas, barras, campos |
| `surfaceSubtle` | `#F1F5F9` | `#172133` | Pista de progreso, fila presionada |
| `border` | `#E2E8F0` | `#334155` | Bordes de tarjeta y divisores |
| `borderStrong` | `#CBD5E1` | `#475569` | Bordes de campos y botones secundarios |
| `textPrimary` | `#0F172A` | `#F1F5F9` | Títulos y valores |
| `textSecondary` | `#475569` | `#CBD5E1` | Etiquetas, texto de apoyo |
| `textTertiary` | `#64748B` | `#94A3B8` | Metadatos y pistas (≥ 4,5:1 sobre `surface`) |
| `accent` | `#1E3A8A` | `#4263C2` | Botón principal |
| `accentSubtle` | `#EBF0F8` | `#253556` | Fondo de lo activo |
| `accentText` | `#1E3A8A` | `#9DB2EA` | Texto, icono y borde de lo activo; foco |

En oscuro el acento sube un paso para que el botón se distinga del fondo (3,2:1) y el texto blanco siga
legible (5,5:1).

### Color — estados (`context.tones`)

Cada tono tiene `fg` (texto), `bg` (fondo pastel), `border` y `solid` (puntos y barras).

| Tono | Uso | Claro fg / bg | Oscuro fg / bg |
|---|---|---|---|
| `success` (salvia) | Entregado, todo enviado | `#2F6B4F` / `#EEF6F1` | `#8FC9A8` / `#1B3329` |
| `warning` (ámbar suave) | Pendiente, por enviar, sin señal | `#8A5A12` / `#FBF4E6` | `#E6BD72` / `#352B17` |
| `danger` (terracota) | Incidencia, no entregado, errores | `#9C3D2A` / `#FBEFEC` | `#EBA08F` / `#3A2220` |
| `info` (azul acero) | En camino | `#33557F` / `#EEF3F8` | `#A9C0E0` / `#1F2D44` |
| `neutral` | Sin estado | `#475569` / `#F1F5F9` | `#CBD5E1` / `#263244` |

### Tipografía

Fuente del sistema: SF Pro en iOS, Roboto en Android y web. La jerarquía sale de tamaño y peso. Para usar
Inter basta agregar la fuente en `pubspec.yaml` y poner `fontFamily: 'Inter'` en `AppTheme.textTheme`.

| Estilo | Tamaño / línea | Peso | Uso |
|---|---|---|---|
| `displaySmall` | 28 / 34 | SemiBold, −0,6, cifras tabulares | Número del KPI |
| `headlineSmall` | 24 / 32 | SemiBold | Título de la pantalla de ingreso |
| `titleLarge` | 20 / 28 | SemiBold | Título de pantalla («Ruta de hoy», «Cuenta») |
| `titleMedium` | 17 / 24 | SemiBold | Barra superior, nombre del cliente, montos |
| `titleSmall` | 15 / 20 | SemiBold | Encabezado de sección, nombre en la lista |
| `bodyLarge` | 16 / 24 | Regular | Texto dentro de los campos |
| `bodyMedium` | 15 / 22 | Regular | Texto corrido, valores |
| `bodySmall` | 13 / 18 | Regular | Metadatos (horario, guía) |
| `labelLarge` | 15 / 20 | SemiBold | Botones |
| `labelMedium` | 13 / 18 | Medium | Etiquetas de campo y de KPI |
| `labelSmall` | 12 / 16 | Medium | Badges, pestañas |

### Espacio, radios y tamaños

| | Valores |
|---|---|
| `AppSpace` | `x0_5`=4 · `x1`=8 · `x1_5`=12 · `x2`=16 · `x3`=24 · `x4`=32 · `x5`=40 · `x6`=48 · margen de pantalla 16 (ingreso 24) |
| `AppRadius` | `sm`=6 (badges) · `md`=8 (botones, campos, filtros) · `lg`=12 (tarjetas, hojas, diálogos) |
| `AppSize` | control 48 · control compacto 40 · icono 22 (18 en botones) · borde 1 · borde de foco 1,5 |
| Iconos | Material Symbols Outlined, peso 300 (≈ 1,5 px de trazo); 400 en la pestaña activa |
| Movimiento | Fundidos de 160–240 ms, sin rebotes ni contadores animados. Android: *fade forwards*; iOS: deslizamiento nativo |

## 3. Componentes (`lib/shared/ui/`)

| Componente | Especificación | Ejemplo |
|---|---|---|
| `AppCard` | `surface`, borde 1 px, radio 12, relleno 16. Con `onTap` es tocable; `selected` pone borde de acento de 1,5 px | `AppCard(child: …)` |
| `KpiCard` | Etiqueta 13/Medium + punto de 8 px; 8; cifra 28/SemiBold. Tocar filtra; activa = borde de acento | `KpiCard(label: 'Entregadas', value: 3, tone: context.tones.success)` |
| `AppBadge` | Alto 24, radio 6, relleno horizontal 8, punto de 6 px, texto 12/SemiBold en `tone.fg` sobre `tone.bg` | `AppBadge(label: 'En camino', tone: context.tones.info)` |
| `AppTextField` | Etiqueta arriba (13/Medium), «Opcional» en gris claro, campo de 48 con borde `borderStrong`; foco: 1,5 px de acento; error: terracota | `AppTextField(label: 'DNI de quien recibe', optional: true)` |
| `AppButton` | Alto 48 (compacto 40), radio 8. Variantes `primary` (acento), `secondary` (borde), `destructive` (texto terracota), `destructiveFilled`, `ghost`. `loading` conserva el ancho | `AppButton(label: 'Confirmar entrega', onPressed: …)` |
| `Notice` | Aviso con fondo pastel, borde, icono de 18 y texto de 14 en el tono | `Notice(message: …, tone: context.tones.danger)` |
| `SectionHeader` | 15/SemiBold + conteo en gris + acción a la derecha; alto 32 | `SectionHeader(title: 'Paradas', count: 12)` |
| `InfoRow` | Etiqueta 13 gris claro; 2; valor 15 (o 17/SemiBold con `emphasis`) | `InfoRow(label: 'Horario', value: '09:00 – 11:00')` |
| `StatusDot` | Círculo de 8 px en `tone.solid` | `StatusDot(color: tone.solid)` |
| `EmptyState` | Icono lineal de 28 gris; 12; título 15/SemiBold; 4; qué hacer (14); acción secundaria opcional | `shared/widgets/state_views.dart` |

Componentes propios de la app: `StatusBadge` (estado → tono), `DeliveryCard`, `RouteProgressCard`,
`SignaturePad`, `EvidencePhoto`, la hoja de incidencia y `SyncStatusChip` (punto y palabra, sin cápsula).

## 4. Composición de las pantallas clave

### Ingreso (`login_page.dart`)

Márgenes de 24, ancho máximo de 400, alineado arriba:

```
 48 ┌ marca: cuadro 32 en acento + "RoutePulse" 17/SemiBold + " Pro" gris
 48 │ "Ingresa a tu cuenta"                    24/SemiBold
  8 │ "Usa el correo y la contraseña…"         15 secundario
 32 │ Correo      (etiqueta 13 · 8 · campo 48)
 16 │ Contraseña  (con botón mostrar/ocultar)
 16 │ [Aviso de error en terracota]            solo si hay error
 24 │ [ Ingresar ]                             48, acento, ancho completo
 24 └ "La sesión se guarda cifrada…"           13 terciario, centrado
```

### Ruta de hoy (`dashboard_page.dart`)

Márgenes de 16:

```
 64  Barra: "Ruta de hoy" 20/SemiBold │ ● Sincronizado (punto + 13)
           "Mar. 1 de dic. · V2A-481" 13 secundario
  8  [Aviso sin conexión]                             solo si aplica · 16
     ┌ Totales ┐ 12 ┌ ● Entregadas ┐                  KPI 2×2 (4×1 en tableta), separación 12
     │ 12      │    │ 9            │                  cada tarjeta: 16 · etiqueta · 8 · cifra · 16
  12 ┌ ● Por visitar ┐ ┌ ● Incidencias ┐
 16  ┌ Avance de la ruta ................... 25 % ┐  barra de 6 px: salvia + terracota
     │ ████████░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░ │  12
     └ 3 entregadas · 1 incidencia · 8 por visitar ┘
 24  Paradas 12                                       15/SemiBold + conteo
 12  [Todas 12] [Por visitar 8] [En camino 3] …       filtros de 32, separación 8, deslizables
 12  ┌ (1) Cliente 15/SemiBold ........ [● Estado] › ┐  tarjeta por parada, separación 8
     │     Dirección 14 secundario                   │
     └     09:00 – 11:00 · RP-001001 · Cobrar S/ 45  ┘  13 terciario
     Barra inferior: Ruta · Escanear · Cuenta (64 de alto, borde superior de 1 px)
```

### Detalle y formulario de entrega (`delivery_detail_page.dart`)

Márgenes de 16:

```
 56  ← Parada 3  17/SemiBold                   [● En camino]
       RP-001003 13 terciario
  8  ┌ Cliente 17/SemiBold            [☎ 40×40] ┐  tarjeta
     │ DNI … 13                                  │
     │ ─────────────────────────────────────── │  12 · divisor · 12
     │ Cobro contra entrega  →  S/ 150.50 (17)  │
     └ Indicaciones                              ┘
 12  ┌ Dirección / Referencia / Horario (InfoRow, separación 12)
     │ 16
     └ [ ➤ Abrir en Maps ]                        secundario, 40 (el acento queda para confirmar)
 12  ┌ 2 paquetes · Verificados 1 de 2   [Escanear] ┐
     └ ✓ PKG-…-1   ○ PKG-…-2                       ┘
 32  Prueba de entrega                              SectionHeader
 12  Nombre de quien recibe       · 16 · DNI (opcional) · 16 · Monto cobrado (prefijo "S/")
 24  Foto del paquete (opcional): recuadro de 88 → miniatura 4:3 + "Repetir" / "Quitar"
 24  Firma de quien recibe ................ Borrar
     lienzo de 160, fondo claro, línea base, borde de acento al firmar
 24  Observaciones (opcional)
 ─── barra fija inferior (superficie + borde superior):
     [ Confirmar entrega ]                          48, acento, ancho completo
     No se pudo entregar · Reportar incidencia      texto, 40
```

La acción principal siempre está a la vista; la alternativa queda debajo, en texto, para no competir con ella.

## 5. Reglas rápidas

- **Sí:** un `AppButton` primario por pantalla; estados con `AppBadge` o `StatusDot`; montos y cifras en
  estilos con dígitos tabulares; estados vacíos que digan qué hacer.
- **No:** `Colors.red`, `Colors.black` ni colores sueltos (todo sale de `palette` y `tones`); sombras
  (`elevation` siempre 0); mayúsculas espaciadas decorativas; iconos dentro de cuadros de color; textos
  de bienvenida.
- **Accesibilidad:** objetivos táctiles de 48; textos de estado con contraste ≥ 4,5:1; los componentes
  declaran `Semantics` (botón, seleccionado, encabezado, región viva en los avisos).
