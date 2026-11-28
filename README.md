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
flutter run --dart-define=API_BASE_URL=https://pirry-ledger-1.onrender.com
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

Por defecto, el usuario ejecuta las pruebas, compilaciones y sesiones en su
teléfono real. Franklin autorizó al agente a ejecutar estas comprobaciones y
usar el Samsung conectado durante esta actualización. Cada resultado indica
quién lo ejecutó y qué evidencia sigue pendiente.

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

Al elegir **Mi cuenta → Cerrar sesión**, se llama a `/api/auth/logout`, se
elimina la credencial local de Admin y se vuelve automáticamente al login.
La redirección funciona también cuando la sesión se restauró al abrir la app.
Atrás y las rutas protegidas no vuelven a mostrar el panel sin autenticarse.
Si la petición falla por conexión, el core conserva su comportamiento de
limpiar la sesión local; la revocación en el servidor no queda confirmada.

Verificación del agente del 27 de noviembre de 2026: se reprodujo primero
el fallo con la credencial local eliminada y la ruta todavía en `/home`.
Después pasaron 27 pruebas de acceso, restauración, cierre y navegación con
`flutter test test/features/auth/logout_redirect_test.dart test/session_restore_test.dart test/features/auth/access_flow_test.dart test/shared/widgets/admin_more_menu_test.dart --no-pub`.
Incluyen teléfono, tablet vertical y horizontal, fallo de red y sesión
invalidada con otra pantalla abierta. `flutter analyze --no-pub` no encontró
incidencias. Esta corrección de navegación complementa **RF-CA-18 — Cierre
de sesión**; no cambia el contrato del backend ni el almacenamiento del core.
El agente compiló e instaló la versión actualizada en el Samsung SM-G998U
contra Render, esperó la restauración y pulsó **Mi cuenta → Cerrar sesión**.
Se observó el formulario de login sin navegar manualmente.

## Compatibilidad de facturación en Admin

- Al abrir, la app espera la restauración de sesión. Si falla la conexión,
  permite reintentar o ir al formulario de acceso.
- El rechazo de una transferencia solicita deudor y motivo obligatorio.
- Los abonos requieren monto positivo y método Efectivo o Transferencia.
  Una transferencia pendiente conserva el saldo hasta su confirmación.
- Ante un error del servidor, el formulario conserva los valores para corregirlos.
- Después de completar una operación se consulta de nuevo el detalle
  administrativo para mostrar el saldo y el historial vigentes.

Verificación automatizada con `flutter test --no-pub` y
`flutter analyze --no-pub`. Para la revisión en el teléfono se deben comprobar
restauración de sesión, rechazo con motivo, abono en efectivo y abono por
transferencia con registros de prueba. La paleta del admin usa blanco, negro
y rojo con transiciones que respetan el movimiento reducido.

## Ventas y reportes

Inicio consulta `/api/reports/business/open-sales` para las jornadas abiertas.
El apartado Reportes permite elegir cualquiera de los diez reportes del backend.

Inicio muestra primero **Ventas en curso** y debajo **Ventas de esta semana**.
La tarjeta semanal consulta
`/api/reports/business/sales` con `grouping=Week`, desde el lunes hasta la fecha
actual en horario dominicano (UTC-4). Muestra el importe global del servidor,
las fechas consultadas y la indicación **Jornadas cerradas · todas las sucursales**.
Las jornadas abiertas siguen en **Ventas en curso**, en una tarjeta separada.
No se suman consultas independientes ni se presenta un error como importe cero.
El botón Actualizar y el gesto hacia abajo consultan de nuevo la semana; el
gesto recalcula sus fechas si cambió el día o empezó otra semana.

Verificación del agente del 27 de noviembre de 2026 (RF-REP-02/03/05): la
prueba de Inicio falló primero por la ausencia de la tarjeta. Tras integrarla,
`flutter test --no-pub` pasó con 141 pruebas y `flutter analyze --no-pub` no
encontró incidencias. Los contratos comprueban lunes, domingo, el cambio de
semana a las 04:00 UTC, el cruce de año, los totales del servidor, cero y 403.
Las pruebas de Inicio cubren teléfono y tablet vertical y horizontal, refresco
al cambiar de semana y reintento tras error. En el Samsung SM-G998U se cargó
la integración contra Render y se observó la tarjeta del 23 al 27 de noviembre
con RD$ 0.00 y las ventas en curso separadas. No se modificaron registros
del negocio ni se añadieron dependencias, cambios de backend o de core.
También se compiló con
`flutter build apk --debug --no-pub --dart-define=API_BASE_URL=https://pirry-ledger-1.onrender.com`
y se instaló el APK actualizado en el Samsung, conservando su sesión.
Tras colocar Ventas en curso primero, el agente ejecutó
`flutter test test/shared/widgets/home_weekly_sales_test.dart --no-pub`:
5 pruebas aprobadas en teléfono y tablet vertical y horizontal, incluidos
refresco y reintento. `flutter analyze --no-pub` quedó sin incidencias.
Se recompiló e instaló el APK y se verificó el orden en el Samsung SM-G998U.

