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

## Cambiar entre ventanas

Haz clic en cualquier zona visible de una ventana flotante para traerla al frente. Al abrir una ventana maximizada o alternar entre dos maximizadas, la ventana aparece a tamaño completo. Si restauras la de delante, las ventanas pequeñas que había entre ambas reaparecen en el mismo orden. Al minimizar, el foco pasa a la siguiente ventana disponible. Las pestañas de terminal y Folio comparten el estado de maximización.

Hyprland solo asigna el estado nativo de maximización a una ventana por escritorio. Desk mantiene las demás maximizadas al tamaño del área de trabajo mientras están cubiertas y recupera el estado nativo al activarlas. Las herramientas que leen ese indicador pueden mostrar las ventanas del fondo como normales. El ajuste manual de tamaño, el anclaje a los bordes, la pantalla completa y las ventanas fijadas conservan su propio comportamiento.

## Pestañas de carpetas en Folio

Pulsa **Super + E**, haz **Mayús + clic en Archivos** en la barra de tareas o pulsa **+** en Folio. Cada ventana nueva de Folio se añade como pestaña al final de la última ventana de Archivos que usaste. Al entrar en una carpeta dentro de Folio, se actualiza la pestaña actual. Cada ventana ocupa un solo botón en la barra de tareas.

Arrastra una pestaña en horizontal para reordenarla. Para separarla, sácala más de **20 píxeles lógicos** de la barra. Para volver a unirla, suéltala en la barra de pestañas de otra ventana de Folio. Arrastra el espacio vacío para mover la ventana entera. Cada **×** cierra solo su pestaña. Las vistas previas, los diálogos de abrir o guardar y las terminales se mantienen separados.

Puedes desactivar las pestañas de carpetas con `fileTabs = false` en `~/.config/hypr/desk/options.lua` sin afectar a la terminal.

## Pestañas de terminal

Pulsa **Super + Intro** o **Mayús + clic en el icono de la terminal** para abrir una sesión. La primera ventana se centra sobre el panel salvo que tenga una posición guardada. Las siguientes sesiones se añaden al final de la última ventana que usaste de esa aplicación, aunque esté minimizada o en otro escritorio.

La barra de tareas muestra **un botón por ventana de terminal**. Dos pestañas comparten un botón hasta que las separas. Si vuelves a unirlas, queda un solo botón. Los procesos siguen en marcha durante todo el cambio.

| Acción | Gesto |
| --- | --- |
| Seleccionar o reordenar | Haz clic en una pestaña o arrástrala en horizontal. Usa la rueda sobre la barra para acceder a las demás. |
| Separar | Lleva el puntero más de **20 píxeles lógicos** fuera de cualquier borde de la barra de pestañas. Puedes tirar hacia abajo sobre el contenido de la terminal. El puntero se queda donde agarraste la pestaña. |
| Volver a unir | Agarra la propia pestaña y suéltala sobre la barra de pestañas de otra ventana de la misma aplicación de terminal. |
| Abrir o cerrar | **+** abre la terminal predeterminada. Cada **×** cierra su pestaña. La del extremo derecho solo cierra la sesión activa. |
| Mover o maximizar | Arrastra el espacio libre para mover toda la ventana. Seguirá separada aunque la sueltes sobre otra barra de pestañas. Haz doble clic en el espacio libre para maximizar o restaurar. |

Desk usa los grupos de Hyprland para las terminales flotantes como Foot. Respeta las ventanas fijadas, los grupos bloqueados y las aplicaciones de terminal con identificador propio. Las ventanas de otras aplicaciones no pueden unirse a la terminal al arrastrarlas. Los demás grupos conservan los ajustes de arrastre de Hyprland. Si el fondo degradado de los grupos de Hyprland tiene esquinas cuadradas, Desk redondea sus extremos. Este ajuste también se aplica al fondo de otros grupos. Si ya tenías desactivada esa unión, seguirá desactivada. Puedes deshabilitar la función con `terminalTabs = false` en `~/.config/hypr/desk/options.lua`. Al recargar, las ventanas existentes siguen separadas.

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

## Ajustes opcionales por aplicación

