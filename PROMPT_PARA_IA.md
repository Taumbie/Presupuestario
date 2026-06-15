# PROMPT PARA GENERAR LA APP "PRESUPUESTARIO"

> Pega este documento completo como primer mensaje a la IA que va a generar el proyecto. La IA debe usar este spec como contrato y solo debe preguntar si hay ambigüedades reales.

---

## 1. CONTEXTO Y OBJETIVO

Construye una **app móvil nativa Android (principal) e iOS (secundario)** para que un trabajador independiente (técnico, maestro, contratista) emita **presupuestos profesionales** desde su celular, los envíe por WhatsApp/email a sus clientes, y los tenga respaldados en la nube.

El usuario actual usa lápiz y papel (ver imagen de referencia abajo). La app reemplaza ese flujo con uno digital, profesional y rápido, sin que el usuario final necesite aprender a usar herramientas complejas.

**No se publicará en Play Store ni App Store**. Se distribuye como **APK sideloadeado** directamente al celular del usuario. Por eso la prioridad es Android y el iOS puede dejarse en builds de desarrollo.

---

## 2. USUARIO FINAL

- Persona con conocimiento técnico **básico** en tecnología.
- Solo usa WhatsApp, correo y apps simples.
- Trabaja en terreno (obras, casas de clientes) — no siempre tiene buena conexión.
- Necesita algo que funcione **rápido, sin pasos innecesarios y sin pedirle datos raros**.
- Escribe en **español chileno** (`cl.presupuestario` será el org del bundle).

---

## 3. REFERENCIA VISUAL (PRESUPUESTO ORIGINAL EN PAPEL)

La app debe replicar este formato con diseño profesional y elegante. Estructura del documento:

```
PRESUPUESTO
─────────────────────────────
Fecha:        13-06-2026
Cliente:      Hacer casa Ayun verview

Detalle del trabajo:
• Este trabajo consiste en licitación casi fin de obra,
  sector patio casa 2 con la conexión de una puerta peatonal
• También se cambiaron 2 planchas de policarbonato en
  techo patio de servicio
• También se instaló 1 enchufe dormitorio niño casa 4 y
  se cambian interruptor (12) 9/24

Materiales: todos los materiales necesarios para este
trabajo están considerado en este presupuesto

─────────────────────────────
Mano de obra        $ 440.000
IVA 19%             $  83.600
─────────────────────────────
TOTAL               $ 523.600

Plazo de ejecución:       3 días
Validez del presupuesto:  5 días
Contacto:                 Carlos Pérez
Fono:                     983271052
```

Campos a extraer de la imagen como modelo de datos:
- fecha
- cliente (texto libre, idealmente seleccionable de una lista)
- detalle_trabajo (lista de líneas, cada una texto libre)
- nota_materiales (texto, default = el texto de arriba)
- subtotal (monto, antes de impuestos — corresponde a "mano de obra")
- iva_porcentaje (default 19%)
- iva_monto (calculado)
- total (calculado)
- plazo_ejecucion_dias (default 3)
- validez_dias (default 5)
- contacto_emisor (de la config del usuario)
- fono_emisor (de la config del usuario)

---

## 4. STACK TÉCNICO (OBLIGATORIO)

| Capa | Tecnología | Razón |
|---|---|---|
| Framework | **Flutter 3.24+ / Dart 3.5+** | Un solo código, iOS + Android |
| Estado | **Riverpod 2.5+** (flutter_riverpod + riverpod_annotation) | Compilable, sin boilerplate |
| Routing | **go_router 14+** | Declarativo, deep-link friendly |
| Auth + DB nube | **Supabase 2.5+** (supabase_flutter) | Auth + Postgres + RLS en uno |
| DB local | **drift 2.20+** (SQLite) + drift_dev | Offline-first robusto, queries tipadas |
| HTTP | ya viene en supabase_flutter | — |
| PDF | **pdf 3.11+** + **printing 5.13+** | Generar PDF + diálogo imprimir |
| Compartir | **share_plus 10+** | WhatsApp, email, etc. |
| Moneda/Formato | **intl 0.19+** | Formato CLP `$ 523.600` |
| Permisos | **permission_handler 11+** | Solo si se necesita storage explícito |
| IDs | **uuid 4.5+** | IDs offline-first |
| Equatable | **equatable 2.0+** | Comparación de modelos |
| Connectivity | **connectivity_plus 6+** | Detectar online/offline |
| Path | **path_provider 2.1+** + **path 1.9+** | Rutas de archivos locales |
| Logger | **logger 2.4+** | Logs en dev |