| Reporte | Ruta bajo /api/reports |
|---|---|
| Ventas | /business/sales |
| Cobros | /business/collections |
| Productos | /business/products |
| Exclusiones | /business/exclusions |
| Empleados | /business/employees |
| Deudas pendientes | /business/debts/pending |
| Deudas saldadas | /business/debts/settled |
| Cierres | /business/closings |
| Jornadas abiertas | /business/open-sales |
| Solicitudes de permiso | /permission-requests |

Se pueden seleccionar varias sucursales. Todas equivale a omitir el filtro.
Los históricos parten del mes actual y permiten cambiar el período. Las fechas
se interpretan por jornada, y las horas se presentan en horario dominicano.
Jornadas abiertas solo utiliza sucursales.

Ventas incluye accesos a este mes, mes anterior, elección de mes y año,
y este año, además del rango personalizado. El mes actual y el año actual
se consultan hasta hoy. Ventas admite agrupación diaria, semanal y mensual. Ventas, productos y empleados
permiten filtrar por nombres históricos exactos, uno por línea y respetando
mayúsculas. Con productos seleccionados, los métodos de cobro pueden omitirse
por contrato. Los totales globales y por sucursal se leen de la respuesta.

Deudas y cierres tienen páginas de 25, 50 o 100 registros y controles Anterior
y Siguiente. Sus totales corresponden al filtro completo. Las transferencias
pendientes conservan el saldo confirmado. Una jornada reabierta muestra su copia
informativa y se excluye de los totales cerrados.

Para comprobarlo en el teléfono, abrir Reportes, seleccionar cada tipo y probar
fechas, sucursales, agrupación, nombres históricos y paginación. Los errores
presentan el mensaje del backend y permiten reintentar.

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

## Revisión administrativa de facturas

El detalle conserva y presenta el nombre e identificador del emisor y la jornada
asociada. Las respuestas antiguas con esos campos ausentes se muestran con una
indicación de dato no disponible o de jornada sin asociar.

Para facturas pagadas o en deuda, Revisar anulación abre las solicitudes de
Permisos correspondientes a esa factura. El emisor solicita la anulación desde
caja. El administrador revisa la solicitud y confirma Aprobar y anular antes de
enviar la aprobación. El backend realiza la anulación en esa misma operación.
Al volver al detalle, la app consulta de nuevo el estado de la factura.

El acceso de ventas de Permisos abre el apartado Reportes con datos reales.

Los pagos de Facturas y Deudas se presentan con el mismo detalle desplegable.
Muestra importe recibido y cambio cuando existen, fechas de registro y
resolución, responsables y motivo de rechazo. La ausencia de importes
opcionales no se interpreta como cero. Las fechas se muestran en horario
dominicano. Las acciones de confirmar o rechazar abonos siguen accesibles sin
expandir el detalle.

El historial de ediciones incluye fecha, responsable y cantidad de productos,
y muestra un estado vacío cuando no hay ediciones. Los responsables se
identifican usando el directorio administrativo existente. Si no se puede
consultar o el usuario no aparece, se conserva el identificador que entregó
el backend. Los nombres del directorio son los actuales.

Verificación del agente del 27 de noviembre de 2026, 77 pruebas de Flutter
aprobadas y análisis estático sin incidencias. Se verificaron importes
opcionales, rechazo con motivo, responsables con directorio no disponible y
texto grande en teléfono y tablet en ambas orientaciones. El cambio cargó en
la sesión Flutter del Samsung. Los pagos y ediciones reales siguen pendientes
de revisión en el dispositivo con datos disponibles.

## Ayuda de acceso

El login reúne la ayuda en **¿No puedes entrar?**. Abre un flujo de pantalla
completa que conserva el correo escrito y permite elegir entre recuperar la
contraseña o solicitar otro enlace de activación.

El acceso usa una marca centrada y una única tarjeta con el formulario y el
enlace de ayuda. Se eliminaron la bienvenida, la descripción y el pie de rol
repetitivos. La tarjeta incorpora sombra suave, esquinas redondeadas y campos
oscuros; la marca conserva su rojo con una sombra discreta. Estos estilos se
limitan al login. La vista previa **Acceso minimalista** está en
`login_components.dart` y no necesita una sesión.
El fondo usa negro grafito con un degradado tenue de `#1B1B1E` a `#0D0D0F`.
La transición es amplia y las sombras de la tarjeta y de la marca se
mantienen reducidas.
El ajuste a grafito pasó el análisis estático; el agente recompiló, instaló
y verificó visualmente el degradado tenue en el Samsung SM-G998U.

