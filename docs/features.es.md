# Funciones y ajustes

Solo se activan las funciones elegidas. Los valores indicados se usan al activar cada función por primera vez.

```sh
./desk list
./desk describe tray.apps --json
./desk plan --enable tray.apps --set tray.apps.menuSide=left
./desk apply --enable tray.apps --set tray.apps.menuSide=left
./desk disable tray.apps
```

## Controles de Bambu Studio · `apps.bambu.controls`

Perfiles · opcional · Motor · native

| Ajuste | Inicial | Valores |
| --- | --- | --- |
| `buttons` | `true` | boolean |
| `drag` | `true` | boolean |

## Escala del Flatpak de Bambu · `apps.bambu.scale`

Perfiles · opcional · Motor · bambu

| Ajuste | Inicial | Valores |
| --- | --- | --- |
| `scale` | `"auto"` | auto / 1.00–2.00 |

## Etiquetas de Bambu Studio · `apps.bambu.tooltips`

Perfiles · classic · Motor · lua

## Enlaces directos al navegador · `apps.browser.links`

Perfiles · opcional · Motor · browser

## Botones de ChatGPT · `apps.chatgpt.controls`

Perfiles · opcional · Motor · native

| Ajuste | Inicial | Valores |
| --- | --- | --- |
| `buttons` | `true` | boolean |

## Crear un documento de texto en una carpeta · `apps.folio.newText`

Perfiles · opcional · Motor · folio

| Ajuste | Inicial | Valores |
| --- | --- | --- |
| `background` | `false` | boolean |

## Barra de rutas de Folio · `apps.folio.path`

Perfiles · opcional · Motor · folio

| Ajuste | Inicial | Valores |
| --- | --- | --- |
| `blankClick` | `true` | boolean |
| `terminal` | `true` | boolean |
| `keyword` | `"terminal"` | string |

## Pestañas de carpetas · `apps.folio.tabs`

Perfiles · classic · Motor · native

## Controles de ventana de Steam · `apps.steam.controls`

Perfiles · opcional · Motor · native

Requiere windows.floating, windows.titles

| Ajuste | Inicial | Valores |
| --- | --- | --- |
| `buttons` | `true` | boolean |
| `drag` | `true` | boolean |
| `uiScale` | `1` | number 1–3 |

## Pestañas de terminal · `apps.terminal.tabs`

Perfiles · classic · Motor · native

## Posición de la barra · `bar.position`

Perfiles · windows, classic · Motor · shell

| Ajuste | Inicial | Valores |
| --- | --- | --- |
| `position` | `"bottom"` | bottom, top, left, right |

## Doble clic sobre el fondo · `desktop.doubleClick`

Perfiles · windows, classic · Motor · desktop

| Ajuste | Inicial | Valores |
| --- | --- | --- |
| `action` | `"wallpaper"` | wallpaper, theme, terminal, files, settings |

## Menú del escritorio · `desktop.menu`

Perfiles · windows, classic · Motor · desktop

| Ajuste | Inicial | Valores |
| --- | --- | --- |
| `actions` | `["folder", "files", "terminal", "wallpaper", "theme", "display", "settings"]` | JSON array |

## Visibilidad del dock · `dock.visibility`

Perfiles · windows, classic · Motor · shell

| Ajuste | Inicial | Valores |
| --- | --- | --- |
| `visibility` | `"off"` | off, always, first-app, hidden |

## Teclas multimedia · `input.media`

Perfiles · opcional · Motor · lua

| Ajuste | Inicial | Valores |
| --- | --- | --- |
| `mediaDevice` | `""` | string |
| `launchDevice` | `""` | string |
| `volumeDevice` | `""` | string |

## Atajos de escritorio · `input.shortcuts`

Perfiles · windows, classic · Motor · lua

| Ajuste | Inicial | Valores |
| --- | --- | --- |
| `close` | `"ALT + F4"` | string |
| `files` | `"SUPER + E"` | string |
| `launcher` | `"SUPER + R"` | string |

## Panel táctil · `input.touchpad`

Perfiles · opcional · Motor · lua

| Ajuste | Inicial | Valores |
| --- | --- | --- |
| `naturalScroll` | `true` | boolean |
| `clickfinger` | `false` | boolean |

## Atenuar o mover la barra · `oled.bar`