No agregar dependencias que no estén listadas a menos que sean necesarias y se justifiquen.

---

## 5. ARQUITECTURA

### 5.1 Offline-first (no negociable)

- **SQLite local = fuente de verdad**. La app debe funcionar 100% sin internet, incluso para crear presupuestos nuevos.
- Cada entidad tiene un campo local `is_synced` (bool) y `synced_at` (datetime nullable).
- **Escritura:** siempre va primero a SQLite local, marcada como pendiente.
- **Sincronización:** un `SyncService` en background, disparado por:
  - `connectivity_plus` cuando vuelve online
  - Pull-to-refresh manual en el historial
  - Timer cada 60s si hay conexión
- **Sync push:** envía a Supabase las filas con `is_synced = false`. Al confirmar 2xx, marca `is_synced = true` y guarda `synced_at`.
- **Sync pull:** trae los últimos N registros de Supabase (last 90 días por defecto) y los mergea por `id`. Conflicto se resuelve con `updated_at` last-write-wins.
- **No usar** Firebase, Realm, Hive, Isar, ni ObjectBox. Solo drift/SQLite.

### 5.2 Estructura de carpetas

```
lib/
├── main.dart
├── app.dart                       # MaterialApp + tema + router
├── core/
│   ├── theme/
│   │   ├── app_theme.dart         # Material 3, ColorScheme.fromSeed
│   │   └── app_colors.dart
│   ├── router/
│   │   └── app_router.dart        # go_router config
│   ├── format/
│   │   └── currency.dart          # formato CLP
│   └── utils/
│       └── result.dart            # sealed class Success/Failure
├── data/
│   ├── local/
│   │   ├── database.dart          # drift database
│   │   ├── tables/
│   │   │   ├── user_settings_table.dart
│   │   │   ├── clients_table.dart
│   │   │   ├── budgets_table.dart
│   │   │   └── budget_items_table.dart
│   │   └── daos/
│   │       ├── clients_dao.dart
│   │       └── budgets_dao.dart
│   ├── remote/
│   │   ├── supabase_client.dart   # singleton
│   │   └── api/
│   │       ├── clients_api.dart
│   │       └── budgets_api.dart
│   ├── sync/
│   │   ├── sync_service.dart
│   │   └── connectivity_monitor.dart
│   └── repositories/
│       ├── auth_repository.dart
│       ├── clients_repository.dart
│       ├── budgets_repository.dart
│       └── settings_repository.dart
├── domain/
│   └── models/                    # modelos puros (sin drift ni supabase)
│       ├── user_settings.dart
│       ├── client.dart
│       ├── budget.dart
│       └── budget_item.dart
└── presentation/
    ├── auth/
    │   ├── login_screen.dart
    │   └── register_screen.dart
    ├── home/
    │   └── home_shell.dart        # bottom nav
    ├── clients/
    │   ├── clients_list_screen.dart
    │   ├── client_form_screen.dart
    │   └── client_detail_screen.dart
    ├── budgets/
    │   ├── budgets_list_screen.dart
    │   ├── budget_form_screen.dart   # editor principal
    │   ├── budget_detail_screen.dart # vista + acciones
    │   └── widgets/
    │       ├── budget_items_editor.dart
    │       ├── budget_totals_card.dart
    │       └── budget_share_sheet.dart
    ├── settings/
    │   └── settings_screen.dart
    └── shared/
        ├── widgets/
        │   ├── empty_state.dart
        │   ├── primary_button.dart
        │   └── money_input.dart
        └── pdf/
            ├── budget_pdf.dart        # clase Document
            └── budget_pdf_layout.dart # pw.Page + widgets
```

