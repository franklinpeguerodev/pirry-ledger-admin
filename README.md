# Pirry Ledger Admin

Aplicación Flutter solo para Android de administración de Pirry Ledger, el ERP
del negocio de comida rápida Pirry, que tiene dos sucursales. Se usa a diario en
tablet y consume la API de `pirry-ledger-backend`.

Con la app, el Administrador:

- inicia sesión, activa cuentas, recupera contraseñas, cambia la suya y cierra sesión;
- administra usuarios y roles, sucursales, productos, categorías y fotos del catálogo;
- revisa facturas, pagos y ediciones, y gestiona deudas y jornadas por sucursal;
- consulta reportes y ventas, revisa notificaciones y la cola de correo, y resuelve solicitudes de permiso.

La lógica que comparte con la app de caja (sesión, errores, almacenamiento del
token, fotos y tema) vive en `pirry-ledger-core`. Las reglas de negocio y los
permisos viven en el backend: la app solo muestra estados que el servidor confirma.

Este README explica qué contiene el proyecto, cómo prepararlo y ejecutarlo, cómo
verificarlo y qué queda pendiente. No contiene la URL del backend ni valores
secretos: se pasan al compilar (sección 4).

## Índice

1. [Qué contiene y qué no](#1-qué-contiene-y-qué-no)
2. [Requisitos](#2-requisitos)
3. [Estructura del proyecto](#3-estructura-del-proyecto)
4. [Configuración del backend](#4-configuración-del-backend)
5. [Comandos de referencia](#5-comandos-de-referencia)
6. [Ramas y Pull Requests](#6-ramas-y-pull-requests)
7. [Acceso y sesión](#7-acceso-y-sesión)
8. [Navegación y pantallas](#8-navegación-y-pantallas)
9. [Módulos](#9-módulos)
10. [Actualización por gesto y cambios automáticos](#10-actualización-por-gesto-y-cambios-automáticos)
11. [Red, certificado y pinning](#11-red-certificado-y-pinning)
12. [Endpoints que consume](#12-endpoints-que-consume)
13. [Pruebas automatizadas](#13-pruebas-automatizadas)
14. [Límites conocidos y pendientes](#14-límites-conocidos-y-pendientes)
15. [Historial de verificación del README](#15-historial-de-verificación-del-readme)

## 1. Qué contiene y qué no

**Contiene:**

- El código Flutter de la app (`lib/`), sus pruebas (`test/`) y el proyecto Android (`android/`).
- Los módulos de acceso, inicio, usuarios, sucursales, productos, facturas, deudas,
  jornadas, reportes, notificaciones y permisos (sección 9).
- La configuración de red de Android, con el pinning del certificado del backend
  (`network_security_config.xml`, sección 11).
- El icono del lanzador para las cinco densidades de Android (sección 9.8).
- Las dependencias en `pubspec.yaml` y las reglas de análisis en `analysis_options.yaml`.

**No contiene:**

- El backend ni sus reglas de negocio: viven en `pirry-ledger-backend`.
- La app de caja: está en `pirry-ledger-standard`.
- El código compartido vive en `pirry-ledger-core`. La app lo resuelve desde Git.
- La URL del backend ni ningún valor secreto. Se pasan al compilar (sección 4).
- Carpetas generadas o locales que Git ignora: `build/`, `.dart_tool/`, `.idea/`,
  `pubspec_overrides.yaml`, `android/local.properties` y las instrucciones locales
  del asistente (`AGENTS.md`, `.agents/skills/`).

## 2. Requisitos

- Flutter estable compatible con Dart `^3.13.5`, según `pubspec.yaml`. La versión
  instalada en el equipo de verificación es Flutter 3.47.7 (canal stable).
- Android SDK, y un teléfono o tablet Android con depuración USB, o un emulador.
- Git y acceso al repositorio `pirry-ledger-core` al resolver las dependencias.
  `pubspec.yaml` fija la revisión publicada de Core 1.1.0. Para probar cambios
  locales del Core, se puede usar `pubspec_overrides.yaml` con una dependencia por ruta.
- Un backend accesible: local (sección 4) o desplegado. La dirección la indica el equipo.

Dependencias principales:

| Paquete | Restricción | Para qué |
|---|---|---|
| `flutter_riverpod` | `^2.6.1` | Providers de repositorios, sesión y consultas. |
| `go_router` | `^14.2.0` | Rutas y redirección según la sesión. |
| `image_picker` | `^1.2.4` | Tomar o elegir la foto de un producto. |
| `pirry_ledger_core` | Core 1.1.0 (`bc01ea6`) | Cliente HTTP, token, errores, fotos y tema compartidos. |
| `flutter_lints` (dev) | `^4.0.0` | Reglas del análisis estático. |
| `flutter_test` (dev) | SDK de Flutter | Pruebas automatizadas. |

## 3. Estructura del proyecto

```
pirry-ledger-admin/
├── lib/
│   ├── main.dart            Arranque: valida API_BASE_URL y usa el almacenamiento de Admin
│   ├── app.dart             Router (go_router), restauración de sesión y tema
│   ├── providers.dart       Providers de repositorios y de las consultas de Inicio y Reportes
│   ├── features/
│   │   ├── auth/            Acceso, activación, recuperación y cambio de contraseña
│   │   ├── users/           Usuarios, roles y sucursal asignada
│   │   ├── branches/        Sucursales
│   │   ├── products/        Productos, categorías y fotos
│   │   ├── invoices/        Facturas, pagos, transferencias y ediciones
│   │   ├── debts/           Deudas por sucursal y abonos
│   │   ├── business_days/   Jornadas por sucursal
│   │   ├── reports/         Reportes y ventas
│   │   ├── notifications/   Bandeja, preferencia de correo y cola de envíos
│   │   └── permissions/     Solicitudes de permiso
│   └── shared/widgets/      Shell con navegación, menú Más, Inicio, tema y pantalla de bloqueo
├── test/                    Pruebas automatizadas, sin red ni backend
├── android/                 Proyecto Android: manifiesto, icono, red y firma
├── analysis_options.yaml    Reglas del análisis estático
├── pubspec.yaml             Dependencias y versión (1.0.0+1)
├── pubspec.lock             Versiones resueltas de las dependencias
├── .metadata                Metadatos que usa la herramienta de Flutter
└── README.md
```

## 4. Configuración del backend

La URL del backend no está en el código. Se pasa al compilar con `--dart-define`:

| Nombre | Para qué | Dónde se define |
|---|---|---|
| `API_BASE_URL` | Dirección base del backend a la que llama la app. | Línea de comandos de `flutter run` o `flutter build`. |

- El valor lo indica el equipo. No se escribe en el repositorio ni en este README:
  aquí aparece como `<URL_DEL_BACKEND>`.
- Si falta, la app lanza un error al iniciar y no arranca. La comprobación está en
  `Env.validate()` del core (`pirry-ledger-core/lib/config/env.dart`).
- Para desarrollo local desde el emulador Android, `http://10.0.2.2:5243` apunta al
  `localhost` del equipo donde corre el backend. Esa dirección solo sirve desde el
  emulador de ese equipo.

## 5. Comandos de referencia

```powershell
flutter analyze
flutter test
flutter run --dart-define=API_BASE_URL=<URL_DEL_BACKEND>
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:5243
flutter build apk --release --dart-define=API_BASE_URL=<URL_DEL_BACKEND>
flutter build apk --debug --no-pub --dart-define=API_BASE_URL=<URL_DEL_BACKEND>
```

- `flutter analyze` y `flutter test` no necesitan backend. Las pruebas no usan red.
- `flutter build apk --release` firma con la llave de depuración. Ver la sección 14.
- Por defecto, las pruebas de Flutter, las compilaciones y las sesiones en el
  teléfono real las ejecuta Franklin. Cuando él autoriza al agente, el resultado de
  cada comprobación indica quién la ejecutó y qué evidencia sigue pendiente.

## 6. Ramas y Pull Requests

- **Base:** `develop`. No se hacen commits directos a `develop` ni a `main`. `main`
  recibe las entregas desde `develop`, por ejemplo la entrega «MVP 1.0» (PR #21).
- **Nombre de rama:** `tipo/descripcion-corta`, en minúsculas y con guiones. Tipos:
  `feature`, `chore`, `fix` y `docs`. Una rama por tema. Ejemplo: `docs/expand-admin-readme`.
- **Commits:** asunto en inglés y en modo imperativo, un cambio por commit, y el ID
  del requisito cuando aplique. Ejemplo: `Remove backend URL from admin README`.
- **Pull Request:** título en inglés, como los anteriores. La descripción sigue la
  plantilla de `pirry-ledger-core/.github/PULL_REQUEST_TEMPLATE.md`, con sus cuatro
  secciones en español: *Qué cambia*, *Por qué*, *Cómo probarlo* y *Qué NO incluye*.
  Cita los IDs de requisito que toca el cambio.
- **Documentación en el mismo PR:** si un cambio altera cómo se ejecuta o se verifica
  la app, este README se actualiza en ese mismo PR.
- **Antes de cada commit:** revisar `git status` y `git diff --staged`, comprobar las
  rutas nuevas con `git check-ignore -v <ruta>`, y no subir `build/`, `.dart_tool/`,
  llaves, contraseñas ni la URL del backend.
- **Autorización:** no se hace push ni se abre un PR sin autorización de Franklin.
  Una autorización para un repositorio no aplica a los demás.

## 7. Acceso y sesión

Solo usuarios con rol `Administrator` pueden usar la app. Si un usuario `Standard`
inicia sesión, la app muestra «Acceso solo para administradores.», cierra su sesión y
se queda en el formulario de acceso. La autorización se verifica también en el
servidor para cada operación.

**Inicio de sesión.** El core llama a `POST /api/auth/login`, guarda el token en
almacenamiento cifrado con la clave `pirry_ledger_admin_token` y consulta `GET /me`
para conocer nombre, correo, rol y sucursal.

**Restauración al abrir.** La app espera la restauración de sesión con el token
guardado. Si falla la conexión, permite reintentar o ir al formulario de acceso.

**Cierre de sesión.** Al elegir **Mi cuenta → Cerrar sesión**, se llama a
`/api/auth/logout`, se elimina la credencial local de Admin y se vuelve
automáticamente al login. La redirección funciona también cuando la sesión se
restauró al abrir la app. Atrás y las rutas protegidas no vuelven a mostrar el panel
sin autenticarse. Si la petición falla por conexión, el core conserva su
comportamiento de limpiar la sesión local; la revocación en el servidor no queda confirmada.

Verificación del agente del 27 de noviembre de 2026: se reprodujo primero el fallo
con la credencial local eliminada y la ruta todavía en `/home`. Después pasaron 27
pruebas de acceso, restauración, cierre y navegación con
`flutter test test/features/auth/logout_redirect_test.dart test/session_restore_test.dart test/features/auth/access_flow_test.dart test/shared/widgets/admin_more_menu_test.dart --no-pub`.
Incluyen teléfono, tablet vertical y horizontal, fallo de red y sesión invalidada con
otra pantalla abierta. `flutter analyze --no-pub` no encontró incidencias. Esta
corrección de navegación complementa **RF-CA-18 — Cierre de sesión**; no cambia el
contrato del backend ni el almacenamiento del core. El agente compiló e instaló la
versión actualizada en el Samsung SM-G998U contra el backend desplegado, esperó la
restauración y pulsó **Mi cuenta → Cerrar sesión**. Se observó el formulario de
login sin navegar manualmente.

### Ayuda de acceso

El login reúne la ayuda en **¿No puedes entrar?**. Abre un flujo de pantalla completa
que conserva el correo escrito y permite elegir entre recuperar la contraseña o
solicitar otro enlace de activación.

La recuperación conecta el correo, la indicación de revisar el buzón y el formulario
de código y nueva contraseña. También permite continuar directamente con **Ya tengo
un código**. Se comprueba la confirmación de contraseña y se espera la respuesta del
backend antes de mostrar éxito. Los errores conservan los campos y permiten
reintentar. El regreso al login tras completar el cambio limpia la contraseña
anterior. La activación mantiene la misma respuesta condicional para cualquier
correo, sin revelar si existe una cuenta.

Se usan `/api/auth/recovery`, `/api/auth/reset-password` y
`/api/auth/resend-activation` (RF-CA-09, RF-CA-10, RF-CA-11 y RF-CA-14). No se
añadieron dependencias ni se modificó el core compartido.

El agente comprobó el fallo inicial de la prueba por los tres botones sueltos y
después las 10 pruebas del nuevo flujo. La suite completa pasó con 69 pruebas y
`flutter analyze --no-pub` no encontró incidencias. Incluye rechazo sin avance,
reintento, envío único, regreso con Atrás, teclado, movimiento reducido y texto
grande en teléfono y tablet vertical y horizontal. En el Samsung SM-G998U se
revisaron visualmente el login, las opciones de ayuda y los formularios. El envío de
correo y el cambio real de contraseña quedan pendientes de una prueba con una cuenta
destinada a ese fin.

Verificación del agente del 27 de noviembre de 2026: 17 pruebas aprobadas con
`flutter test test/features/auth/access_flow_test.dart test/features/auth/logout_redirect_test.dart test/session_restore_test.dart --no-pub`
y análisis sin incidencias con `flutter analyze --no-pub`. Se amplió la comprobación
de teclado para alcanzar también el botón de entrada del login con texto grande, en
teléfono y tablet vertical y horizontal. La prueba espera el ajuste de foco antes de
desplazar y pulsar los controles. Se conservan la validación, los errores, el
autocompletado, la recuperación y el cierre de sesión. El agente recompiló e instaló
el APK de depuración contra el backend desplegado en el Samsung SM-G998U y comprobó
visualmente el nuevo login con la marca centrada, el formulario compacto y sus
sombras. Con el teclado abierto en el Samsung se observaron ambos campos y el botón
de entrada accesibles, sin escribir ni enviar credenciales.

## 8. Navegación y pantallas

| Ruta | Pantalla | Cómo se llega |
|---|---|---|
| `/login` | Acceso | Sin sesión |
| `/home` | Inicio | Barra inferior |
| `/invoices` y `/invoices/:id` | Facturas y detalle | Barra inferior; desde Jornadas con `businessDayId` y `branchId` |
| `/debts` y `/debts/:id` | Deudas y detalle | Barra inferior |
| `/reports` | Reportes | Barra inferior |
| `/users`, `/products`, `/branches`, `/business-days`, `/permissions`, `/audit` | Usuarios, Productos, Sucursales, Jornadas, Permisos y Auditoría | Menú Más |
| `/products/categories` | Categorías y subcategorías | Productos → Categorías |
| `/change-password` | Cambio de contraseña | Mi cuenta → Cambiar contraseña |
| `/notifications` | Notificaciones | Campana del panel |
| `/blocked` | Pantalla de bloqueo | Ruta registrada; hoy ningún flujo la abre (sección 14) |

La barra móvil incluye Inicio, Facturas, Deudas, Reportes y Más.

Más abre un modal centrado con filas de fondo neutro, iconos circulares y una
descripción por sección. Agrupa Productos, Sucursales y Jornadas en **Tu negocio**,
y Usuarios, Permisos y Auditoría en **Equipo y acceso**. La sección actual muestra
«Estás aquí». La lista se desplaza entre el encabezado y el botón fijo **Volver al
inicio**. La entrada respeta la preferencia de movimiento reducido.

Las seis opciones muestran una flecha de regreso. Cuando se abren desde el menú, la
flecha y Atrás de Android vuelven a Inicio. Si existe una operación anterior en el
historial de navegación, se vuelve a ella. Cerrar el modal conserva la pantalla desde
la que se abrió.

Verificación del agente del 27 de noviembre de 2026, 98 pruebas de Flutter aprobadas
y análisis estático sin incidencias. Se comprobó primero la ausencia de la flecha
mediante una prueba fallida. Las pruebas cubren las cinco opciones, Atrás de Android,
cierre del modal, conservación del historial y texto grande en teléfono y tablet
vertical y horizontal. En el Samsung SM-G998U se revisó el menú con las cinco tarjetas
visibles y el regreso desde Jornadas a Inicio.

## 9. Módulos

### 9.1 Inicio y reportes de ventas

Inicio consulta `/api/reports/business/open-sales` para las jornadas abiertas. El
apartado Reportes permite elegir cualquiera de los diez reportes del backend.

Inicio destaca **Ventas en curso**. Debajo muestra **Ventas de esta semana** junto a
los conteos de **Facturas** y **Productos** cuando el ancho y el tamaño del texto lo
permiten. Los accesos rápidos muestran el icono y el nombre de cada destino.
La tarjeta semanal consulta `/api/reports/business/sales` con `grouping=Week`, desde el
lunes hasta la fecha actual en horario dominicano (UTC-4). Muestra el importe global
del servidor, las fechas consultadas y la indicación **Jornadas cerradas · todas las
sucursales**. Las jornadas abiertas siguen en **Ventas en curso**, en una tarjeta
separada. No se suman consultas independientes ni se presenta un error como importe cero.
El botón Actualizar y el gesto hacia abajo consultan de nuevo la semana; el gesto
recalcula sus fechas si cambió el día o empezó otra semana.

Verificación del agente del 27 de noviembre de 2026 (RF-REP-02/03/05): la prueba de
Inicio falló primero por la ausencia de la tarjeta. Tras integrarla,
`flutter test --no-pub` pasó con 141 pruebas y `flutter analyze --no-pub` no encontró
incidencias. Los contratos comprueban lunes, domingo, el cambio de semana a las 04:00
UTC, el cruce de año, los totales del servidor, cero y 403. Las pruebas de Inicio
cubren teléfono y tablet vertical y horizontal, refresco al cambiar de semana y
reintento tras error. En el Samsung SM-G998U se cargó la integración contra el
backend desplegado y se observó la tarjeta del 23 al 27 de noviembre con RD$ 0.00 y
las ventas en curso separadas. No se modificaron registros del negocio ni se
añadieron dependencias, cambios de backend o de core. También se compiló con
`flutter build apk --debug --no-pub --dart-define=API_BASE_URL=<URL_DEL_BACKEND>` y se
instaló el APK actualizado en el Samsung, conservando su sesión. Tras colocar Ventas
en curso primero, el agente ejecutó `flutter test test/shared/widgets/home_weekly_sales_test.dart --no-pub`:
5 pruebas aprobadas en teléfono y tablet vertical y horizontal, incluidos refresco y
reintento. `flutter analyze --no-pub` quedó sin incidencias. Se recompiló e instaló el
APK y se verificó el orden en el Samsung SM-G998U.

Reportes disponibles:

| Reporte | Ruta bajo `/api/reports` |
|---|---|
| Ventas | `/business/sales` |
| Cobros | `/business/collections` |
| Productos | `/business/products` |
| Exclusiones | `/business/exclusions` |
| Empleados | `/business/employees` |
| Deudas pendientes | `/business/debts/pending` |
| Deudas saldadas | `/business/debts/settled` |
| Cierres | `/business/closings` |
| Jornadas abiertas | `/business/open-sales` |
| Solicitudes de permiso | `/permission-requests` |

Se pueden seleccionar varias sucursales. Todas equivale a omitir el filtro. Los
históricos parten del mes actual y permiten cambiar el período. Las fechas se
interpretan por jornada, y las horas se presentan en horario dominicano. Jornadas
abiertas solo utiliza sucursales.

Ventas incluye accesos a este mes, mes anterior, elección de mes y año, y este año,
además del rango personalizado. El mes actual y el año actual se consultan hasta hoy.
Ventas admite agrupación diaria, semanal y mensual. Ventas, productos y empleados
permiten filtrar por nombres históricos exactos, uno por línea y respetando
mayúsculas. Con productos seleccionados, los métodos de cobro pueden omitirse por
contrato. Los totales globales y por sucursal se leen de la respuesta.

El panel de Ventas responde cuánto vendió el negocio en jornadas cerradas y cómo
se distribuyeron las ventas por sucursal. Destaca el total y las facturas del período. Muestra ventas
semanales y, para rangos de hasta 62 días, ventas diarias acumuladas por sucursal.
Al consultar un mes agrega seis meses de historial y compara con el mes anterior.
Si el mes está en curso, la comparación usa los días transcurridos que existen en
el mes anterior. Las gráficas de tiempo ofrecen **Ver valores** para consultar los
importes exactos y los períodos sin registros. Cada tarjeta carga por separado y
explica si necesita otro rango. El panel también muestra los cinco
productos con mayor importe de venta en RD$ y, al consultar todos los productos, los métodos de
cobro por sucursal.

Deudas y cierres tienen páginas de 25, 50 o 100 registros y controles Anterior y
Siguiente. Sus totales corresponden al filtro completo. Las transferencias pendientes
conservan el saldo confirmado. Una jornada reabierta muestra su copia informativa y
se excluye de los totales cerrados.

Para comprobarlo en el teléfono, abrir Reportes, seleccionar cada tipo y probar
fechas, sucursales, agrupación, nombres históricos y paginación. Los errores presentan
el mensaje del backend y permiten reintentar.

Para revisar el rediseño, repetir el flujo en tablet vertical y horizontal. En
**Ventas**, comprobar los importes contra **Ver valores** y **Totales del conjunto**,
cambiar entre **Este mes** y **Mes anterior**, y seleccionar una sucursal y un producto.
Confirmar que el total refleja el filtro y que **Cobros por método y sucursal** aparece
al volver a **Todos los productos**. Revisar también el texto ampliado y el botón de
actualizar con el filtro aplicado (RF-REP-02, RF-REP-03 y RF-REP-05).

Verificación del rediseño el 1 de diciembre de 2026: el agente ejecutó
`flutter analyze --no-pub` sin incidencias. La ejecución de las pruebas de Flutter
y la revisión en tablet vertical y horizontal quedan pendientes.

Verificación del agente del 27 de noviembre de 2026: 141 pruebas de Flutter aprobadas,
con análisis sin incidencias, en la integración de reportes descrita arriba.

### 9.2 Facturas

El listado se puede filtrar por estado con una fila de opciones desplazable.
**Deuda pendiente del mes** usa el importe y el conteo del reporte de deudas
pendientes del servidor, para jornadas cerradas dentro del período que indica
la tarjeta. El filtro de estado cambia solo el listado. La vista de una jornada
concreta muestra sus facturas sin el resumen mensual.

El detalle de factura conserva y presenta el nombre e identificador del emisor y la
jornada asociada. Las respuestas antiguas con esos campos ausentes se muestran con
una indicación de dato no disponible o de jornada sin asociar.

**Operaciones con dinero.** La validación de la app guía la entrada, pero el backend
confirma cada operación:

- El rechazo de una transferencia solicita deudor y motivo obligatorio.
- Los abonos requieren monto positivo y método Efectivo o Transferencia. Una
  transferencia pendiente conserva el saldo hasta su confirmación.
- Ante un error del servidor, el formulario conserva los valores para corregirlos.
- Después de completar una operación se consulta de nuevo el detalle administrativo
  para mostrar el saldo y el historial vigentes.

Para facturas pagadas o en deuda, **Revisar anulación** abre las solicitudes de
Permisos correspondientes a esa factura. El emisor solicita la anulación desde caja.
El administrador revisa la solicitud y confirma **Aprobar y anular** antes de enviar
la aprobación. El backend realiza la anulación en esa misma operación. Al volver al
detalle, la app consulta de nuevo el estado de la factura.

El acceso de ventas de Permisos abre el apartado Reportes con datos reales.

Los pagos de Facturas y Deudas se presentan con el mismo detalle desplegable. Muestra
importe recibido y cambio cuando existen, fechas de registro y resolución,
responsables y motivo de rechazo. La ausencia de importes opcionales no se interpreta
como cero. Las fechas se muestran en horario dominicano. Las acciones de confirmar o
rechazar abonos siguen accesibles sin expandir el detalle.

El historial de ediciones incluye fecha, responsable y cantidad de productos, y
muestra un estado vacío cuando no hay ediciones. Los responsables se identifican
usando el directorio administrativo existente. Si no se puede consultar o el usuario
no aparece, se conserva el identificador que entregó el backend. Los nombres del
directorio son los actuales.

Verificación del agente del 27 de noviembre de 2026, 77 pruebas de Flutter aprobadas
y análisis estático sin incidencias. Se verificaron importes opcionales, rechazo con
motivo, responsables con directorio no disponible y texto grande en teléfono y tablet
en ambas orientaciones. El cambio cargó en la sesión Flutter del Samsung. Los pagos y
ediciones reales siguen pendientes de revisión en el dispositivo con datos disponibles.

### 9.3 Deudas y jornadas

Abre **Deudas** desde la navegación de Admin para consultar el listado operativo
por sucursal (RF-NEG-02). La tarjeta **Saldo pendiente** suma los saldos y cuenta
las deudas pendientes en la sucursal seleccionada. Elige **Todas**, **Pendientes**
o **Saldadas** para filtrar las filas sin cambiar ese resumen. Una fila con una
transferencia sin confirmar muestra **Transferencia pendiente**.

Para comprobarlo, elige **Todas las sucursales** y luego una sucursal con deudas
de prueba. Compara el saldo y el conteo con las filas pendientes, cambia el filtro
a **Saldadas** y comprueba que el resumen siga mostrando los pendientes de esa
sucursal. Toca una fila para abrir el detalle y vuelve para comprobar la recarga.
Usa **Actualizar deudas** o desliza hacia abajo para repetir la consulta.

Verificación del rediseño (1 de diciembre de 2026): el agente ejecutó
`flutter test test/features/operations/operational_screens_test.dart --name
"El saldo sigue la sucursal|Un error al actualizar conserva|Una respuesta
anterior no reemplaza|Volver del detalle actualiza" --no-pub`; las cuatro pruebas
de resumen y filtros, conservación de datos ante error, respuesta tardía y
recarga al volver del detalle pasaron. `flutter analyze --no-pub` y
`git diff --check` también pasaron. Franklin tiene pendientes las pruebas
completas de widgets de operaciones y actualización por gesto, y la revisión en
tablet vertical y horizontal con texto al 100 % y al 200 %. Sigue pendiente
comprobar que la prueba nueva falla en `develop` porque aún no existe la tarjeta
de resumen y pasa en esta rama.

El agente comprobó en el Samsung SM-G998U, mediante recarga de Flutter y una
captura de **Inicio**, que el ícono blanco de hamburguesa recuperó su recuadro
rojo y que el margen lo separa del borde de la barra superior. En teléfono el
ícono abre el menú de navegación.

El detalle muestra el saldo confirmado, transferencias pendientes, fecha de
emisión y el historial administrativo de pagos. Permite registrar abonos y confirmar
o rechazar una transferencia individual. El rechazo requiere motivo. El saldo y el
historial se recargan tras la respuesta del servidor.

Jornadas se abre desde Más o desde los accesos de Inicio. Se selecciona una sucursal
física para consultar su última jornada. Cerrar y reabrir requieren confirmación. Si
el servidor rechaza la operación, se conserva la jornada y se muestra su mensaje. Ante
`409 UnfinishedInvoices`, se presenta la lista exacta de facturas y sus emisores
entregada por el backend. **Revisar factura** abre su detalle y actualiza la jornada
al volver. La lista se identifica como la del último intento y se conserva al volver
de una revisión. Cambiar de sucursal, actualizar o iniciar otro intento descarta la
lista anterior. Un cierre confirmado elimina los bloqueos. Si faltan detalles válidos,
se conserva el mensaje sin reconstruir ni mostrar una lista parcial.

La vista usa el selector de sucursal en una cápsula, una tarjeta destacada con la fecha
y el estado confirmado, y filas para la apertura, el límite de emisión y el último
cierre. Las acciones para cerrar o reabrir y revisar las facturas tienen objetivos
amplios. La copia del cierre conserva sus importes y se muestra también después de
reabrir; seleccionar una sucursal sigue consultando su jornada automáticamente.
La confirmación de reapertura usa una hoja inferior con el estilo de Nueva categoría:
presenta la fecha y la copia informativa, y requiere elegir Cancelar o Confirmar. No se
cierra al tocar fuera ni al arrastrarla, y respeta la preferencia de movimiento reducido.

Ver facturas de la jornada filtra por su identificador y sucursal para revisar los
registros involucrados. El cierre guardado se muestra como copia, incluida su
condición informativa cuando la jornada se reabre.

Esta integración requiere el core con el commit `8c3e840`, publicado en el
[PR 11 hacia develop](https://github.com/franklinpeguerodev/pirry-ledger-core/pull/11).
El contrato conserva el código y los detalles públicos de los errores HTTP.

Verificación del agente del 27 de noviembre de 2026, 88 pruebas de Admin aprobadas,
incluidas 11 sobre bloqueos, y análisis estático sin incidencias. Se observaron las
pruebas fallando antes de incorporar los datos en core y UI. La suite del core pasó
con 28 pruebas y Standard pasó el análisis con esta revisión. La integración cargó en
el Samsung mediante recarga de Flutter. El cierre con facturas reales en el dispositivo
sigue pendiente.

Verificación del agente, autorizada por Franklin, el 27 de noviembre de 2026:

- Suite de Flutter, 59 pruebas aprobadas. Incluye contratos, rechazo sin cambio de
  estado, confirmación de abonos, cierre y reapertura, y navegación móvil.
- Análisis estático con `flutter analyze --no-pub`, sin incidencias.
- Samsung SM-G998U conectado al backend desplegado, consultas de Deudas y Jornadas y
  navegación verificadas. El listado de deudas estaba vacío y Pirry Duarte no tenía
  jornada. Las operaciones de escritura quedan pendientes de verificación en el
  dispositivo con datos de prueba disponibles.
- Documentos aplazados por indicación de Franklin. No se añadieron paquetes.

Endpoints de este módulo: sección 12.

### 9.4 Permisos

La pantalla de Permisos lista las solicitudes pendientes y las propias; permite
aprobarlas y rechazarlas. El rechazo exige un motivo. La aprobación de una anulación
es la que dispara la operación en el backend (sección 9.2). Las solicitudes se crean
al intentar una operación que requiere un permiso aún no concedido.

La vista distingue **Pendientes** de **Más** (solicitudes propias), muestra el conteo
de cada lista y presenta estados vacíos diferentes. La opción seleccionada ocupa su
mitad completa de la píldora. La cabecera mantiene fija la marca del shell. Desde una
solicitud de anulación se mantiene el acceso al detalle de la factura. Reportes sigue
disponible desde la navegación principal. No se ofrece creación manual desde Admin.

Verificación del agente del 1 de diciembre de 2026: `flutter analyze --no-pub` pasó
sin incidencias. Las pruebas Flutter y la revisión en teléfono/tablet, ambas
orientaciones y texto ampliado quedan pendientes para Franklin. Las referencias no
indican dimensiones en dp, escala de texto ni ajuste de movimiento; esas mediciones
también quedan pendientes de la revisión en dispositivo.

### 9.5 Usuarios, productos y sucursales

Estas pantallas consultan el catálogo y el directorio administrativo y envían cada
cambio al backend. La lista se recarga después de que el servidor confirma la operación.

- **Usuarios:** lista de usuarios; creación con nombre, correo, contraseña y sucursal;
  cambio de rol; desactivar y reactivar; forzar restablecimiento de contraseña;
  desbloquear; y asignar sucursal.
  La vista resume el total y los usuarios activos; cada tarjeta presenta nombre,
  correo, rol, estado y fecha de creación. El botón de acciones abre una hoja
  inferior con la identidad del usuario y sus operaciones disponibles. La cabecera
  conserva la marca fija del shell y ofrece el retorno desde el contenido de Usuarios.
  **Nuevo usuario** también se presenta en una hoja inferior con nombre, correo,
  contraseña y sucursal.
  No se muestran filtros por rol porque `GET /api/admin/users` no recibe ese criterio.
  Verificación del agente del 1 de diciembre de 2026: `flutter analyze --no-pub`
  no encontró incidencias. Las pruebas, la previsualización interactiva y la
  revisión en teléfono/tablet, ambas orientaciones y texto ampliado quedan
  pendientes para Franklin.
- **Productos:** lista de productos y categorías; crear y editar categorías y
  subcategorías; crear y editar productos (nombre, descripción, precio y subcategoría);
  activar o desactivar productos; y gestionar la foto (sección 9.7).
  En **Categorías**, expande una tarjeta para ver su conteo, editar sus subcategorías
  o volver a **Productos** con el filtro aplicado mediante **Ver productos**.
  En **Nuevo producto**, puedes seleccionar una foto y elegir la disponibilidad
  antes de guardar. Si el servidor confirma el alta y se interrumpe la actualización
  de la disponibilidad o de la foto, **Guardar** reintenta el paso pendiente
  con el producto ya creado.
- **Sucursales:** desde **Más → Sucursales**, consulta el total de sucursales
  físicas activas y elige **Todas** o una sucursal para filtrar la lista. Usa
  **Nueva sucursal** para registrar nombre y dirección. El lápiz permite editar
  esos datos y cambiar el estado. La tarjeta refleja los cambios al guardar
  cuando el servidor confirma la operación.

### 9.6 Notificaciones

La campana del panel abre un modal centrado y compacto con la bandeja personal
y las pestañas Correo y Envíos, e indica cuántos avisos siguen
sin leer. Al abrirla y volver al panel se actualiza el contador. La bandeja
permite actualizar, filtrar pendientes y marcar uno o todos como leídos.
Consultar o expandir un aviso conserva su estado de lectura.

La pestaña Correo consulta y guarda la preferencia personal mediante el backend. El
interruptor espera confirmación del servidor antes de mostrar el valor guardado y
conserva el anterior ante un rechazo.

La pestaña Envíos consulta la cola administrativa por estado, fecha de creación y
páginas de 25, 50 o 100 registros. Incluye Pendiente, En proceso, Enviado, Cancelado,
Fallido y Resultado incierto, además de intentos, fechas y último error controlado.
Las fechas elegidas corresponden a días dominicanos completos y se envían en UTC.

Para comprobarlo, abrir la campana, expandir un aviso pendiente, marcarlo y verificar
el contador al volver al panel. Revisar los filtros y páginas en Envíos y el
comportamiento del interruptor ante errores. La suite automatizada verifica contratos,
estados rechazados y conservación de datos.

Endpoints de este módulo: sección 12.

### 9.7 Fotos del catálogo

Cada producto puede tener una foto. Solo el Administrador la sube, la reemplaza o la
quita, y el backend es el que valida el archivo, le quita los metadatos y decide su
versión (ADR 015 del backend).

- En la lista de productos, el icono de la cámara abre el menú de la foto: **Tomar
  foto**, **Elegir de la galería** y, si el producto ya tiene foto, **Quitar foto**.
- La app reduce la imagen antes de subirla (ancho máximo 1920 px, calidad 85) y avisa
  si todavía pesa más de 5 MB, que es el límite del backend.
- El archivo viaja como `multipart/form-data` en el campo `file`.
- Las fotos son privadas: se descargan con una URL firmada que caduca a los 15 minutos,
  sin mandarle el token de la sesión a Cloudflare. Por eso la app guarda una copia
  local y se sincroniza sola al abrir la pantalla.
- La copia local se valida con el `sha256` que da el servidor: si no coincide, la foto
  se descarta.

El pinning de certificado de la sección 11 aplica solo al backend. Las fotos se
descargan de Cloudflare R2, que usa el almacén de confianza del sistema.

El flujo de sincronización y la caché viven en `pirry-ledger-core` (`features/media`).

### 9.8 Icono de Android

El lanzador usa la misma hamburguesa blanca sobre rojo `#B51F28` de la marca del panel.
Incluye icono adaptativo, variante monocroma para iconos temáticos y recursos para las
cinco densidades de Android. El dibujo vectorial reproduce `Icons.lunch_dining_rounded`.
Para aplicar cambios al icono se debe recompilar e instalar la app; la recarga de Flutter
conserva los recursos nativos instalados.

El script que generó los recursos (`build/generate_launcher_icons.py`) está en la
carpeta `build/`, que Git ignora. Los recursos sí están versionados; el script no.

El agente compiló e instaló el APK de depuración en el Samsung SM-G998U el 27 de
noviembre de 2026 y verificó el nuevo icono en la información de la app de Android y en
el buscador del lanzador. El análisis estático quedó sin incidencias.

### 9.9 Tema visual

`admin_theme.dart` extiende `pirryTheme()` del core. La paleta del admin usa blanco,
negro y rojo, con transiciones que respetan el movimiento reducido.

El acceso usa una marca centrada y una única tarjeta con el formulario y el enlace de
ayuda. Se eliminaron la bienvenida, la descripción y el pie de rol repetitivos. La
tarjeta incorpora sombra suave, esquinas redondeadas y campos oscuros; la marca conserva
su rojo con una sombra discreta. Estos estilos se limitan al login. La vista previa
**Acceso minimalista** está en `login_components.dart` y no necesita una sesión. El
fondo usa negro grafito con un degradado tenue de `#1B1B1E` a `#0D0D0F`. La transición
es amplia y las sombras de la tarjeta y de la marca se mantienen reducidas.

El ajuste a grafito pasó el análisis estático; el agente recompiló, instaló y verificó
visualmente el degradado tenue en el Samsung SM-G998U.

### 9.10 Auditoría

En **Más → Auditoría**, el Administrador puede consultar los cambios registrados
en permisos, documentos y usuarios (RF-AUD-01 a RF-AUD-07). Para filtrar, busca
por nombre o correo al usuario que realizó la acción, selecciona una entidad o
elige las fechas **Desde** y **Hasta**, y pulsa **Consultar**. Los filtros se pueden
combinar y el servidor incluye el último día completo en la zona horaria del
negocio. **Limpiar filtros** vuelve a consultar todo el historial.

Al tocar un registro, el detalle muestra la acción, el usuario que actuó, la
entidad y sus identificadores, la fecha y hora en UTC y los valores anterior y
nuevo. El historial es de solo lectura y la lista se consulta de 50 en 50.

La vista mantiene la marca del shell fija en la parte superior y muestra debajo
el título **Auditoría** con una acción para volver a Inicio. La jerarquía tipográfica
usa los mismos estilos de pantalla, sección y cuerpo que el resto de Admin. Los
filtros se agrupan en una tarjeta con texto de mayor tamaño y acciones compactas:
búsqueda de usuario, entidades como opciones
seleccionables, rango de fechas y acciones **Consultar** y **Limpiar filtros**. El
selector conserva la búsqueda por nombre o correo y la consulta sigue enviando el
identificador del usuario al backend. El buscador abre una hoja inferior con
resultados seleccionables. El estado vacío invita a cambiar la entidad o
ampliar el rango de fechas. Los filtros y la consulta conservan su comportamiento
actual.

Verificación del agente del 1 de diciembre de 2026: `flutter analyze --no-pub`
pasó sin incidencias. Las pruebas Flutter y la revisión en teléfono/tablet,
orientaciones vertical y horizontal y texto ampliado quedan pendientes para Franklin.
La referencia no incluye densidad, escala de texto ni ajuste de movimiento; esas
mediciones también quedan pendientes de la revisión en dispositivo.

## 10. Actualización por gesto y cambios automáticos

Crear o editar categorías y subcategorías vuelve a consultar el catálogo sin salir de la
pantalla. Al gestionar categorías desde el formulario de producto, las opciones se
actualizan al volver y se conservan los datos escritos. Productos, usuarios, sucursales
y permisos recargan sus listados después de que el servidor confirme la operación. Las
acciones sobre facturas, pagos y jornadas también actualizan sus datos y los indicadores
relacionados.

Se puede deslizar hacia abajo para actualizar Inicio, Usuarios, Productos, Categorías,
Sucursales, Facturas y su detalle, Permisos, Deudas y su detalle, Jornadas, Reportes, la
bandeja de notificaciones, la preferencia de correo y la cola de envíos. El gesto
funciona con pocos registros, listados vacíos y errores de carga. Conserva los filtros
y fechas; el indicador espera a que termine la consulta. Las respuestas antiguas de los
listados no reemplazan una consulta más reciente.

Verificación del agente, autorizada por Franklin, el 27 de noviembre de 2026:

- Se reprodujo primero la creación sin actualización mediante una prueba fallida: el
  callback de `setState` devolvía un `Future`. Después pasó con la consulta separada
  del cambio de estado.
- `flutter test --no-pub`: 122 pruebas aprobadas. Incluye 18 pruebas de gesto,
  recuperación de errores, fechas, jornada seleccionada y respuestas tardías.
- Después se amplió la prueba de categorías a teléfono y tablet vertical y horizontal.
  `flutter test test/features/products/categories_refresh_test.dart --no-pub`: 8 pruebas
  aprobadas, con creación, edición de subcategorías, rechazo sin alterar datos, espera
  de la consulta y regreso al formulario.
- `flutter analyze --no-pub`: sin incidencias. `git diff --check`: aprobado.
- El APK actualizado se compiló e instaló con `flutter run` en el Samsung SM-G998U
  contra el backend desplegado. Se revisó el gesto de Productos con la lista vacía y de
  Categorías con el catálogo existente. La creación real de registros en el dispositivo
  queda pendiente; las operaciones de creación se verificaron con respuestas simuladas.
- No se añadieron dependencias ni se modificaron el backend o el core.

## 11. Red, certificado y pinning

La app solo acepta el certificado del backend desplegado. La configuración está en
`android/app/src/main/res/xml/network_security_config.xml`:

- Para el dominio del backend, el tráfico sin cifrar está prohibido y se declara un
  `pin-set` con dos hashes SHA-256 de clave pública: uno primario (clave intermedia) y
  uno de respaldo. Los valores están en el archivo y este README no los repite.
- Solo `10.0.2.2` y `localhost` permiten tráfico sin cifrar, para desarrollo local.

La caducidad del pin-set es 2027-01-01 (sección 14).

### Rotación

Render (Google Trust Services) renueva los certificados cada ~90 días, pero la clave
intermedia cambia con mucha menos frecuencia. Si la conexión falla por
`HandshakeException` tras una renovación:

1. Obtener la nueva cadena con `openssl s_client` contra `<HOST_DEL_BACKEND>`, el host
   del backend sin `https://`.
2. Recalcular el hash SPKI SHA-256 de la clave intermedia.
3. Actualizar `android/app/src/main/res/xml/network_security_config.xml`.
4. Generar un nuevo APK.

### Verificación

- Con el hash correcto: la app se conecta sin error.
- Con un hash incorrecto (prueba): la conexión falla con `HandshakeException`. Cambiar
  un carácter del hash, confirmar el fallo y restaurar el hash correcto.

## 12. Endpoints que consume

Las rutas son relativas al backend (`<URL_DEL_BACKEND>`). Las marcadas como *core* las
llama `pirry-ledger-core`.

**Acceso**

| Operación | Método y ruta |
|---|---|
| Iniciar sesión | `POST /api/auth/login` (core) |
| Consultar la sesión actual | `GET /me` (core) |
| Cerrar sesión | `POST /api/auth/logout` (core) |
| Cambiar contraseña | `POST /api/auth/change-password` (core) |
| Solicitar recuperación | `POST /api/auth/recovery` |
| Restablecer contraseña | `POST /api/auth/reset-password` |
| Reenviar activación | `POST /api/auth/resend-activation` |

**Usuarios y sucursales**

| Operación | Método y ruta |
|---|---|
| Listar usuarios | `GET /api/admin/users` |
| Crear usuario | `POST /api/admin/users` |
| Cambiar rol | `POST /api/admin/users/{id}/role` |
| Desactivar / reactivar | `POST /api/admin/users/{id}/deactivate` · `/reactivate` |
| Forzar restablecimiento | `POST /api/admin/users/{id}/force-reset` |
| Desbloquear | `POST /api/admin/users/{id}/unlock` |
| Asignar sucursal | `POST /api/admin/users/{id}/branch` |
| Listar sucursales | `GET /api/admin/branches` |
| Crear / editar sucursal | `POST /api/admin/branches` · `PUT /api/admin/branches/{id}` |

**Productos y fotos**

| Operación | Método y ruta |
|---|---|
| Listar categorías y productos | `GET /api/billing/categories` · `GET /api/billing/products` |
| Crear / editar categoría | `POST /api/admin/categories` · `PUT /api/admin/categories/{id}` |
| Crear / editar subcategoría | `POST /api/admin/categories/{categoryId}/subcategories` · `PUT .../subcategories/{id}` |
| Crear / editar producto | `POST /api/admin/products` · `PUT /api/admin/products/{id}` |
| Activar / desactivar producto | `POST /api/admin/products/{id}/active` |
| Subir o reemplazar / quitar foto | `PUT` y `DELETE /api/admin/products/{id}/image` (core) |
| Sincronizar fotos | `POST /api/billing/product-images/sync` (core) |

**Facturas y deudas**

| Operación | Método y ruta |
|---|---|
| Listar facturas | `GET /api/billing/invoices` |
| Detalle de factura | `GET /api/billing/invoices/{id}` |
| Ediciones de factura | `GET /api/billing/invoices/{id}/edits` |
| Confirmar / rechazar transferencia | `POST /api/billing/invoices/{id}/transfers/confirm` · `/transfers/reject` |
| Registrar abono | `POST /api/billing/invoices/{id}/payments` |
| Listar deudas | `GET /api/billing/debts` (con `branchId` opcional) |
| Resumen de deuda | `GET /api/billing/debts/{id}` |
| Historial de pagos | `GET /api/admin/debts/{id}/payments` |
| Confirmar / rechazar abono | `POST /api/admin/debts/{id}/payments/{paymentId}/confirm` · `/reject` |

**Jornadas**

| Operación | Método y ruta |
|---|---|
| Jornada actual | `GET /api/billing/branches/{branchId}/business-days/current` |
| Cerrar jornada | `POST /api/billing/branches/{branchId}/business-days/{id}/close` |
| Reabrir jornada | `POST /api/billing/branches/{branchId}/business-days/{id}/reopen` |

**Reportes**

| Operación | Método y ruta |
|---|---|
| Ventas en curso | `GET /api/reports/business/open-sales` |
| Ventas por período | `GET /api/reports/business/sales` |
| Los diez reportes | `GET /api/reports/{ruta}`, con las rutas de la sección 9.1 |

**Permisos**

| Operación | Método y ruta |
|---|---|
| Solicitudes pendientes | `GET /api/permissions/requests/pending` |
| Mis solicitudes | `GET /api/permissions/requests/mine` |
| Crear solicitud | `POST /api/permissions/requests` |
| Aprobar | `POST /api/permissions/requests/{id}/approve` |
| Rechazar | `POST /api/permissions/requests/{id}/reject` |

**Notificaciones**

| Operación | Método y ruta |
|---|---|
| Bandeja personal | `GET /api/notifications` |
| Marcar un aviso | `POST /api/notifications/{id}/read` |
| Marcar todos | `POST /api/notifications/read-all` |
| Consultar preferencia | `GET /api/notifications/email-preference` |
| Guardar preferencia | `PUT /api/notifications/email-preference` |
| Cola de envíos | `GET /api/notifications/email-queue` |

**Auditoría**

| Operación | Método y ruta |
|---|---|
| Consultar historial administrativo | `GET /api/audit` |

## 13. Pruebas automatizadas

```powershell
flutter test
flutter test test/features/auth/access_flow_test.dart --no-pub
flutter test test/features/audit/audit_test.dart test/shared/widgets/admin_more_menu_test.dart --no-pub
```

Las pruebas no usan red ni backend: los repositorios y el cliente HTTP se sustituyen
por dobles de prueba. Los datos de ejemplo usan correos `example.com` e identificadores
ficticios. Los nombres de las pruebas están en español.

| Carpeta o archivo | Qué cubre |
|---|---|
| `test/features/auth/` | Acceso, activación y recuperación (`access_flow_test.dart`); cierre de sesión y redirección (`logout_redirect_test.dart`). |
| `test/session_restore_test.dart` | Restauración de la sesión al abrir la app. |
| `test/features/invoices/` | Repositorio de facturas, metadatos, detalle y revisión, diálogo de acciones y anulación desde Permisos. |
| `test/features/operations/` | Jornadas y deudas: contratos, pantallas, bloqueos de cierre (`closing_blockers_test.dart`), filtros al navegar a Facturas y cambio móvil/rail en 839/840 dp. |
| `test/features/notifications/` | Repositorio y pantalla de notificaciones y cola de envíos. |
| `test/features/reports/` | Repositorios de reportes y ventas, y pantalla de reportes. |
| `test/features/audit/` | Contrato de consulta y acceso, detalle y paginación. |
| `test/features/products/categories_refresh_test.dart` | Creación y edición de categorías con actualización del catálogo. |
| `test/features/refresh_sections_test.dart` | Gesto para actualizar por sección. |
| `test/shared/widgets/` | Menú Más (`admin_more_menu_test.dart`), ventas semanales en Inicio (`home_weekly_sales_test.dart`) y navegación del shell (cabecera, campana, targets y texto al 200 %). |

La cobertura de teléfono y tablet vertical y horizontal se describe en cada módulo de
la sección 9.

## 14. Límites conocidos y pendientes

1. **Firma de release.** `android/app/build.gradle.kts` firma `release` con la llave de
   depuración; el propio archivo lo marca como pendiente. Antes de distribuir la app
   fuera de pruebas hay que configurar una firma propia, sin subir la llave ni sus
   contraseñas al repositorio.
2. **Caducidad del pin-set: 2027-01-01.** Android deja de aplicar el pinning a partir de
   la fecha de `expiration`. Hay que renovar el pin-set antes de esa fecha (sección 11).
3. **Dominio del backend en el repositorio.** `network_security_config.xml` contiene el
   dominio del backend porque el pinning se declara por dominio. Quitarlo del repositorio
   requiere decidir cómo se genera ese archivo al compilar. Esa decisión no está tomada.
4. **Verificación en dispositivo pendiente:**
   - el cierre de jornada con facturas reales;
   - los abonos y la confirmación o rechazo de transferencias con datos reales;
   - las ediciones y pagos reales en el detalle de factura;
   - la creación real de usuarios, productos y sucursales, porque hasta ahora se
     verificó con respuestas simuladas;
   - el envío real del correo de recuperación y el cambio real de contraseña, con una
     cuenta de prueba.
5. **Cambio de contraseña y sesión.** Según el backend, cambiar la contraseña invalida
   la sesión abierta. El core no borra el token al cambiarla. Falta verificarlo en
   dispositivo y decidir si la app debe avisar o cerrar la sesión de inmediato (ver el
   README de `pirry-ledger-core`, sección 11).
6. **Script del icono sin versionar.** Los recursos del icono sí están en el repositorio;
   el script `build/generate_launcher_icons.py` que los generó no, porque `build/` está
   ignorada.
7. **Ruta `/blocked` sin flujo.** `app.dart` registra la ruta y `BlockedScreen`, pero
   ningún flujo la abre: un usuario `Standard` que inicia sesión recibe el mensaje de
   `login_screen.dart` y su sesión se cierra. Decidir si esa pantalla debe usarse queda
   pendiente.

## 15. Historial de verificación del README

- **29 de noviembre de 2026 (agente, autorizado por Franklin).** Se quitaron del README
  la URL del backend y los valores de pinning, y se amplió la documentación del proyecto.
  Se ejecutó `flutter analyze --no-pub`: `No issues found! (ran in 32.9s)`. No se
  ejecutaron pruebas de Flutter ni compilaciones en esta actualización; esas comprobaciones
  siguen el flujo de la sección 5. El cambio no modifica código ni configuración. El
  dominio y los pins siguen en `network_security_config.xml` (sección 14).
- **1 de diciembre de 2026 (agente).** Se consolidó en `lib/shared/widgets/shell/` la
  cabecera, la navegación móvil, el rail y Más. Las pantallas envían título y acciones al
  shell; las rutas, sus parámetros y el navegador `ShellRoute` existente se mantienen.
  `flutter analyze --no-pub` terminó con `No issues found!`. Pasaron 79 pruebas focalizadas:
  navegación a Facturas desde Jornadas con sus filtros, detalle y Atrás, ancho de 839/840 dp,
  texto al 200 %, teclado, campana, perfil/cierre de sesión, Más y pantallas afectadas.
  Franklin ejecuta las pruebas completas y las verificaciones en dispositivo tras integrar
  el PR; esa evidencia sigue pendiente.
- **1 de diciembre de 2026 (agente).** Se rediseñó Más opciones con filas neutras
  y un botón fijo para regresar a Inicio. `flutter analyze --no-pub` terminó con
  `No issues found! (ran in 7.8s)`. Franklin tiene pendiente ejecutar la prueba
  del menú y comprobar en tablet vertical y horizontal el acceso a las seis
  secciones, el cierre con Atrás y el regreso a Inicio. Desde 840 dp, los accesos
  están disponibles en el rail y el modal se puede revisar en la vista previa.
- **1 de diciembre de 2026 (agente).** Se actualizó la vista de Jornadas con
  cabecera de marca, selector de sucursal en cápsula, estado y fecha destacados,
  metadatos de apertura/cierre y presentación de la copia financiera. Se
  conservaron la consulta automática al seleccionar sucursal y las operaciones
  confirmadas por el servidor. Después se añadió la hoja inferior de reapertura con
  el estilo de Nueva categoría. `flutter analyze --no-pub` terminó con
  `No issues found!`. Se añadieron pruebas para el estado sin sucursal, el cierre
  guardado, el estilo y la cancelación de la reapertura, y tamaños de teléfono/tablet
  con texto al 100 % y 200 %; Franklin tiene pendiente ejecutarlas. Las vistas previas
  están declaradas, pero su inspección interactiva y la revisión en dispositivo/tablet
  quedan pendientes. Las capturas de referencia no indican densidad ni escala de texto;
  no se infirieron medidas dp a partir de ellas.