Verificación del agente del 27 de noviembre de 2026: 17 pruebas aprobadas con
`flutter test test/features/auth/access_flow_test.dart test/features/auth/logout_redirect_test.dart test/session_restore_test.dart --no-pub`
y análisis sin incidencias con `flutter analyze --no-pub`. Se amplió la
comprobación de teclado para alcanzar también el botón de entrada del login
con texto grande, en teléfono y tablet vertical y horizontal. La prueba espera
el ajuste de foco antes de desplazar y pulsar los controles. Se conservan la
validación, los errores, el autocompletado, la recuperación y el cierre de sesión.
El agente recompiló e instaló el APK de depuración contra Render en el Samsung
SM-G998U y comprobó visualmente el nuevo login con la marca centrada, el
formulario compacto y sus sombras.
Con el teclado abierto en el Samsung se observaron ambos campos y el botón
de entrada accesibles, sin escribir ni enviar credenciales.

La recuperación conecta el correo, la indicación de revisar el buzón y el
formulario de código y nueva contraseña. También permite continuar directamente
con **Ya tengo un código**. Se comprueba la confirmación de contraseña y se
espera la respuesta del backend antes de mostrar éxito. Los errores conservan
los campos y permiten reintentar. El regreso al login tras completar el cambio
limpia la contraseña anterior. La activación mantiene la misma respuesta
condicional para cualquier correo, sin revelar si existe una cuenta.

Se reutilizan `/api/auth/recovery`, `/api/auth/reset-password` y
`/api/auth/resend-activation` (RF-CA-09, RF-CA-10, RF-CA-11 y RF-CA-14).
No se añadieron dependencias ni se modificó el core compartido.

El agente comprobó el fallo inicial de la prueba por los tres botones sueltos
y después las 10 pruebas del nuevo flujo. La suite completa pasó con 69 pruebas
y `flutter analyze --no-pub` no encontró incidencias. Incluye rechazo sin avance,
reintento, envío único, regreso con Atrás, teclado, movimiento reducido y texto
grande en teléfono y tablet vertical y horizontal. En el Samsung SM-G998U se
revisaron visualmente el login, las opciones de ayuda y los formularios. El
envío de correo y el cambio real de contraseña quedan pendientes de una prueba
con una cuenta destinada a ese fin.

## Gestión operativa de deudas y jornadas

Deudas consulta el listado operativo por sucursal y permite filtrar pendientes
y saldadas. El detalle muestra el saldo confirmado, transferencias pendientes,
fecha de emisión y el historial administrativo de pagos. Permite registrar
abonos y confirmar o rechazar una transferencia individual. El rechazo requiere
motivo. El saldo y el historial se recargan tras la respuesta del servidor.

Jornadas se abre desde Más o desde los accesos de Inicio. Se selecciona una
sucursal física para consultar su última jornada. Cerrar y reabrir requieren
confirmación. Si el servidor rechaza la operación, se conserva la jornada y se
muestra su mensaje. Ante `409 UnfinishedInvoices`, se presenta la lista exacta
de facturas y sus emisores entregada por el backend. **Revisar factura** abre
su detalle y actualiza la jornada al volver. La lista se identifica como la del
último intento y se conserva al volver de una revisión. Cambiar de sucursal,
actualizar o iniciar otro intento descarta la lista anterior. Un cierre
confirmado elimina los bloqueos. Si faltan detalles válidos, se conserva el
mensaje sin reconstruir ni mostrar una lista parcial.

Ver facturas de la jornada filtra por su identificador y
sucursal para revisar los registros involucrados. El cierre guardado se muestra
como copia, incluida su condición informativa cuando la jornada se reabre.