---

## 6. BASE DE DATOS

### 6.1 Nube (Supabase / Postgres)

La migración ya existe en `supabase/migrations/20260614120000_initial_schema.sql`. La IA **no debe regenerar el schema**; debe leer ese archivo, entenderlo y usarlo tal cual.

Resumen de tablas (referencia rápida, ver archivo para detalles):

- `public.user_settings` (1 fila por usuario, autocreada en signup)
- `public.clients` (cartera de clientes finales)
- `public.budgets` (con `number` auto-incremental por usuario vía `get_next_budget_number(uuid)`)
- `public.budget_items` (líneas/bullets, FK a `budgets`, borrado en cascada)

RLS estricto: cada usuario solo ve/edita lo propio. `budget_items` valida ownership vía EXISTS sobre `budgets.user_id`.

### 6.2 Local (drift / SQLite)

Espejo de la nube, **más** estas columnas por tabla:

```dart
// clients, budgets, budget_items
bool    isSynced      // default false
DateTime? syncedAt
```

Tablas adicionales solo locales (no se sincronizan):

```dart
class SyncQueue {
  String id;            // uuid
  String entityType;    // 'client' | 'budget' | 'budget_item'
  String entityId;      // uuid de la entidad
  String operation;     // 'create' | 'update' | 'delete'
  DateTime queuedAt;
  int attempts;         // reintentos
  String? lastError;
}
```

Drift debe generar código con `build_runner`. La IA debe configurar `build.yaml` para apuntar al directorio correcto.

### 6.3 IDs offline-first

- Generar todos los IDs con `Uuid().v4()` **al crear localmente**, antes de sincronizar.
- Al sincronizar, el `id` local es el mismo que el remoto (no regenerar).
- Esto evita duplicados y permite merge correcto.

---

## 7. AUTENTICACIÓN

- Email + password (mínimo 8 caracteres, validar).
- En signup pedir: email, password, **nombre del negocio** (default "Mi Negocio"), nombre de contacto, teléfono.
- El trigger `handle_new_user` crea la fila de `user_settings` automáticamente.
- Sesión persistente con `SupabaseAuthState` + storage seguro.
- Si no hay sesión → pantalla de login/registro.
- Si hay sesión → home shell con bottom nav.
- **No** implementar login social, magic link, ni 2FA. Es overkill para este caso.
- **No** usar `user_metadata` para autorización (ya está usado solo en el trigger de signup, lo cual es seguro).

---

## 8. PANTALLAS Y FLUJOS

### 8.1 Login / Registro
- Toggle entre login y registro.
- Registro pide además: nombre del negocio, nombre de contacto, teléfono.
- Botón grande, copy claro en español, mensajes de error humanos (no `AuthException: weak_password`).

### 8.2 Home Shell
BottomNavigationBar con 3 tabs:
1. **Presupuestos** (principal)
2. **Clientes**
3. **Ajustes**

### 8.3 Lista de presupuestos
- Lista cronológica (más reciente arriba).
- Cada card muestra: número (`#0001`), fecha, nombre del cliente, total.
- Buscador en el top: filtra por nombre de cliente, número, o texto del detalle.
- FAB (+) grande para crear nuevo.
- Pull-to-refresh dispara sync.
- Tap en card → detalle.
- Long press → menú (duplicar, eliminar).

### 8.4 Editor de presupuesto
Pantalla principal de la app. Secciones en orden:

