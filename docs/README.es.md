# Omarchy Desk

Escritorio flotante para Omarchy con barra de tareas inferior, ajuste de ventanas y atajos familiares.

[English](../README.md) · [Pruebas](testing.md) · [Licencia MIT](../LICENSE)

![Menú en español y guía para ajustar una ventana a la mitad derecha](escritorio.png)

*La captura de prueba muestra el menú y la guía a la vez. En el escritorio se abren con gestos distintos.*

**Versión preliminar 0.1.0.** Compilada en ARM64 con Omarchy 4.6.3, Hyprland 0.57.2 y Quickshell 0.3.2. El módulo nativo se ejecuta dentro del compositor. Conviene probarlo en una sesión de prueba antes de usarlo a diario. El arrastre de pestañas y el orden de las ventanas se probaron en una sesión virtual de Hyprland al 150 % de escala. Queda por verificar la vista previa en vivo y el uso de varios monitores.

## Desplazamiento global opcional para OLED

Puedes usarlo por separado con Python 3, la configuración Lua de Omarchy, Hyprland 0.57.2 y OpenGL ES 3.2. Viene desactivado. Desde la carpeta del proyecto, ejecuta `./desk pixel-shift on` para instalarlo o actualizarlo, `./desk pixel-shift status` para comprobar los archivos y el shader de la sesión, o `./desk pixel-shift off` para retirarlo. Para quitar también el escritorio, ejecuta después `./desk uninstall`.

Cada cuatro minutos se desplaza la imagen completa en todas las pantallas, con la barra y el cursor incluidos. El ciclo recorre nueve posiciones en 36 minutos. Cada eje se desvía como máximo un píxel físico del centro. Se recorta una fila o columna en un extremo y queda una línea negra en el opuesto. Se conservan las muestras originales sin interpolar. Las coordenadas de la pantalla táctil se mantienen fijas. La barra conserva su atenuación y suspende el desplazamiento propio mientras esté presente la importación global.

Desk respeta los shaders de pantalla que ya estén configurados y detiene el ciclo si otro ocupa su lugar. Hyprland integra el cursor en la imagen, desactiva la salida directa y redibuja el monitor completo cuando cambia el contenido. Esto puede aumentar el consumo, sobre todo con juegos y vídeo. El efecto reparte el desgaste de los detalles finos y apenas afecta al interior de zonas uniformes grandes. Mantén activo el apagado por inactividad.

El comando añade una importación identificada en `~/.config/hypr/hyprland.lua`, instala `~/.config/hypr/desk-oled.lua` y nueve shaders en `~/.local/share/omarchy-desk/pixel-shift/`. Guarda la configuración original y el registro en `~/.local/state/omarchy-desk/pixel-shift.json`. Si una restauración de Omarchy elimina la importación, vuelve a ejecutar `./desk pixel-shift on`. La consulta del estado en vivo requiere acceso a la sesión de Hyprland.

## Instalación

Desde la carpeta del proyecto, con tu cuenta habitual y sin sudo, revisa los cambios antes de instalarlos.

~~~sh
./desk plan
./desk install
./desk doctor
~~~

Necesitas Omarchy con la configuración Lua y las rutas XDG estándar, Python 3.10 o posterior, Bash, jq, pkg-config, GCC con C++23, las cabeceras de tu versión de Hyprland, PangoCairo, Lua con luac y las herramientas de la barra de Omarchy. El menú usa xdg-open y, si está disponible, xdg-user-dir.

Si ya tienes una barra de tareas personalizada, usa su identificador de la sección izquierda de `shell.json` al instalar por primera vez.

~~~sh
./desk plan --replace-widget ejemplo.tareas
./desk install --replace-widget ejemplo.tareas
~~~

Guarda tu trabajo. La barra puede reaccionar al cambiar sus archivos. Cierra la sesión y vuelve a entrar para cargar todos los componentes. El instalador conserva la configuración anterior y deja intactos los archivos de `/usr/share`.

## Pestañas de terminal

Pulsa **Super + Intro** o **Mayús + clic en el icono de la terminal** para abrir una sesión. La primera ventana se centra sobre el panel salvo que tenga una posición guardada. Las siguientes sesiones se añaden al final de la última ventana que usaste de esa aplicación, aunque esté minimizada o en otro escritorio.

La barra de tareas muestra **un botón por ventana de terminal**. Dos pestañas comparten un botón hasta que las separas. Si vuelves a unirlas, queda un solo botón. Los procesos siguen en marcha durante todo el cambio.

| Acción | Gesto |
| --- | --- |
| Seleccionar o reordenar | Haz clic en una pestaña o arrástrala en horizontal. Usa la rueda sobre la barra para acceder a las demás. |
| Separar | Lleva el puntero más de **20 píxeles lógicos** fuera de cualquier borde de la barra de pestañas. Puedes tirar hacia abajo sobre el contenido de la terminal. El puntero se queda donde agarraste la pestaña. |
| Volver a unir | Suelta la ventana separada sobre la barra de pestañas de la otra ventana. |
| Abrir o cerrar | **+** abre la terminal predeterminada. Cada **×** cierra su pestaña. La del extremo derecho solo cierra la sesión activa. |
| Mover o maximizar | Arrastra el espacio libre de la barra para mover la ventana. Haz doble clic en ese espacio para maximizarla o restaurarla. |

