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

## Icono de Android

El lanzador usa la misma hamburguesa blanca sobre rojo `#B51F28` de la marca
del panel. Incluye icono adaptativo, variante monocroma para iconos temáticos
y recursos para las cinco densidades de Android. El dibujo vectorial reproduce
`Icons.lunch_dining_rounded`. Para aplicar cambios al icono se debe recompilar
e instalar la app; la recarga de Flutter conserva los recursos nativos instalados.

El agente compiló e instaló el APK de depuración en el Samsung SM-G998U el
27 de noviembre de 2026 y verificó el nuevo icono en la información de la app
de Android y en el buscador del lanzador. El análisis estático quedó sin incidencias.

## Fotos del catalogo

Cada producto puede tener una foto. Solo el Administrador la sube, la
reemplaza o la quita, y el backend es el que valida el archivo, le quita los
metadatos y decide su version (ADR 015).

- En la lista de productos, el icono de la camara abre el menu de la foto:
  **Tomar foto**, **Elegir de la galeria** y, si el producto ya tiene foto,
  **Quitar foto**.
- La app reduce la imagen antes de subirla (ancho maximo 1920 px, calidad
  85) y avisa si todavia pesa mas de 5 MB, que es el limite del backend.
- El archivo viaja como `multipart/form-data` en el campo `file`.
- Las fotos son privadas: se descargan con una URL firmada que caduca a los
  15 minutos, sin mandarle el token de la sesion a Cloudflare. Por eso la
  app guarda una copia local y se sincroniza sola al abrir la pantalla.
- La copia local se valida con el `sha256` que da el servidor: si no
  coincide, la foto se descarta.

El pinning de certificado de la seccion siguiente aplica solo al backend. Las
fotos se descargan de Cloudflare R2, que usa el almacen de confianza del
sistema.

## Acceso

Solo usuarios con rol `Administrator` pueden usar la app. Un usuario `Standard`
es bloqueado tras el login. La autorizacion se verifica tambien en el servidor
para cada operacion.

## Notificaciones

La campana del panel abre un modal centrado y compacto con la bandeja personal
y las pestañas Correo y Envíos, e indica cuántos avisos siguen
sin leer. Al abrirla y volver al panel se actualiza el contador. La bandeja
permite actualizar, filtrar pendientes y marcar uno o todos como leídos.
Consultar o expandir un aviso conserva su estado de lectura.

La pestaña Correo consulta y guarda la preferencia personal mediante el
backend. El interruptor espera confirmación del servidor antes de mostrar
el valor guardado y conserva el anterior ante un rechazo.

La pestaña Envíos consulta la cola administrativa por estado, fecha de creación
y páginas de 25, 50 o 100 registros. Incluye Pendiente, En proceso, Enviado,
Cancelado, Fallido y Resultado incierto, además de intentos, fechas y último
error controlado. Las fechas elegidas corresponden a días dominicanos
completos y se envían en UTC.

| Operación | Endpoint |
|---|---|
| Bandeja personal | GET /api/notifications |
| Marcar un aviso | POST /api/notifications/{id}/read |
| Marcar todos | POST /api/notifications/read-all |
| Consultar preferencia | GET /api/notifications/email-preference |
| Guardar preferencia | PUT /api/notifications/email-preference |
| Consultar envíos | GET /api/notifications/email-queue |

Para comprobarlo, abrir la campana, expandir un aviso pendiente, marcarlo y
verificar el contador al volver al panel. Revisar los filtros y páginas en
Envíos y el comportamiento del interruptor ante errores. La suite automatizada
verifica contratos, estados rechazados y conservación de datos.
