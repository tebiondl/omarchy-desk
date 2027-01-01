# Omarchy Desk

A floating desktop for Omarchy with a bottom taskbar, snap guides and familiar window shortcuts.

[Español](docs/README.es.md) · [Test guide](docs/testing.md) · [MIT](LICENSE)

![Desk taskbar, context menu and right-half guide in a virtual test session](docs/desktop.png)

*The test fixture displays the menu and the snap guide together. In normal use, right-click for the menu or drag a window for the guide.*

**0.1.0 preview.** Built locally on ARM64 with Omarchy 4.6.3, Hyprland 0.57.2 and Quickshell 0.3.2. The native module runs in the compositor process. Test in a disposable session first. Tab dragging and window stacking were tested in a nested Hyprland session at 150% scale. Live previews and multi-monitor behavior still need an end-to-end check.

## Optional global OLED pixel shift

You can use this feature on its own with Python 3, Omarchy's Lua configuration, Hyprland 0.57.2 and OpenGL ES 3.2. It is off by default. From the checkout, run `./desk pixel-shift on` to install or update it, `./desk pixel-shift status` to check the files and the current shader, or `./desk pixel-shift off` to remove it. These commands work independently of the desktop installer. To remove both, turn off the shift and run `./desk uninstall`.

Every four minutes the desktop, panels and cursor move together on all outputs. Nine positions cover a 3×3 grid over 36 minutes. Each axis stays within one physical pixel of the center. A shift trims the outermost row or column on one side and leaves black on the other. The shader samples whole pixels. The cursor moves with the picture, although touchscreen coordinates and the physical edges of the screen stay fixed. Desk keeps the bar dimming and pauses its separate movement while the global import is present.

