# Omarchy Desk

**La forma de trabajar que conoces de Windows, con la libertad de Linux.**

[English](../README.md) · [Todas las funciones](features.es.md) · [Compatibilidad de apps](apps.md) · [Agentes](../AGENTS.md) · [Versiones](https://github.com/tebiondl/omarchy-desk/releases)

Ajusta una ventana arrastrándola a un borde, minimízala desde la barra de tareas o abre otra carpeta en una pestaña. Conserva el mosaico en los escritorios donde lo uses. Si solo te interesa la bandeja, puedes instalarla por separado.

![Pestañas de terminal y bandeja en una sesión aislada](images/desktop.png)

*Demostración en Hyprland con iconos de prueba. Proyecto comunitario independiente de Omarchy.*

**0.2.0-beta.2** · Probada en ARM64 con Omarchy 4.6.3, Hyprland 0.57.2, Quickshell 0.3.2 y Folio 0.8.7. Algunas funciones ejecutan C++ dentro de Hyprland. Guarda el trabajo y prueba primero en una sesión aparte. Faltan pruebas con otras arquitecturas, varios monitores y miniaturas en vivo.

## Empezar

Usa tu cuenta de escritorio, la configuración Lua de Omarchy y las rutas XDG estándar. Necesitas Git y Python 3.10 o posterior. El perfil Windows también necesita Bash, jq, patch, GCC con C++23, pkg-config, cabeceras de tu versión de Hyprland, Lua con luac, PangoCairo, Quickshell y las herramientas de plugins de Omarchy. El instalador trabaja con la copia local y no usa sudo.

```sh
git clone --branch v0.2.0-beta.2 https://github.com/tebiondl/omarchy-desk.git
cd omarchy-desk
./desk setup
```

El asistente muestra tu selección actual o empieza vacío. Introduce el número de una función para activarla, configurarla o desactivarla. Pulsa Intro para revisar los cambios. **Si ya utilizas Desk**, lee el apartado de actualización antes de aplicarlos.

### Instalar un perfil

```sh
./desk plan --profile windows
./desk install --profile windows
./desk doctor
```

Cierra sesión y vuelve a entrar si has cambiado componentes nativos. Comprueba de nuevo `./desk doctor`. La barra puede reaccionar al guardar los archivos.

| Perfil | Selección inicial |
| --- | --- |
| `windows` | Ventanas flotantes, foco por clic, maximización, memoria, ajuste, guías, atajos, barra inferior, dock oculto, menú y bandeja |
| `minimal` | Ninguna función activa |
| `classic` | Valores históricos, con pestañas de terminal y Folio, etiquetas de Bambu y cuidado OLED de la barra. Mantiene la bandeja original. Es la opción de `./desk install` sin argumentos en una instalación nueva |

Los perfiles se aplican una sola vez. Las actualizaciones conservan tu selección y las novedades quedan desactivadas.

### Pedírselo a un agente

> Lee AGENTS.md. Conserva mis escritorios y atajos. Quiero solo las aplicaciones en segundo plano, con sus opciones a la derecha. Comprueba los cambios, aplica esa selección y verifica el resultado.

También puedes hacerlo directamente.

```sh
./desk plan --enable tray.apps --set tray.apps.menuSide=right
./desk apply --enable tray.apps --set tray.apps.menuSide=right
```

La bandeja muestra las aplicaciones con icono activo y visible. Haz clic derecho en la flecha para abrir sus ajustes. Si no cabe el menú lateral, Desk intenta el otro lado y después sustituye la lista.

Si Proton VPN u otra aplicación pierde su icono al reiniciar la barra, ejecuta `./desk set tray.apps.recoverIcons true` con la bandeja activada. Esta [comprobación al inicio](../tray/README.md) requiere `python-dbus`. Usa `false` para desactivarla.

| Izquierda | Derecha | Sustituir |
| --- | --- | --- |
| ![Izquierda](images/left.png) | ![Derecha](images/right.png) | ![Sustituir](images/replace.png) |

```sh
./desk set tray.apps.menuMode replace
./desk disable tray.apps
```

## Pestañas para cualquier aplicación compatible

![Pestañas de carpetas](images/folders.png)

```sh
./desk enable apps.terminal.tabs
./desk enable apps.folio.tabs
./desk tabs list
./desk tabs add org.example.Editor --launcher org.example.Editor
```

Sustituye la clase del ejemplo por una de `tabs list` respetando mayúsculas. El lanzador opcional es el identificador de escritorio para el botón **+**. Abre dos ventanas flotantes independientes de la misma clase. Si la aplicación reutiliza su ventana, usa su acción de ventana nueva.

Arrastra una pestaña en horizontal para reordenarla o más de 20 píxeles lógicos fuera de la barra para separarla. Suéltala sobre otra barra de su misma clase para unirlas. Cada grupo tiene un botón de tareas. Para retirarla usa `./desk tabs remove org.example.Editor`.

**Compatibilidad de aplicaciones** · Folio admite pestañas y abrir una terminal desde la ruta. ChatGPT permite ocultar el título adicional y gestionar sus botones. Bambu Studio separa controles, etiquetas y escala. Los navegadores pueden recibir enlaces directamente. [Fichas, límites y variantes](apps.md).

Ejecuta `./desk apply --enable apps.folio.newText --set apps.folio.newText.background=true` y vuelve a abrir Folio. Haz clic derecho sobre una carpeta o en un espacio vacío dentro de ella y elige **Crear documento de texto (.txt)**.

Si ocultas la barra de título adicional de Steam, los [controles de Steam](apps.md#steam) permiten arrastrar desde el hueco central superior, maximizar con doble clic y usar los tres botones de la esquina.

## Recordar el tamaño de las ventanas

En un escritorio flotante, arrastra el borde exterior o una esquina de una ventana sin maximizar. También puedes mantener **Super** y arrastrar con el botón derecho desde el interior. Con este ajuste, cada aplicación recuerda el último tamaño manual y si se cerró maximizada.

```sh
./desk apply --enable windows.resize --enable windows.memory --set windows.memory.manualSize=true --set windows.memory.position=false --set windows.memory.maximized=true --set windows.memory.size=true
```

Si la ventana principal se abre maximizada, restáurala para recuperar su tamaño. Con `./desk set windows.memory.manualSize false` vuelves a guardar el tamaño al cerrar. [Detalles y excepciones](desktop.md#windows)

## Uso y personalización

| Acción | Perfil Windows |
| --- | --- |
| Mitades, cuartos o maximizar | Arrastra a un lateral, una esquina o arriba |
| Ajustar con teclado | Super + ← / → y después ↑ / ↓ para un cuarto |
| Maximizar, restaurar o minimizar | Super + ↑ / ↓ |
| Archivos, lanzador y cerrar | Super + E, Super + R y Alt + F4 |
| Recuperar una ventana | Pulsa su botón en la barra |
| Menú y selector de fondos | Clic derecho y doble clic sobre el escritorio |

`./desk list` muestra los interruptores y `./desk describe taskbar` sus opciones. Por ejemplo, `./desk set taskbar.previews false` desactiva las miniaturas. Cambiar un ajuste de una función apagada guarda la preferencia. Para usarla, actívala con `./desk enable`. Puedes editar `~/.config/omarchy-desk/config.json` y revisar con `./desk plan` antes de ejecutar `./desk apply`.

## Actualización, migración y desinstalación

Cambia a la etiqueta de la versión elegida en Git. Ejecuta `./desk plan` y después `./desk update`. Para importar una instalación gestionada 0.1, revisa el plan y usa `./desk migrate`. Se importan valores Lua simples sin ejecutar código personal. Las instalaciones manuales, lanzadores independientes y bandejas personalizadas requieren revisión y no se adoptan automáticamente.

`./desk rollback` revierte la última operación gestionada si los archivos no han cambiado después. Recupera las ventanas minimizadas antes de ejecutar `./desk uninstall` y vuelve a iniciar sesión. Se conservan tus preferencias, los extras independientes y las copias privadas en `~/.local/state/omarchy-desk`. Si has perdido el repositorio, usa `~/.local/share/omarchy-desk/src/desk uninstall`.

[Configuración](configuration.md) · [Recuperación](recovery.md) · [Pruebas](testing.md) · [Contribuir](../CONTRIBUTING.md) · [Licencia MIT](../LICENSE)