Perfiles · classic · Motor · tasks

Requiere taskbar

| Ajuste | Inicial | Valores |
| --- | --- | --- |
| `dim` | `true` | boolean |
| `shift` | `true` | boolean |
| `dimOpacity` | `0.78` | number 0.1–1 |
| `seconds` | `240` | integer 30–3600 |

## Desplazamiento global · `oled.screen`

Perfiles · opcional · Motor · shader

| Ajuste | Inicial | Valores |
| --- | --- | --- |
| `seconds` | `240` | integer 30–3600 |

## Pestañas de aplicaciones · `tabs`

Perfiles · opcional · Motor · native

| Ajuste | Inicial | Valores |
| --- | --- | --- |
| `classes` | `[]` | JSON array |
| `launchers` | `{}` | object |
| `detachDistance` | `20` | integer 1–100 |
| `reorder` | `true` | boolean |
| `detach` | `true` | boolean |
| `groupAcrossWorkspaces` | `true` | boolean |
| `autoGroup` | `true` | boolean |

## Barra de tareas · `taskbar`

Perfiles · windows, classic · Motor · tasks

| Ajuste | Inicial | Valores |
| --- | --- | --- |
| `section` | `"left"` | left, centerBegin, center, centerEnd, right |
| `replace` | `"omarchy.workspaces"` | string |
| `pins` | `["folio", "omarchy-browser", "omarchy-terminal"]` | JSON array |
| `previews` | `true` | boolean |
| `previewDelay` | `380` | integer 0–3000 |
| `middleClose` | `true` | boolean |
| `restore` | `"current"` | current, origin |
| `buttonWidth` | `46` | integer 32–100 |
| `iconSize` | `24` | integer 12–48 |

## Aplicaciones en segundo plano · `tray.apps`

Perfiles · windows · Motor · tray

| Ajuste | Inicial | Valores |
| --- | --- | --- |
| `menuMode` | `"side"` | side, replace |
| `menuSide` | `"auto"` | auto, left, right |
| `primaryClick` | `"menu"` | menu, activate |
| `closeAfterAction` | `true` | boolean |
| `includeWidgets` | `true` | boolean |
| `recoverIcons` | `false` | boolean |

## Escritorios flotantes · `windows.floating`

Perfiles · windows, classic · Motor · layout

## Foco por clic · `windows.focus`

Perfiles · windows, classic · Motor · lua

| Ajuste | Inicial | Valores |
| --- | --- | --- |
| `noWarps` | `true` | boolean |

## Guías de ajuste · `windows.guides`

Perfiles · windows, classic · Motor · desktop

Requiere windows.snap

| Ajuste | Inicial | Valores |
| --- | --- | --- |
| `opacity` | `0.19` | number 0.05–1 |

## Bordes magnéticos · `windows.magnets`

Perfiles · windows, classic · Motor · lua

| Ajuste | Inicial | Valores |
| --- | --- | --- |
| `windowGap` | `10` | integer 0–80 |
| `monitorGap` | `14` | integer 0–80 |

## Recordar ventanas · `windows.memory`

Perfiles · windows, classic · Motor · lua

| Ajuste | Inicial | Valores |
| --- | --- | --- |
| `position` | `true` | boolean |
| `size` | `true` | boolean |
| `manualSize` | `false` | boolean |
| `maximized` | `true` | boolean |

## Bordes de redimensionado · `windows.resize`

Perfiles · windows, classic · Motor · lua

| Ajuste | Inicial | Valores |
| --- | --- | --- |
| `grab` | `10` | integer 1–40 |

## Ajustar ventanas · `windows.snap`

Perfiles · windows, classic · Motor · native

| Ajuste | Inicial | Valores |
| --- | --- | --- |
| `drag` | `true` | boolean |
| `keyboard` | `true` | boolean |
| `edge` | `12` | integer 1–64 |
| `corner` | `48` | integer 1–180 |
| `quarters` | `true` | boolean |
| `topMaximize` | `true` | boolean |

## Orden y maximización · `windows.stacking`

Perfiles · windows, classic · Motor · native

| Ajuste | Inicial | Valores |
| --- | --- | --- |
| `squareCorners` | `true` | boolean |

## Títulos por aplicación · `windows.titles`

Perfiles · windows, classic · Motor · lua
