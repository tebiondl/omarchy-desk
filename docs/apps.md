# App compatibility · Compatibilidad de aplicaciones

[English home](../README.md) · [Guía en español](README.es.md) · [Variants](extensions.md) · [All settings](features.md)

Official means maintained or accepted by Omarchy Desk. The applications and their publishers are independent of Desk. These are optional integrations with installed apps. Desk does not ship modified application binaries.

## Tabs beyond terminals

1. Open a normal window. Run `./desk tabs list` in the same Hyprland session to see exact window classes without titles.
2. Select a class. A launcher is optional. Its value is a desktop ID, without the `.desktop` suffix, never a command. For example, with an installed editor whose window class and desktop ID are both `org.example.Editor`:

```sh
./desk tabs add org.example.Editor --launcher org.example.Editor
./desk doctor
```

3. Sign out and back in. In a floating workspace, open **two new windows** of that app. Desk creates one group per class, with a separate tab for each window. Existing windows are left alone on reload. Drag horizontally to reorder. Drag more than 20 logical pixels past the strip to detach. Drop onto another strip of the same class to rejoin. Drag empty strip space to move the window. Middle-click a tab or click its × to close only that window.
4. To keep groups on their current workspace or change the drag threshold, adjust the settings below. To stop matching the example, remove the class.

```sh
./desk set tabs.groupAcrossWorkspaces false
./desk set tabs.detachDistance 30
./desk tabs remove org.example.Editor
```

The class match is case-sensitive and literal, including punctuation. A generic class gets **+** only when a launcher is supplied. The launcher uses `gtk-launch` and the app decides whether to open another window. Internal browser tabs, single-instance apps and child dialogs cannot be converted into independent surfaces. Avoid classes shared with utility windows. Pinned windows, PiP, locked groups and unrelated classes are excluded from automatic joining. Changing Hyprland group bar styling may affect other groups.

**En español.** Usa `./desk tabs list` para identificar la clase exacta y `./desk tabs add CLASE` para agrupar sus ventanas. Añade `--launcher ID` para mostrar **+**. El ID de escritorio y la clase pueden ser distintos. Las pestañas necesitan ventanas flotantes independientes. También puedes conservar el mosaico por defecto y elegir un escritorio flotante para esa app.

## Official integrations

| App | Switches | Compatibility and checks |
| --- | --- | --- |
| [Terminal](../apps/terminal/manifest.json) | `apps.terminal.tabs` | Foot tested. Rules also recognize Kitty, Alacritty, Ghostty, WezTerm and aliases listed in the manifest. Dedicated TUI IDs stay independent. The + button opens the default terminal. |
| [Files / Folio](../apps/folio/manifest.json) | `apps.folio.tabs` · `apps.folio.path` | Folder tabs exclude chooser and preview classes. The optional Qt 6 path plugin uses internal QML names from Folio 0.8.7. Requires Qt6Core, Qt6Gui, Qt6Qml, moc, pkg-config and a C++20 compiler. |
| [ChatGPT](../apps/chatgpt/manifest.json) | `apps.chatgpt.controls` | Linux client with class `chatgpt`. Controls cover the top right 96 × 36 logical pixels. A web app may have a different identity. |
| [Bambu Studio](../apps/bambu/manifest.json) | `apps.bambu.controls` · `apps.bambu.tooltips` · `apps.bambu.scale` | XWayland header, buttons and tooltip rules. Scaling targets the Flatpak launcher, tested previously with 2.9.2.65. Direct Flatpak launches bypass the helper. |
| [Browser](../apps/browser/manifest.json) | `apps.browser.links` | Taskbar follows the default browser. Optional direct HTTP/HTTPS handling bypasses Omarchy's window focus helper. Keeps unrelated XDG mappings. |

```sh
./desk apps
./desk enable apps.folio.path
./desk set apps.folio.path.keyword console
./desk enable apps.chatgpt.controls
./desk apply --enable apps.bambu.scale --set apps.bambu.scale.scale=1.30
./desk disable apps.bambu.scale
```

In a new Files window press **Ctrl + L**, type `terminal` (or your chosen keyword) and press Enter. Clicking blank space after the breadcrumb path selects it. Turn either interaction off via `blankClick` or `terminal`. Use a full path for a folder named like the keyword. Direct `/usr/bin/folio` launches bypass the user launcher. Check both panes and normal search after a Folio update.

Bambu scale accepts `auto` or a fixed value 1.00–2.00. Relaunch from the desktop after changing monitors. Auto uses the focused output's usable size, orientation and XWayland scaling, falling back to 1.00. It preserves custom Flatpak overrides.

For ChatGPT or Bambu disable the integration if a new client changes the placement of its buttons. When `windows.titles` and `taskbar` are active, right-click other running apps to hide or show their extra titlebar. App control integrations take precedence. Generic titlebar preferences are stored separately and survive removal.

## Standalone tools from 0.1

Existing `./desk apps folio-cmd on`, `./desk apps bambu-scale auto`, `./desk apps browser on` and `./desk pixel-shift on` remain independent. Use `off` in place of the last argument to reverse them. Their receipts are protected from automatic takeover. Choose either standalone management or the corresponding catalog feature. On a managed beta, `apps chatgpt on` and `apps bambu on` use the catalog. In standalone mode they only save a titlebar preference, which requires an existing titlebar integration.
