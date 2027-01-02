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
| [Files / Folio](../apps/folio/manifest.json) | `apps.folio.tabs` · `apps.folio.path` · `apps.folio.newText` | Folder tabs exclude chooser and preview classes. The path bar and empty-space menu share a Qt 6 plugin that uses internal QML names from Folio 0.8.7. Requires Qt6Core, Qt6Gui, Qt6Qml, moc, pkg-config and a C++20 compiler. |
| [ChatGPT](../apps/chatgpt/manifest.json) | `apps.chatgpt.controls` | Linux client with class `chatgpt`. Controls cover the top right 96 × 36 logical pixels. A web app may have a different identity. |
| [Bambu Studio](../apps/bambu/manifest.json) | `apps.bambu.controls` · `apps.bambu.tooltips` · `apps.bambu.scale` | XWayland header, buttons and tooltip rules. Scaling targets the Flatpak launcher, tested previously with 2.9.2.65. Direct Flatpak launches bypass the helper. |
| [Steam](../apps/steam/manifest.json) | `apps.steam.controls` | XWayland desktop client with the extra titlebar hidden. Steam UI 11362878 measured on a 150% output. Pointer tests use an isolated X11 client. |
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

Run `./desk enable apps.folio.newText` and press **F5** in Folio 0.8.7. Right-click one folder and select **Create Text Document (.txt)**. Folio creates an empty file inside that folder and adds (2), (3) and so on to avoid overwriting existing files. The action is hidden for files and multiple selections. It uses Python 3 and Folio’s plugin API. Desk installs `manifest.json`, `create.py`, `i18n/en.json` and `i18n/es.json` under `~/.local/share/folio/plugins/desk-new-text/`. Run `./desk disable apps.folio.newText` and press **F5** to remove the action. Your documents stay in place.

To also show **Create Text Document (.txt)** below **New Folder** on empty space, set `./desk set apps.folio.newText.background true` and reopen Folio. In columns view, the file goes into the column you click. This option uses the Qt dependencies above and shares `~/.local/bin/folio`, `~/.local/share/omarchy-desk/apps/folio/settings.json`, `generic/desk-folio-cmd.so` in the same directory and `~/.local/state/omarchy-desk/folio-cmd.json` with the path bar. Both features work independently. Set `background` to `false` and reopen Folio to keep only the folder action.

Bambu scale accepts `auto` or a fixed value 1.00–2.00. Relaunch from the desktop after changing monitors. Auto uses the focused output's usable size, orientation and XWayland scaling, falling back to 1.00. It preserves custom Flatpak overrides.

For ChatGPT or Bambu disable the integration if a new client changes the placement of its buttons. When `windows.titles` and `taskbar` are active, right-click other running apps to hide or show their extra titlebar. App control integrations take precedence. Generic titlebar preferences are stored separately and survive removal.

### Steam

Enable the feature with floating workspaces and per-app titlebars. Choose Steam's own UI scale, which can differ from the monitor scale. A 32-pixel button in the X11 client uses `1`, a 64-pixel button uses `2`.

```sh
./desk apply --enable windows.floating --enable windows.titles --enable apps.steam.controls --set apps.steam.controls.uiScale=2
```

Sign out and back in, then hide the extra titlebar from Steam's taskbar menu if needed. Drag the empty space between the menus and account controls. Double-click there to maximize or restore. The main window grows to fit its reported minimum on opening when space allows. Steam handles a normal close request and may stay in the tray. Games, popups and Friends keep their own input. Show the extra titlebar to stop intercepting input, or run `./desk disable apps.steam.controls` and sign back in. The saved titlebar preference is independent.

**En español.** Usa la escala de Steam en `uiScale`. Vuelve a iniciar sesión y oculta la barra adicional desde el menú de Steam en la barra de tareas. Arrastra el espacio libre entre los menús y la cuenta. Con doble clic puedes maximizar o restaurar. Para volver a la barra del sistema, muéstrala desde el mismo menú.

## Standalone tools from 0.1

Existing `./desk apps folio-cmd on`, `./desk apps bambu-scale auto`, `./desk apps browser on` and `./desk pixel-shift on` remain independent. Use `off` in place of the last argument to reverse them. Their receipts are protected from automatic takeover. Choose either standalone management or the corresponding catalog feature. On a managed beta, `apps chatgpt on` and `apps bambu on` use the catalog. In standalone mode they only save a titlebar preference, which requires an existing titlebar integration.