1. **Header**: número (auto), fecha (date picker, default hoy), cliente (autocomplete + botón "+ nuevo cliente" inline).
2. **Detalle del trabajo**: lista editable de líneas. Cada línea es un `TextField` multilinea. Botón "+ Agregar línea" debajo. Swipe para eliminar.
3. **Materiales**: TextField multilinea con texto por defecto.
4. **Plazo y validez**: dos number inputs en fila (días).
5. **Totales**: card con subtotal (input CLP), IVA% (default 19, editable), IVA calculado, total grande destacado.
6. **Acciones** abajo:
   - "Guardar borrador" (secundario)
   - "Guardar y previsualizar PDF" (primario, lleva a preview)
   - "Compartir" (terciario, dispara share sheet con PDF adjunto)

Validación:
- Cliente obligatorio.
- Al menos 1 línea en detalle.
- Subtotal > 0.
- Total = subtotal + subtotal*iva_rate (calculado, no editable).

### 8.5 Preview / Detalle
- Vista del PDF generado (escala ajustada).
- Botones: Imprimir, Compartir (WhatsApp/email), Editar, Eliminar.

### 8.6 Lista de clientes
- Alfabético. Card: nombre + teléfono.
- Buscador top.
- FAB para nuevo.
- Tap → detalle/editar. Botón "Ver presupuestos de este cliente".

### 8.7 Ajustes
- Card "Mi negocio": nombre, contacto, teléfono, email, dirección. Editables.
- Sección defaults: % IVA por defecto, validez por defecto, plazo por defecto.
- Sección cuenta: email (solo lectura), cerrar sesión, eliminar cuenta.
- Sección sync: estado actual, última sincronización, botón "Sincronizar ahora".

---

## 9. PDF (DISEÑO PROFESIONAL Y ELEGANTE)

El PDF es el producto final visible para el cliente. Debe verse **mejor** que el manuscrito de la imagen de referencia. Especificaciones:

- Tamaño: **carta** o **A4** (detectar según locale, default carta para Chile).
- Márgenes: 2 cm.
- **Tipografía**: usar la fuente del sistema en Flutter (no embeTTer fuentes custom a menos que sea necesario). Estilo sobrio.
- **Header**:
  - Título "PRESUPUESTO" en 28pt bold, color primario.
  - A la derecha: número (`#0001`) y fecha formateada (`13 de junio de 2026`).
- **Bloque emisor/cliente**:
  - Card suave con datos del emisor (izquierda) y datos del cliente (derecha).
- **Detalle del trabajo**:
  - Subtítulo en 13pt semibold "Detalle del trabajo".
  - Cada línea con bullet `•` y sangría. Texto justificado, 11pt.
- **Materiales**:
  - Subtítulo "Materiales". Texto multilinea.
- **Tabla de totales**:
  - Card con 3 filas: Subtotal, IVA X%, Total destacado.
  - Total en 18pt bold color primario.
- **Footer**:
  - 3 líneas:
    - "Plazo de ejecución: X días"
    - "Validez del presupuesto: X días"
    - "Contacto: {nombre} · Fono: {teléfono}"
- **Colores**: usar `ColorScheme.fromSeed(seedColor: Colors.indigo)` o similar. Solo el header, totales destacados y footer van con color; el resto en negro/grises.
- Sin logo en v1 (extensión futura).
- **Nombre de archivo al compartir**: `Presupuesto_0001_{cliente_sanitizado}.pdf`.

---

## 10. COMPARTIR E IMPRIMIR

- Usar `printing.Printing.layoutPdf()` para previsualizar e imprimir (Android e iOS).
- Usar `Share.shareXFiles([XFile(pdfPath)], text: 'Presupuesto #{numero}')` para WhatsApp/email.
- El sheet de compartir debe ofrecer: WhatsApp, Email, "Más opciones" (sistema), Imprimir, Guardar.
- Detectar si el PDF se generó en cache temporal y moverlo a `getApplicationDocumentsDirectory()` antes de compartir.

---

## 11. CONFIGURACIÓN DEL PROYECTO

### 11.1 pubspec.yaml (referencia, ajustar versiones)