Ejecuta `./desk apps` desde la carpeta del proyecto para consultar los ajustes. Activa solo los que quieras. Puedes sustituir `on` o `auto` por `off` para deshacer cada cambio. La instalación normal conserva tus preferencias y las aplicaciones que ya usas.

| Comando | Efecto |
| --- | --- |
| `./desk apps chatgpt on` | Oculta la barra duplicada y habilita los botones de ChatGPT para Linux. |
| `./desk apps bambu on` | Usa los botones y el área de arrastre de Bambu Studio. |
| `./desk apps bambu-scale auto` | Ajusta el texto y los controles del Flatpak al abrirlo desde el escritorio. |
| `./desk apps bambu-scale 1.30` | Fija un factor de escala entre 1.00 y 2.00. |
| `./desk apps browser on` | Permite que el navegador elegido gestione directamente los enlaces HTTP y HTTPS. |

**Zen y otros navegadores.** La barra sigue al navegador predeterminado. Para elegir Zen puedes ejecutar `omarchy default browser zen`, que puede instalarlo si falta. Si el navegador sigue pidiendo que lo establezcas como predeterminado, activa `browser`. Desk retira solo las redirecciones de Omarchy en `~/.config/hyprland-mimeapps.list`. Los enlaces externos dejan de usar la función de Omarchy que enfoca la ventana existente. El valor `external/default` indica que Desk no gestiona esa preferencia y no ha detectado la redirección. La cuenta y la sincronización de espacios se configuran dentro de Zen.

**Escala de Bambu Studio.** Cierra la aplicación y vuelve a abrirla desde el menú. El modo automático consulta el área útil, la orientación y la escala de XWayland del monitor activo en cada inicio. En una pantalla de 1920 × 1200 al 150 % con 40 píxeles lógicos reservados, eligió 1.30. En Bambu Studio 2.9.2.65 el mínimo fue de 1216 × 784 píxeles. La distribución interna y los iconos de tamaño fijo dependen de Bambu. Para recalcular la escala al cambiar de monitor, vuelve a abrir la aplicación. Si Hyprland no responde, se usa 1.00.

El ajuste instala un lanzador de usuario en `~/.local/share/applications/` y un programa auxiliar en `~/.local/share/omarchy-desk/apps/`. Respeta los lanzadores personalizados y las preferencias de Flatpak. Si usas `flatpak run` directamente, se aplican los valores de Flatpak. Para desactivar la corrección de etiquetas emergentes de Bambu, añade `bambuTooltips = false,` en `~/.config/hypr/desk/options.lua`.

Estas preferencias se conservan al actualizar o desinstalar Desk. Para retirarlas, usa `off` en cada ajuste antes de borrar la carpeta del proyecto. Los registros de escala y enlaces quedan en `~/.local/state/omarchy-desk/`. Si cambias de versión del Flatpak, puedes regenerar el lanzador repitiendo el comando de escala.

## Barra de título por aplicación

Si una aplicación ya incluye sus propios controles, haz clic derecho en su icono de la barra de tareas con la aplicación abierta y activa **Ocultar barra de Omarchy**. Se aplica a todas sus ventanas actuales y futuras con la misma clase. Desactívalo para recuperar el comportamiento habitual de Omarchy. La barra propia de la aplicación y las pestañas de terminal se conservan.

En ChatGPT para Linux (clase `chatgpt`), al ocultar la barra de Omarchy, el módulo nativo de Desk coloca tres botones sobre los controles de la aplicación. Ocupan 96 × 36 píxeles lógicos y permiten minimizar, maximizar o restaurar y solicitar el cierre normal. Se ocultan en pantalla completa. Si una actualización cambia la posición de los botones, desactiva la opción para volver a la barra de Omarchy.

En Bambu Studio con XWayland (clase `BambuStudio`), al ocultar la barra de Omarchy, Desk gestiona los tres botones propios de la ventana. Arrastra la zona libre entre las herramientas y los botones para moverla. Haz doble clic ahí para maximizar o restaurar. Si vuelves a mostrar la barra de Omarchy, se desactiva esta integración.

