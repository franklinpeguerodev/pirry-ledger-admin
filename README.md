# Pirry Ledger Admin

Aplicacion Flutter (solo Android) para la administracion de Pirry Ledger:
usuarios, roles, activacion/desactivacion, restablecimiento de contrasena y
solicitudes de permiso. Consume la API de `pirry-ledger-backend`.

## Requisitos

- Flutter 3.x con SDK de Android.
- Un backend accesible (local o Render).

## Configuracion de la URL del backend

La URL del backend **no esta hardcodeada**. Se pasa en tiempo de compilacion:

```powershell
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:5243
```

Para el backend en Render:

```powershell
flutter build apk --release --dart-define=API_BASE_URL=https://pirry-ledger-1.onrender.com
```

Para desarrollo local desde el emulador Android, `10.0.2.2` apunta al
`localhost` de la maquina host.

## Comandos de referencia

```powershell
flutter analyze
flutter test
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:5243
flutter build apk --release --dart-define=API_BASE_URL=https://pirry-ledger-1.onrender.com
```

El agente no ejecuta `flutter run`, `flutter test` ni `flutter build`; el
usuario los ejecuta en su telefono real.

## Certificate pinning

La app solo acepta el certificado del backend en Render.

- Hash primario (clave intermedia, Google Trust Services WE1):
  `kIdp6NNEd8wsugYyyIYFsi1ylMCED3hZbSR8ZFsa/A4=`
- Hash de respaldo (GTS Root R4):
  `mEflZT5enoR1FuXLgYYGqnVEoZvmf9c2bVBpiOjYQ0c=`
- Caducidad del pin-set: 2027-01-01.

### Rotacion

Render (Google Trust Services) renueva los certificados cada ~90 dias, pero la
clave intermedia cambia con mucha menos frecuencia. Si la conexion falla por
`HandshakeException` tras una renovacion:

1. Obtener la nueva cadena con `openssl s_client`.
2. Recalcular el hash SPKI SHA-256 de la clave intermedia.
3. Actualizar `android/app/src/main/res/xml/network_security_config.xml`.
4. Generar un nuevo APK.

### Verificacion

- Con el hash correcto: la app se conecta sin error.
- Con un hash incorrecto (prueba): la conexion falla con `HandshakeException`.
  Cambiar un caracter del hash, confirmar el fallo y restaurar el hash correcto.

## Acceso

Solo usuarios con rol `Administrator` pueden usar la app. Un usuario `Standard`
es bloqueado tras el login. La autorizacion se verifica tambien en el servidor
para cada operacion.