Desk usa los grupos de Hyprland para las terminales flotantes como Foot. Respeta las ventanas fijadas, los grupos bloqueados y las aplicaciones de terminal con identificador propio. Con esta opción, Hyprland muestra los títulos y limita la unión por arrastre a la barra de los grupos de todo el escritorio. Si el fondo degradado de los grupos de Hyprland tiene esquinas cuadradas, Desk redondea sus extremos. Este ajuste también se aplica al fondo de otros grupos. Si ya tenías desactivada esa unión, seguirá desactivada. Puedes deshabilitar la función con `terminalTabs = false` en `~/.config/hypr/desk/options.lua`. Al recargar, las ventanas existentes siguen separadas.

## Uso

- La barra fija el explorador, el navegador predeterminado y la terminal. Haz clic para activar, minimizar o recuperar cada ventana en el escritorio actual. El botón central la cierra. Al pasar el ratón aparece una vista previa o el icono si está minimizada o la captura no está disponible.
- Arrastra a un lateral para ocupar media pantalla, a una esquina para ocupar un cuarto o al borde superior para maximizar. Suelta lejos del borde para recuperar el tamaño anterior de una ventana ajustada.
- Abre el menú con clic derecho sobre el fondo. El doble clic abre el selector de fondos.
- Si una terminal tapa parte del navegador maximizado, haz clic en la parte visible del navegador para traerlo al frente. Las ventanas fijadas y los vídeos en modo imagen en imagen conservan su comportamiento. Las ventanas flotantes mantienen la maximización al abrir otra ventana. Desk recuerda la posición y tamaño de la ventana principal por aplicación. Los diálogos modales y las ventanas con reglas flotantes propias conservan su comportamiento.
- El modo flotante pasa a ser el predeterminado. Se respetan los escritorios con un diseño explícito.

| Atajo | Acción |
| --- | --- |
| Super + ← o → | Ajustar a la izquierda o derecha |
| Super + ↑ | Maximizar |
| Super + ↓ | Restaurar si está maximizada o minimizar si está libre |
| Super + ↑ o ↓ desde una mitad | Ocupar el cuarto superior o inferior |
| Super + ↑ o ↓ desde un cuarto | Recuperar el tamaño anterior |
| Super + E | Abrir archivos |
| Super + R | Abrir el lanzador |
| Alt + F4 | Cerrar la ventana activa |

## Personalización y mantenimiento

Edita `~/.config/hypr/desk/options.lua` para cambiar los atajos, la memoria de ventanas, el foco por clic o los bordes. El panel táctil y las teclas de volumen son opcionales. Para usar F7 y F8 en un teclado concreto, asigna a `volumeDevice` el nombre que muestra `hyprctl devices`. Si ya funcionan, deja ese valor sin definir.

Puedes desactivar por separado las vistas previas y el menú editando la entrada de la barra en `~/.config/omarchy/shell.json`.

~~~json
{ "id": "desk.taskbar", "previews": false, "desktopMenu": false }
~~~

Con el desplazamiento global desactivado, Desk en Omarchy 4.6 atenúa el contenido de la barra horizontal al 78 % de opacidad y recupera la opacidad normal al pasar el puntero. Cada cuatro minutos desplaza el contenido hasta dos píxeles lógicos en horizontal y uno en vertical. El fondo y el espacio reservado permanecen fijos. Si el puntero está sobre la barra se omite ese movimiento. Si Desk no reconoce el contenedor común, el efecto se limita a la lista de tareas.

Para desactivarlo, añade `"oledCare": false` a la entrada existente. Desk conserva los tiempos de salvapantallas y bloqueo. Estas medidas no eliminan el riesgo de desgaste del panel OLED.

Tras actualizar la copia del proyecto, ejecuta `./desk update`. Al actualizar Omarchy, un hook vuelve a compilar el módulo localmente, verifica la configuración e intenta recuperar archivos ausentes o restablecidos de fábrica. Si cambia la interfaz de Hyprland o el código de Omarchy, puede ser necesario adaptar Desk. Sin un módulo nativo compatible quedan desactivados el ajuste a los bordes, las pestañas de terminal y la corrección del orden de las ventanas. Consulta `~/.local/state/omarchy-desk/post-update.log` y ejecuta `./desk doctor`. Si tienes otro hook que comprueba el identificador de una barra anterior, puede avisarte del cambio.

Para desinstalar, recupera antes las ventanas minimizadas, ejecuta `./desk uninstall` y vuelve a iniciar sesión. Se conservan las ediciones ajenas a Desk cuando se pueden combinar y los archivos propios que hayas modificado. Si ya no tienes la carpeta del proyecto, puedes ejecutar `~/.local/share/omarchy-desk/src/desk uninstall`.

Las copias de configuración y el historial de hasta 256 aplicaciones permanecen en `~/.local/state/omarchy-desk`. Mantén esa carpeta privada. La barra no guarda títulos ni capturas en disco. El proyecto tampoco modifica perfiles del navegador.
