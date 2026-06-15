# Presupuestario

App movil Android (e iOS opcional) para que tecnicos, maestros y contratistas
emitan presupuestos profesionales desde el celular y los compartan por
WhatsApp o correo.

- **Framework:** Flutter 3.24+ / Dart 3.12+
- **Estado:** Riverpod 2.x
- **Routing:** go_router 14
- **DB local:** drift (SQLite) - fuente de verdad
- **PDF:** package `pdf` + `printing` para imprimir y `share_plus` para compartir
- **Respaldo:** export/import JSON local (sin nube)

> Los datos viven **100% en el celular**. No hay servidores, ni cuentas, ni
> suscripciones. El usuario es dueno de su informacion.

## 1. Requisitos

- Flutter SDK 3.24 o superior (`flutter --version`)
- Android SDK 34 + JDK 17
- Para iOS (opcional): Xcode 15+ y cuenta Apple Developer

## 2. Correr en desarrollo

```bash
flutter pub get
dart run build_runner build --delete-conflicting-outputs

flutter run                      # Android emulator / device
flutter run -d chrome            # Web (Chrome en el PC)
flutter run -d windows           # Windows desktop (requiere VS 2022 Build Tools)
flutter run -d macos             # macOS desktop
```

> `build_runner` solo es necesario la primera vez y cuando cambian las
> tablas de drift.

### Probar en el PC (Chrome / navegador)

El proyecto ya viene con el target **web** configurado y con `sqlite3.wasm` +
`drift_worker.dart.js` listos en la carpeta `web/`. Solo necesitas:

```bash
flutter run -d chrome
```

La app se abre en una ventana de Chrome apuntando a `http://localhost:8080`
(o el puerto que asigne). Toda la funcionalidad corre en el navegador:

- Onboarding, lista de presupuestos, formulario completo, calculo de IVA
- Vista previa del PDF (la libreria `printing` usa el preview del navegador)
- Imprimir (abre el dialogo de impresion del navegador)
- Exportar respaldo (descarga un `.json` directamente al directorio de
  descargas)
- Importar respaldo (abre el selector de archivos del sistema)

Limitaciones de la version web:

- **WhatsApp desde el celular** no aplica, pero el "Compartir" abre el
  dialogo de compartir del navegador (que en escritorio permite copiar al
  portapapeles, guardar, etc.). En Chrome puedes anadir WhatsApp Web como
  destino si lo necesitas.
- El dialogo de compartir del navegador puede no aceptar todos los tipos
  MIME; el PDF se abre igual con cualquier visor instalado.

Si alguna vez necesitas regenerar el worker JS:

```bash
dart compile js web/drift_worker.dart -o web/drift_worker.dart.js -O2
```

## 3. Tests y calidad

```bash
flutter analyze
flutter test
```

Hay tests para el calculo de presupuestos, el formateo de moneda, los
modelos de dominio y la serializacion del backup JSON.

## 4. Compilar APK para sideloading

No publicaremos en Play Store. El flujo es:

```bash
flutter build apk --release
```

(en PowerShell usa `flutter build apk --release` sin `^`)

El APK queda en `build/app/outputs/flutter-apk/app-release.apk`.

### Transferirlo al celular

- **USB:** copia el archivo y abrelo desde el explorador de archivos del telefono.
- **Drive / WhatsApp / correo:** subelo y descargalo en el telefono.
- **ADB:**
  ```bash
  adb install build/app/outputs/flutter-apk/app-release.apk
  ```

### En el celular

1. La primera vez: ajustes -> Seguridad -> permitir "instalar apps de fuentes
   desconocidas" para el explorador / WhatsApp / Drive desde donde abriste el APK.
2. Abrir el APK y aceptar la instalacion.
3. Al abrir la app por primera vez, completa el formulario de "Mi negocio"
   (nombre, contacto, telefono). Se guarda en el celular y se usa en todos los
   presupuestos.

### Actualizaciones futuras

Recompila el APK y vuelve a transferirlo al celular. El debug-keystore que
usa Flutter sirve para sideloading; no hace falta configurar nada mas.

## 5. Respaldar y restaurar datos

Todos los datos viven en el celular. Para no perderlos si cambias de
dispositivo, restauras de fabrica o pierdes el telefono, usa el sistema de
respaldo integrado:

1. Abre la app y ve a **Ajustes**.
2. Toca **Exportar respaldo**. La app genera un archivo
   `presupuestario-respaldos-<timestamp>.json` y abre el menu de compartir.
3. Enviatelo a ti mismo por **correo electronico** o guardalo en **Drive /
   Dropbox / WhatsApp a ti mismo**.

Para restaurar en otro celular (o despues de reinstalar):

1. Copia el archivo `.json` al celular.
2. Abre la app, ve a **Ajustes** y toca **Restaurar respaldo**.
3. Selecciona el archivo. La app reemplazara los datos locales por los del
   archivo.

**Importante:** al restaurar, todos los datos actuales se reemplazan.

## 6. (Opcional) Firma propia para Play Store

Si en el futuro quieres publicar, crea tu propio keystore:

```bash
keytool -genkey -v -keystore upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

Configura `android/key.properties` y la `signingConfig` en
`android/app/build.gradle.kts`. Luego:

```bash
flutter build appbundle --release
```

## 7. Estructura del codigo

```
lib/
  main.dart
  app.dart
  core/
    env.dart                # Constantes (defaults, appName)
    providers.dart          # Riverpod: DB, repos, currentUserId
    theme/                  # Material 3
    router/                 # go_router
    format/                 # Moneda CLP, fechas es_CL
    utils/                  # Resultado, calculator, errores amigables
  data/
    local/                  # drift: tablas, DAOs, mappers
    backup/                 # Export/import JSON
    repositories/           # Settings, Clients, Budgets
  domain/models/            # Entidades puras (Equatable)
  presentation/
    onboarding/             # Primera vez
    home/                   # BottomNav
    budgets/                # Lista, formulario, detalle, widgets
    clients/                # Lista, formulario, detalle
    settings/               # Negocio + defaults + respaldo
    shared/                 # Widgets + PDF
test/
  budget_calculator_test.dart
  currency_formatter_test.dart
  models_test.dart
  backup_serializer_test.dart
```

## 8. Notas sobre datos

- **Numero de presupuesto:** contador atomico en
  `user_settings.next_budget_number` asignado al crear. Se reinicia si
  restauras un respaldo.
- **Un usuario por dispositivo:** la app no tiene login. Quien tenga el
  telefono ve y edita los datos. Esto es por diseno: es una herramienta
  personal.
- **Borrar un presupuesto** lo elimina de inmediato (sin papelera). Lo mismo
  los clientes.
