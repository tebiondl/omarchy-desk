# Features and settings

Only selected features run. The defaults below apply when you first enable a feature.

```sh
./desk list
./desk describe tray.apps --json
./desk plan --enable tray.apps --set tray.apps.menuSide=left
./desk apply --enable tray.apps --set tray.apps.menuSide=left
./desk disable tray.apps
```

## Bambu Studio controls · `apps.bambu.controls`

Profiles · optional · Engine · native

| Setting | Default | Values |
| --- | --- | --- |
| `buttons` | `true` | boolean |
| `drag` | `true` | boolean |

## Bambu Flatpak scaling · `apps.bambu.scale`

Profiles · optional · Engine · bambu

| Setting | Default | Values |
| --- | --- | --- |
| `scale` | `"auto"` | auto / 1.00–2.00 |

## Bambu tooltips · `apps.bambu.tooltips`

Profiles · classic · Engine · lua

## Direct browser links · `apps.browser.links`

Profiles · optional · Engine · browser

## ChatGPT controls · `apps.chatgpt.controls`

Profiles · optional · Engine · native

| Setting | Default | Values |
| --- | --- | --- |
| `buttons` | `true` | boolean |

## Create a text document in a folder · `apps.folio.newText`

Profiles · optional · Engine · folio

| Setting | Default | Values |
| --- | --- | --- |
| `background` | `false` | boolean |

## Folio path bar · `apps.folio.path`

Profiles · optional · Engine · folio

| Setting | Default | Values |
| --- | --- | --- |
| `blankClick` | `true` | boolean |
| `terminal` | `true` | boolean |
| `keyword` | `"terminal"` | string |

## Folder tabs · `apps.folio.tabs`

Profiles · classic · Engine · native

## Steam window controls · `apps.steam.controls`

Profiles · optional · Engine · native

Requires windows.floating, windows.titles

| Setting | Default | Values |
| --- | --- | --- |
| `buttons` | `true` | boolean |
| `drag` | `true` | boolean |
| `uiScale` | `1` | number 1–3 |

## Terminal tabs · `apps.terminal.tabs`

Profiles · classic · Engine · native

## Bar position · `bar.position`

Profiles · windows, classic · Engine · shell

| Setting | Default | Values |
| --- | --- | --- |
| `position` | `"bottom"` | bottom, top, left, right |

## Wallpaper double-click · `desktop.doubleClick`

Profiles · windows, classic · Engine · desktop

| Setting | Default | Values |
| --- | --- | --- |
| `action` | `"wallpaper"` | wallpaper, theme, terminal, files, settings |

## Desktop menu · `desktop.menu`

Profiles · windows, classic · Engine · desktop

| Setting | Default | Values |
| --- | --- | --- |
| `actions` | `["folder", "files", "terminal", "wallpaper", "theme", "display", "settings"]` | JSON array |

## Dock visibility · `dock.visibility`

Profiles · windows, classic · Engine · shell

| Setting | Default | Values |
| --- | --- | --- |
| `visibility` | `"off"` | off, always, first-app, hidden |

## Media keys · `input.media`

Profiles · optional · Engine · lua

| Setting | Default | Values |
| --- | --- | --- |
| `mediaDevice` | `""` | string |
| `launchDevice` | `""` | string |
| `volumeDevice` | `""` | string |

## Desktop shortcuts · `input.shortcuts`

Profiles · windows, classic · Engine · lua

| Setting | Default | Values |
| --- | --- | --- |
| `close` | `"ALT + F4"` | string |
| `files` | `"SUPER + E"` | string |
| `launcher` | `"SUPER + R"` | string |

## Touchpad · `input.touchpad`

Profiles · optional · Engine · lua

| Setting | Default | Values |
| --- | --- | --- |
| `naturalScroll` | `true` | boolean |
| `clickfinger` | `false` | boolean |

## Dim or move bar · `oled.bar`

Profiles · classic · Engine · tasks

Requires taskbar

| Setting | Default | Values |
| --- | --- | --- |
| `dim` | `true` | boolean |
| `shift` | `true` | boolean |
| `dimOpacity` | `0.78` | number 0.1–1 |
| `seconds` | `240` | integer 30–3600 |

## Screen pixel shift · `oled.screen`

Profiles · optional · Engine · shader

| Setting | Default | Values |
| --- | --- | --- |
| `seconds` | `240` | integer 30–3600 |

## Application tabs · `tabs`

Profiles · optional · Engine · native

| Setting | Default | Values |
| --- | --- | --- |
| `classes` | `[]` | JSON array |
| `launchers` | `{}` | object |
| `detachDistance` | `20` | integer 1–100 |
| `reorder` | `true` | boolean |
| `detach` | `true` | boolean |
| `groupAcrossWorkspaces` | `true` | boolean |
| `autoGroup` | `true` | boolean |

## Window buttons · `taskbar`

Profiles · windows, classic · Engine · tasks

| Setting | Default | Values |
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

## Background apps · `tray.apps`

Profiles · windows · Engine · tray

| Setting | Default | Values |
| --- | --- | --- |
| `menuMode` | `"side"` | side, replace |
| `menuSide` | `"auto"` | auto, left, right |
| `primaryClick` | `"menu"` | menu, activate |
| `closeAfterAction` | `true` | boolean |
| `includeWidgets` | `true` | boolean |
| `recoverIcons` | `false` | boolean |

## Floating workspaces · `windows.floating`

Profiles · windows, classic · Engine · layout

## Click to focus · `windows.focus`

Profiles · windows, classic · Engine · lua

| Setting | Default | Values |
| --- | --- | --- |
| `noWarps` | `true` | boolean |

## Snap preview · `windows.guides`

Profiles · windows, classic · Engine · desktop

Requires windows.snap

| Setting | Default | Values |
| --- | --- | --- |
| `opacity` | `0.19` | number 0.05–1 |

## Magnetic edges · `windows.magnets`

Profiles · windows, classic · Engine · lua

| Setting | Default | Values |
| --- | --- | --- |
| `windowGap` | `10` | integer 0–80 |
| `monitorGap` | `14` | integer 0–80 |

## Remember windows · `windows.memory`

Profiles · windows, classic · Engine · lua

| Setting | Default | Values |
| --- | --- | --- |
| `position` | `true` | boolean |
| `size` | `true` | boolean |
| `manualSize` | `false` | boolean |
| `maximized` | `true` | boolean |

## Resize grips · `windows.resize`

Profiles · windows, classic · Engine · lua

| Setting | Default | Values |
| --- | --- | --- |
| `grab` | `10` | integer 1–40 |

## Snap windows · `windows.snap`

Profiles · windows, classic · Engine · native

| Setting | Default | Values |
| --- | --- | --- |
| `drag` | `true` | boolean |
| `keyboard` | `true` | boolean |
| `edge` | `12` | integer 1–64 |
| `corner` | `48` | integer 1–180 |
| `quarters` | `true` | boolean |
| `topMaximize` | `true` | boolean |

## Raise and preserve maximized windows · `windows.stacking`

Profiles · windows, classic · Engine · native

| Setting | Default | Values |
| --- | --- | --- |
| `squareCorners` | `true` | boolean |

## Per-app titlebars · `windows.titles`

Profiles · windows, classic · Engine · lua