```yaml
name: presupuestario
description: App de presupuestos profesionales para técnicos y contratistas.
publish_to: 'none'
version: 1.0.0+1

environment:
  sdk: ">=3.5.0 <4.0.0"
  flutter: ">=3.24.0"

dependencies:
  flutter:
    sdk: flutter
  flutter_riverpod: ^2.5.1
  riverpod_annotation: ^2.3.5
  go_router: ^14.2.7
  supabase_flutter: ^2.5.7
  drift: ^2.20.2
  drift_flutter: ^0.2.0
  sqlite3_flutter_libs: ^0.5.24
  path_provider: ^2.1.4
  path: ^1.9.0
  pdf: ^3.11.1
  printing: ^5.13.3
  share_plus: ^10.0.2
  intl: ^0.19.0
  uuid: ^4.5.0
  equatable: ^2.0.5
  connectivity_plus: ^6.0.5
  permission_handler: ^11.3.1
  logger: ^2.4.0

dev_dependencies:
  flutter_test:
    sdk: flutter
  flutter_lints: ^4.0.0
  build_runner: ^2.4.13
  drift_dev: ^2.20.2
  riverpod_generator: ^2.4.3
  custom_lint: ^0.6.4
  riverpod_lint: ^2.3.13

flutter:
  uses-material-design: true
  assets:
    - assets/
```

### 11.2 Variables de entorno

Crear `lib/core/env.dart`:

```dart
class Env {
  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');
  static const defaultTaxRate = 0.19;
  static const defaultValidityDays = 5;
  static const defaultExecutionDays = 3;
  static const appName = 'Presupuestario';
}
```

Pasar al compilar:
```bash
flutter build apk --release \
  --dart-define=SUPABASE_URL=https://xxx.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=eyJhbGc...
```

**Nunca** hardcodear las keys en el código. **Nunca** commitear `.env` con keys reales.

### 11.3 Android

- `android/app/build.gradle.kts`: `minSdkVersion = 23`, `targetSdkVersion = 34`, `compileSdkVersion = 34`.
- `applicationId`: `cl.presupuestario.app`
- `AndroidManifest.xml`: agregar `INTERNET`, `QUERY_ALL_PACKAGES` solo si share_plus lo requiere.
- Icono: usar `flutter_launcher_icons` o dejarlo con el default. Para sideloading no es crítico.

### 11.4 iOS (opcional, baja prioridad)

- `ios/Runner/Info.plist`: nombre display "Presupuestario".
- Bundle ID: `cl.presupuestario.app`
- Para correr en device se necesita Apple Developer account. **Documentar que para sideloading Android es la vía recomendada.**

---

## 12. DISTRIBUCIÓN (SIDELOADING APK)

El usuario no publicará en Play Store. El flujo es:

```bash
# 1. Generar APK release firmado con la debug key (suficiente para sideloading)
flutter build apk --release \
  --dart-define=SUPABASE_URL=https://TU-PROYECTO.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=TU-ANON-KEY

# Salida en: build/app/outputs/flutter-apk/app-release.apk

# 2. Transferir el APK al celular:
#    - cable USB (copiar y abrir desde file manager)
#    - Drive / Dropbox / email
#    - ADB: adb install build/app/outputs/flutter-apk/app-release.apk

# 3. En el celular, habilitar "Instalar apps de fuentes desconocidas" la primera vez.
# 4. Abrir el APK y aceptar.
```

Si en el futuro se quiere Play Store, se firma con una key propia:
```bash
keytool -genkey -v -keystore ~/upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
# Configurar android/key.properties y android/app/build.gradle.kts
flutter build appbundle --release
```

---

## 13. ESTÁNDARES DE CALIDAD

### 13.1 Código
- Dart con `strict-casts`, `strict-inference`, `strict-raw-types`.
- Sin `print()`. Usar `logger` con niveles.
- Sin `dynamic` salvo casos justificados.
- Sin `as` castings inseguros.
- `flutter analyze` debe pasar en 0 issues.
- Tests unitarios de al menos: `BudgetCalculator`, `CurrencyFormatter`, `ClientsRepository` (con mocks).