The [Hyprland screen shader](https://wiki.hypr.land/0.57.0/configuring/core/config-options/) runs at the end of composition. Desk leaves a preconfigured shader alone and stops cycling if another shader takes over. It disables direct scanout, composites the cursor and redraws an entire output when it changes to avoid stale pixels. This can increase power use, particularly during video playback or games. Compare battery life and responsiveness on your hardware. A small shift can spread fine details across pixels but offers little protection inside large solid areas. Keep idle display power-off enabled.

The command adds a marked import to `~/.config/hypr/hyprland.lua`, installs `~/.config/hypr/desk-oled.lua` and nine shaders under `~/.local/share/omarchy-desk/pixel-shift/`, and saves a receipt and original config in `~/.local/state/omarchy-desk/pixel-shift.json`. If an Omarchy reset removes the import, run `./desk pixel-shift on` again. The status command reports the live setting only when Hyprland IPC is available.

## Switching between windows

Click any exposed part of a floating window to bring it forward. Opening a maximized window or switching between maximized apps skips the zoom. If you restore the front window, smaller windows between the two stay visible in their previous order. Minimizing returns focus to the next eligible window in that stack. Terminal and Folio tabs share their window’s maximized state.

Hyprland gives one window per workspace the native maximized state. Desk keeps the other maximized windows at work-area size while covered and restores the native state on activation. Tools that read Hyprland’s fullscreen flag can still report those windows as unmaximized. Manual resizing, snapping, true fullscreen and pinned windows keep their own behavior.

## Folder tabs in Folio

Use **Super + E**, **Shift-click Files** on the taskbar or click **+** in a Folio window. New Folio windows open as tabs at the right end of the last used Folio window. Following a folder inside Folio updates the current tab. Each window has one taskbar button.

Drag a tab sideways to reorder it. Pull it more than **20 logical pixels** past the strip to detach it, then drop the tab on another Folio strip to rejoin. Drag empty space to move the whole window. Each **×** closes just its tab. Previews, file pickers and terminals stay separate.

Set `fileTabs = false` in `~/.config/hypr/desk/options.lua` to disable folder tabs independently of terminal tabs.

## Terminal tabs

Press **Super + Enter** or **Shift-click the terminal button** to open a shell. The first window opens centered above the panel unless a saved position takes precedence. Later launches append a tab to the last focused window of the same terminal app, even if it is minimized or on another workspace.

The taskbar shows **one button per terminal window**. Two tabs share a button until you separate them. Joining them again brings the count back to one. The shell keeps running throughout.

| Action | Gesture |
| --- | --- |
| Select or reorder | Click a tab or drag it sideways. Scroll over the strip to reach more tabs. |
| Detach | Drag the pointer more than **20 logical pixels** beyond any edge of the tab strip. You can pull down into the terminal content. The new window stays under the point you grabbed. |
| Rejoin | Grab the tab itself and drop it on the tab strip of another window of the same terminal app. |
| Open or close | **+** opens the default terminal. Each **×** closes its tab. The far-right **×** closes only the active tab. |
| Move or maximize | Drag empty space to move the whole window. It stays separate even when dropped on another tab strip. Double-click empty space to maximize or restore. |

Desk uses Hyprland groups for plain floating terminals, including Foot. It leaves dedicated TUI app IDs, pinned windows and locked groups alone. Other apps cannot join a terminal group by dragging. Desk keeps Hyprland’s drag settings for unrelated groups. When the native group gradient is square, Desk rounds its outer edges to match the window corners. This also affects the background of other Hyprland groups. An explicit setting disabling group drops is respected. Set `terminalTabs = false` in `~/.config/hypr/desk/options.lua` to opt out. Existing windows are never merged on reload.

## What changes

- The default workspace layout becomes floating. Explicit per-workspace layouts take priority. Windows use click-to-focus, wider resize targets and magnetic edges.
- The bar moves to the bottom. Desk replaces the left workspace widget by default and hides the dock. Files, your default browser and the terminal stay pinned. Each window gets one button, including terminals with multiple tabs. Scroll when space runs out.
- Click a button to focus, minimize or restore. Middle-click closes the window. Hover for a live preview and a close button. Minimized windows and unavailable captures show the icon instead. Restoring from the bar brings the window to the current workspace.
- Right-click empty wallpaper for folders, files, a terminal, theme, wallpaper, display or the Omarchy menu. Double-click to choose a wallpaper. The menu follows the shell language in English and Spanish.
- Click the exposed part of a maximized browser to bring it in front of an overlapping terminal. Pinned windows, picture-in-picture and modal dialogs keep their usual behavior. Opening a second window leaves the previous one maximized. Desk tracks displaced maximized windows and remembers the main window's last size, relative position and maximized state by app class. Modal dialogs, picture-in-picture and independently floated windows are excluded from memory.
- Drag an ordinary floating window to a side for half, a corner for a quarter or the top for maximize. The highlighted zone excludes space reserved for panels. Drop a snapped window away from the edges to restore its previous size. Manual resizing clears the previous snap on the next placement.

| Shortcut | Floating workspace |
| --- | --- |
| Super + ← / → | Snap left or right |
| Super + ↑ | Maximize |
| Super + ↓ | Restore a maximized window or minimize a normal one |
| Super + ↑ / ↓ after a half snap | Choose the upper or lower quarter |
| Super + ↑ / ↓ from a quarter | Restore the previous free size |
| Super + E / R | File manager / application launcher |
| Alt + F4 | Close the focused window |

Tiled workspaces keep directional focus. Fullscreen video keeps its own fullscreen state. To adjust these defaults, see [Options](#options).

## Install from a local checkout

Use a regular desktop account with the standard Omarchy Lua configuration and XDG directories. You need Python 3.10+, Bash, jq, pkg-config, GCC with C++23, Hyprland headers matching your installation, PangoCairo, Lua with luac and the Omarchy shell tools. Desktop actions use xdg-open and optionally xdg-user-dir. The installer never fetches code or invokes sudo.

~~~sh
./desk plan
./desk install
./desk doctor
~~~

Save your work first. The shell can observe config writes immediately. Sign out and back in to load all components together. The installer never restarts your session.

If you already use a custom taskbar, identify it in the left section of `shell.json`. Specify its id on first install to avoid a second row of tasks.

~~~sh
./desk plan --replace-widget example.tasks
./desk install --replace-widget example.tasks
~~~

Desk recognizes the earlier edge-halves loader and pauses it while installed. Existing stable-windows and maximize-history modules can keep handling their original responsibilities. Review any independent maintenance hooks that check your previous widget ID.

## Optional app settings

Run `./desk apps` from the checkout to see your settings. Pick any of the following commands. Replace `on` or the scale value with `off` to undo each change. A normal installation keeps your existing apps and preferences.

| Command | Effect |
| --- | --- |
| `./desk apps chatgpt on` | Hide the duplicate bar and enable window controls for ChatGPT on Linux. |
| `./desk apps bambu on` | Use Bambu Studio’s own window buttons and drag area. |
| `./desk apps bambu-scale auto` | Size text and controls for the active display at desktop launch. |
| `./desk apps bambu-scale 1.30` | Set a fixed Flatpak scale between 1.00 and 2.00. |
| `./desk apps browser on` | Send HTTP and HTTPS links directly to the selected browser. |

**Zen and other browsers.** The taskbar follows your default browser. To select Zen, run `omarchy default browser zen`. Omarchy may install it if missing. If the browser still asks to become the default, try `browser on`. Desk removes only Omarchy’s web redirects from `~/.config/hyprland-mimeapps.list`. External links then bypass Omarchy’s existing-window focus helper. The status `external/default` means Desk does not manage this preference and found no redirect. Configure your account and workspace sync inside Zen.

**Bambu Studio scale.** Quit the app and reopen it from the desktop menu. Auto mode reads the active monitor’s usable area, orientation and XWayland scaling at each launch. On a 1920 × 1200 screen at 150% with 40 logical pixels reserved, it selected 1.30. Bambu Studio 2.9.2.65 reported a 1216 × 784 pixel minimum. Bambu controls the internal layout and fixed-size icons. Relaunch to recalculate after changing monitors. If Hyprland is unavailable the fallback is 1.00.

The scale option creates a user launcher under `~/.local/share/applications/` and a helper under `~/.local/share/omarchy-desk/apps/`. It preserves custom launchers and Flatpak overrides. Direct `flatpak run` commands still use Flatpak settings. To disable the Bambu tooltip fix, add `bambuTooltips = false,` to `~/.config/hypr/desk/options.lua`.

App preferences survive Desk updates and removal. To remove them, use `off` for each setting before deleting the checkout. Scale and link records live in `~/.local/state/omarchy-desk/`. Repeat the scale command to refresh the launcher after a Flatpak upgrade.

## Per-app titlebars

If an app draws its own window controls, right-click its running taskbar icon and switch on **Hide Omarchy titlebar**. This applies to every window with the same Hyprland class, including future windows. Switch it off to restore Omarchy’s defaults. The app’s own controls, terminal tabs and built-in exceptions stay intact.

For the Linux ChatGPT app (class `chatgpt`), hiding the Omarchy titlebar also enables Desk’s native controls over the app’s top-right 96 × 36 logical pixels. They minimize, maximize or restore, and request a normal close. Fullscreen hides these controls. If an app update changes the layout, disable the override to restore the usual Omarchy titlebar.

For Bambu Studio on XWayland (class `BambuStudio`), hiding the Omarchy titlebar lets Desk handle the three existing window buttons. Drag the free area between the toolbar and the buttons to move the window, or double-click to maximize or restore. Show the Omarchy bar again to turn this integration off.

Agents and scripts can use the same setting. Get the exact, case-sensitive class with `hyprctl -j clients | jq -r '.[].class' | sort -u`. For example, to hide the extra bar for ChatGPT and verify the preference, run

~~~sh
desk-titlebar hide chatgpt
desk-titlebar status chatgpt
~~~

Use `desk-titlebar show chatgpt` to restore defaults, `desk-titlebar toggle chatgpt` to invert the preference or `desk-titlebar list` to list hidden classes. The installed command is `~/.local/share/omarchy-desk/bin/desk-titlebar`. Preferences live in `~/.config/omarchy-desk/hidden-titlebars` and survive updates and removal. The command applies changes immediately in a running Desk session. When run offline, it saves the preference for next login.

## Options

Edit `~/.config/hypr/desk/options.lua` after installation. Set individual flags to false to keep your own shortcuts, mouse behavior or borders. Window memory uses the memory flag. Touchpad changes are opt-in. Set `volumeDevice` to a keyboard name from `hyprctl devices` to use F7/F8 on that keyboard only. Leave it unset if you have working volume keys.

If your keyboard sends plain F1–F12, set `mediaDevice` to its name for the full media row. In order, the keys control displays, emoji, brightness, keyboard light, mute, volume, microphone, playback, apps and screenshots. **Super + F1–F12** sends the original key. Set `launchDevice` if a separate device sends `XF86Launch2` for the apps key. Both options are off by default.

In `~/.config/omarchy/shell.json`, change the existing widget entry to disable previews or the desktop menu individually.

~~~json
{ "id": "desk.taskbar", "previews": false, "desktopMenu": false }
~~~

With the global shift off, Desk on Omarchy 4.6 dims the horizontal bar contents to 78% opacity and restores their normal opacity on hover. Every four minutes, the contents shift by up to two logical pixels horizontally and one vertically. The background and reserved space stay fixed. A shift is skipped while the pointer is over the bar. If Desk cannot identify the shared row, only the task list gets the effect.

To disable this feature, add `"oledCare": false` to the existing widget entry. Desk leaves your screensaver and lock timeouts unchanged. These measures cannot prevent all OLED wear.

## Updates and removal

| Command | Effect |
| --- | --- |
| `./desk plan` | Read-only compatibility check and summary |
| `./desk build` | Compile `build/desk.so` in this checkout |
| `./desk update` | Install the current checkout over an existing installation |
| `./desk doctor` | Check dependencies, installed files, integration points and Hyprland configuration |
| `./desk uninstall` | Remove managed files and undo the integration |

After updating the checkout yourself, run `./desk update`. After Omarchy updates, the post-update hook recompiles the native plugin from a private local source copy, checks the configuration and can reapply Desk to missing or factory-reset files. Review `~/.local/state/omarchy-desk/post-update.log` if it reports an error. Future changes to Hyprland's ABI, Omarchy's Lua modules or the shell can require a source update. Without a matching native module, snapping, folder and terminal tabs, and the window stacking fix are unavailable.

Desk inserts marked Lua blocks, edits the bar and dock settings, and sets the default workspace layout. It uses `~/.config/hypr/desk`, `~/.config/omarchy/plugins/desk.taskbar`, `~/.config/omarchy/hooks/post-update.d/85-omarchy-desk` and `~/.local/share/omarchy-desk`. The setup module reads the installed workspace code and skips the one automatic unmaximize call in memory. A changed upstream pattern stops installation. Packaged files under `/usr/share` stay untouched.

The installer refuses symlink destinations, checks for conflicting edits and rolls back writes on validation failure. Uninstall restores unchanged shared files byte for byte and merges unrelated edits when possible. Edited Desk files are kept. Restore minimized windows before removal and sign out and back in afterwards. If you lose the checkout, the installed copy can also run the uninstaller.

~~~sh
~/.local/share/omarchy-desk/src/desk uninstall
~~~

## Local data

Keep `~/.local/state/omarchy-desk` private. It contains configuration backups, checksums, logs and up to 256 app IDs with geometry and maximization flags. These remain after removal for recovery. Window titles and preview images are never saved by the widget. Desk makes no browser profile changes.

## Development

Run `make test` for portable checks, `make check` on Omarchy and `make render` for the isolated UI fixture. See the [test guide](docs/testing.md) for requirements and manual scenarios. Please include version numbers and reproduction steps in bug reports. Redact personal paths, window titles and browser data.

Independent community project. [MIT license](LICENSE).
