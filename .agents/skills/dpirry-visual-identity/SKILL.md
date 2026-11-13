---
name: dpirry-visual-identity
description: Identidad visual y reglas de UI/UX para la app ERP de D' Pirry Hamberguer (admin, reportes y facturación) en Flutter para Android. Úsala cuando se pida estilizar, rediseñar o mejorar pantallas, temas, componentes o la experiencia visual. Solo visual.
---

# D' Pirry – Identidad visual (solo UI/UX)

## Alcance
- SOLO estilo, layout, tipografía, color, espaciado, animaciones y UX visual.
- NO modificar lógica de negocio, estado, modelos, rutas, llamadas a la API ni la base de datos.
- Si un cambio visual requiere tocar lógica, detente y pregunta.

## Paleta (derivada del logo, ajustar si hay hex oficiales)
- Negro base: #0A0A0A (fondos)
- Superficie oscura: #161616 (tarjetas, paneles)
- Rojo marca: #D91E18 (acciones primarias, énfasis)
- Amarillo/dorado: #FFC20E (acentos, resaltados, totales)
- Blanco: #FFFFFF (texto sobre oscuro)
- Definir todo en un solo ThemeData (Material 3) con ColorScheme propio. Prohibido usar colores sueltos en los widgets.
- Estados: verde éxito, ámbar alerta, rojo error. Para no confundir el error con el rojo de marca, el error siempre lleva icono y texto.

## Tipografía
- Títulos: fuente condensada y gruesa (Bebas Neue u Oswald), como el logo.
- Cuerpo y tablas: Inter o Poppins.
- Cifras de dinero y reportes: FontFeature.tabularFigures() para alinear columnas.

## Reglas para un ERP de comida rápida
- Facturación: botones grandes (mín. 48dp), acción principal siempre visible, total en amarillo y tamaño grande, cambios y descuentos claros.
- Reportes: jerarquía clara (KPI arriba, detalle abajo), gráficas simples con la paleta de marca, filtros fáciles de alcanzar con el pulgar.
- Listas y tablas: filas con buen espaciado, texto nunca menor a 14sp, estados vacío, de carga (skeleton) y de error diseñados.
- Contraste mínimo WCAG AA. No transmitir información solo con color.
- Animaciones sutiles (150-300 ms), nada que retrase la operación de caja.

## Proceso
1. Revisar el tema actual y centralizar colores y tipografías antes de tocar pantallas.
2. Trabajar una pantalla a la vez y mostrar el cambio.
3. Reutilizar componentes (botones, tarjetas, inputs) en vez de duplicar estilos.
4. Ejecutar flutter analyze al final y confirmar que no se rompió nada.

## Dependencias permitidas (UI)
- Permitidas: google_fonts, fl_chart, skeletonizer, flutter_animate, intl, flutter_svg.
- No agregar otras dependencias sin preguntarme primero y explicar por qué.
- Cualquier dependencia nueva se agrega con flutter pub add y se verifica con flutter analyze.