### 13.2 UX
- Todos los textos en **español** (no inglés ni spanglish).
- Mensajes de error: humanos. "No se pudo guardar el presupuesto. Revisa tu conexión e intenta de nuevo." NO "Exception: SocketException".
- Loading states visibles pero no invasivos.
- Confirmación antes de eliminar (con `showDialog`).
- No abusar de SnackBars. Un error importante → diálogo.

### 13.3 Seguridad
- No guardar datos sensibles en logs.
- No commitear keys.
- RLS estricto (ya está en la migración).
- No usar `auth.user_metadata` en lógica de autorización.

### 13.4 Performance
- Listas con `ListView.builder`.
- Drift con índices en columnas de búsqueda.
- Búsqueda de presupuestos: LIKE en cliente + número, no full-scan.
- Generar PDF en isolate si pesa, o async/await con `printPdf` no bloqueante.

---

## 14. ENTREGABLES (qué espero que la IA produzca)

1. Proyecto Flutter completo, compilable.
2. `pubspec.yaml` con todas las dependencias.
3. Carpeta `lib/` con todo el código siguiendo la estructura de la sección 5.2.
4. `supabase/migrations/20260614120000_initial_schema.sql` (ya existe, no tocar).
5. `android/` y `ios/` configurados según sección 11.
6. `assets/` con un README placeholder.
7. `test/` con al menos 3 tests unitarios.
8. `README.md` con:
   - Cómo correr en dev
   - Cómo aplicar la migración de Supabase
   - Cómo compilar el APK release con las `--dart-define`
   - Cómo sideloadear
9. Capturas de pantalla o GIF cortos (opcional) de las pantallas principales.

---

## 15. LO QUE LA IA DEBE PEDIR AL USUARIO (Y LO QUE NO)

### Debe preguntar si falta info crítica:
- ¿Tiene proyecto Supabase creado? Si no, dar pasos para crear uno gratis.
- ¿Tiene el `SUPABASE_URL` y `SUPABASE_ANON_KEY` del proyecto? Si no, indicar dónde obtenerlos.
- ¿Flutter y Android SDK están instalados? Si no, dar pasos.

### NO debe preguntar:
- Paleta de colores exacta → usar `ColorScheme.fromSeed(seedColor: Colors.indigo)` y listo.
- Nombre del paquete → ya está definido (`cl.presupuestario`).
- Stack → ya está definido.
- Schema → ya está en la migración.
- Si usar offline-first → ya está decidido.

---

## 16. ORDEN SUGERIDO DE IMPLEMENTACIÓN

1. Verificar entorno (`flutter doctor`, proyecto Supabase, migración aplicada).
2. `flutter create .` en el directorio del proyecto.
3. Configurar `pubspec.yaml` + `flutter pub get`.
4. Configurar Supabase client + `Env`.
5. Modelos de dominio + tablas drift + DAOs.
6. Auth (login + registro + sesión persistente).
7. Repositorios con patrón offline-first.
8. Sync service.
9. UI: navegación, theme.
10. UI: lista + form + detalle de presupuestos.
11. UI: lista + form + detalle de clientes.
12. UI: settings.
13. Generación de PDF + preview.
14. Compartir.
15. Tests.
16. `flutter analyze` + fixes.
17. `flutter build apk --release` con las env vars.
18. README con instrucciones finales.

---

## 17. NOTAS FINALES

- **No sobre-ingenieries**: este es un proyecto para una persona. No microservices, no K8s, no CI/CD complejo. Cero sobre-diseño.
- **Funciona > perfecto**: si el editor de presupuesto funciona y el PDF sale bien, ya ganamos. Lo demás se puede iterar.
- **El usuario es no-técnico**: cualquier flujo de 2 pantallas para una acción es excesivo. Reducir al mínimo.
- **El español chileno importa**: usar "presupuesto", "cliente", "IVA", "plazo de ejecución", "validez". No traducir al inglés.

---

**FIN DEL PROMPT. La IA tiene todo lo que necesita. Empezar.**