Esta integración requiere el core con el commit `8c3e840`, publicado en el
[PR 11 hacia develop](https://github.com/franklinpeguerodev/pirry-ledger-core/pull/11).
El contrato conserva el código y los detalles públicos de los errores HTTP.

Verificación del agente del 27 de noviembre de 2026, 88 pruebas de Admin
aprobadas, incluidas 11 sobre bloqueos, y análisis estático sin incidencias.
Se observaron las pruebas fallando antes de incorporar los datos en core y UI.
La suite del core pasó con 28 pruebas y Standard pasó el análisis con esta
revisión. La integración cargó en el Samsung mediante recarga de Flutter.
El cierre con facturas reales en el dispositivo sigue pendiente.

La barra móvil incluye Inicio, Facturas, Deudas, Reportes y Más. El menú Más
conserva Usuarios, Productos, Sucursales, Jornadas y Permisos.

Más abre un modal centrado con tarjetas de color, iconos y una descripción por
sección. Agrupa Productos, Sucursales y Jornadas en **Tu negocio**, y Usuarios
y Permisos en **Equipo y acceso**. Indica la sección actual, admite desplazarse
con texto grande y permite cerrar el menú o volver al inicio desde su pie.
La entrada respeta la preferencia de movimiento reducido.

Las cinco opciones muestran una flecha de regreso. Cuando se abren desde el
menú, la flecha y Atrás de Android vuelven a Inicio. Si existe una operación
anterior en el historial de navegación, se vuelve a ella. Cerrar el modal
conserva la pantalla desde la que se abrió.

Verificación del agente del 27 de noviembre de 2026, 98 pruebas de Flutter
aprobadas y análisis estático sin incidencias. Se comprobó primero la ausencia
de la flecha mediante una prueba fallida. Las pruebas cubren las cinco opciones,
Atrás de Android, cierre del modal, conservación del historial y texto grande
en teléfono y tablet vertical y horizontal. En el Samsung SM-G998U se revisó
el menú con las cinco tarjetas visibles y el regreso desde Jornadas a Inicio.

| Operación | Endpoint |
|---|---|
| Listado de deudas | GET /api/billing/debts |
| Resumen de deuda | GET /api/billing/debts/{id} |
| Historial de pagos | GET /api/admin/debts/{id}/payments |
| Confirmar transferencia | POST /api/admin/debts/{id}/payments/{paymentId}/confirm |
| Rechazar transferencia | POST /api/admin/debts/{id}/payments/{paymentId}/reject |
| Jornada actual | GET /api/billing/branches/{branchId}/business-days/current |
| Cerrar jornada | POST /api/billing/branches/{branchId}/business-days/{id}/close |
| Reabrir jornada | POST /api/billing/branches/{branchId}/business-days/{id}/reopen |

Verificación del agente, autorizada por Franklin, el 27 de noviembre de 2026

- Suite de Flutter, 59 pruebas aprobadas. Incluye contratos, rechazo sin cambio
  de estado, confirmación de abonos, cierre y reapertura, y navegación móvil.
- Análisis estático con `flutter analyze --no-pub`, sin incidencias.
- Samsung SM-G998U conectado al backend de Render, consultas de Deudas y
  Jornadas y navegación verificadas. El listado de deudas estaba vacío y Pirry
  Duarte no tenía jornada. Las operaciones de escritura quedan pendientes de
  verificación en el dispositivo con datos de prueba disponibles.
- Documentos aplazados por indicación de Franklin. No se añadieron paquetes.

## Actualización automática y gesto para refrescar

Crear o editar categorías y subcategorías vuelve a consultar el catálogo sin
salir de la pantalla. Al gestionar categorías desde el formulario de producto,
las opciones se actualizan al volver y se conservan los datos escritos.
Productos, usuarios, sucursales y permisos recargan sus listados después de
que el servidor confirme la operación. Las acciones sobre facturas, pagos y
jornadas también actualizan sus datos y los indicadores relacionados.

Se puede deslizar hacia abajo para actualizar Inicio, Usuarios, Productos,
Categorías, Sucursales, Facturas y su detalle, Permisos, Deudas y su detalle,
Jornadas, Reportes, la bandeja de notificaciones, la preferencia de correo y
la cola de envíos. El gesto funciona con pocos registros, listados vacíos y
errores de carga. Conserva los filtros y fechas; el indicador espera a que
termine la consulta. Las respuestas antiguas de los listados no reemplazan
una consulta más reciente.

Verificación del agente, autorizada por Franklin, el 27 de noviembre de 2026:

- Se reprodujo primero la creación sin actualización mediante una prueba
  fallida: el callback de `setState` devolvía un `Future`. Después pasó con
  la consulta separada del cambio de estado.
- `flutter test --no-pub`: 122 pruebas aprobadas. Incluye 18 pruebas de gesto,
  recuperación de errores, fechas, jornada seleccionada y respuestas tardías.
- Después se amplió la prueba de categorías a teléfono y tablet vertical y
  horizontal. `flutter test test/features/products/categories_refresh_test.dart --no-pub`:
  8 pruebas aprobadas, con creación, edición de subcategorías,
  rechazo sin alterar datos, espera de la consulta y regreso al formulario.
- `flutter analyze --no-pub`: sin incidencias. `git diff --check`: aprobado.
- El APK actualizado se compiló e instaló con `flutter run` en el Samsung
  SM-G998U contra Render. Se revisó el gesto de Productos con la lista vacía
  y de Categorías con el catálogo existente.
  La creación real de registros en el dispositivo queda pendiente; las
  operaciones de creación se verificaron con respuestas simuladas.
- No se añadieron dependencias ni se modificaron el backend o el core.