También puedes pedírselo a un agente. Por ejemplo, «Oculta la barra de Omarchy para ChatGPT con desk-titlebar». Para ver las clases exactas de las ventanas abiertas, usa `hyprctl -j clients | jq -r '.[].class' | sort -u`. Se distinguen mayúsculas y minúsculas.

| Comando | Resultado |
| --- | --- |
| `desk-titlebar hide chatgpt` | Oculta la barra adicional |
| `desk-titlebar show chatgpt` | Restaura los ajustes de Omarchy |
| `desk-titlebar toggle chatgpt` | Invierte la preferencia |
| `desk-titlebar status chatgpt` | Muestra `hidden` o `default` |
| `desk-titlebar list` | Enumera las clases con la barra oculta |

El instalador coloca el comando en `~/.local/share/omarchy-desk/bin/desk-titlebar`. Las preferencias se guardan en `~/.config/omarchy-desk/hidden-titlebars` y sobreviven a las actualizaciones y a la desinstalación. Los cambios se aplican al instante en la sesión de Desk. Si no hay sesión, se aplican en el siguiente inicio.

## Personalización y mantenimiento

Edita `~/.config/hypr/desk/options.lua` para cambiar los atajos, la memoria de ventanas, el foco por clic o los bordes. El panel táctil y las teclas de volumen son opcionales. Para usar F7 y F8 en un teclado concreto, asigna a `volumeDevice` el nombre que muestra `hyprctl devices`. Si ya funcionan, deja ese valor sin definir.

Si tu teclado envía F1–F12 en lugar de teclas multimedia, puedes asignar su nombre a `mediaDevice` para activar toda la fila. En orden, controla las pantallas, los emojis, el brillo, la luz del teclado, el sonido, el volumen, el micrófono, la reproducción, las aplicaciones y las capturas. **Super + F1–F12** envía la tecla original. Si el botón de aplicaciones aparece en otro dispositivo como `XF86Launch2`, indica su nombre en `launchDevice`. Ambas opciones vienen desactivadas.

Puedes desactivar por separado las vistas previas y el menú editando la entrada de la barra en `~/.config/omarchy/shell.json`.

~~~json
{ "id": "desk.taskbar", "previews": false, "desktopMenu": false }
~~~

Con el desplazamiento global desactivado, Desk en Omarchy 4.6 atenúa el contenido de la barra horizontal al 78 % de opacidad y recupera la opacidad normal al pasar el puntero. Cada cuatro minutos desplaza el contenido hasta dos píxeles lógicos en horizontal y uno en vertical. El fondo y el espacio reservado permanecen fijos. Si el puntero está sobre la barra se omite ese movimiento. Si Desk no reconoce el contenedor común, el efecto se limita a la lista de tareas.

Para desactivarlo, añade `"oledCare": false` a la entrada existente. Desk conserva los tiempos de salvapantallas y bloqueo. Estas medidas no eliminan el riesgo de desgaste del panel OLED.

Tras actualizar la copia del proyecto, ejecuta `./desk update`. Al actualizar Omarchy, un hook vuelve a compilar el módulo localmente, verifica la configuración e intenta recuperar archivos ausentes o restablecidos de fábrica. Si cambia la interfaz de Hyprland o el código de Omarchy, puede ser necesario adaptar Desk. Sin un módulo nativo compatible quedan desactivados el ajuste a los bordes, las pestañas de carpetas y terminal y la corrección del orden de las ventanas. Consulta `~/.local/state/omarchy-desk/post-update.log` y ejecuta `./desk doctor`. Si tienes otro hook que comprueba el identificador de una barra anterior, puede avisarte del cambio.

Para desinstalar, recupera antes las ventanas minimizadas, ejecuta `./desk uninstall` y vuelve a iniciar sesión. Se conservan las ediciones ajenas a Desk cuando se pueden combinar y los archivos propios que hayas modificado. Si ya no tienes la carpeta del proyecto, puedes ejecutar `~/.local/share/omarchy-desk/src/desk uninstall`.

Las copias de configuración y el historial de hasta 256 aplicaciones permanecen en `~/.local/state/omarchy-desk`. Mantén esa carpeta privada. La barra no guarda títulos ni capturas en disco. El proyecto tampoco modifica perfiles del navegador.
