# Omarchy Desk

**Familiar Windows workflows, with the freedom to keep your Linux desktop yours.**

[Español](docs/README.es.md) · [Install](#get-started) · [All features](docs/features.md) · [App compatibility](docs/apps.md) · [For agents](AGENTS.md) · [Releases](https://github.com/tebiondl/omarchy-desk/releases)

Drag a window to an edge, click its taskbar button to minimize it, or open a second folder as a tab. Keep tiling on the workspaces where you like it. You can also take just one feature, such as the background apps menu, and leave the rest of Omarchy alone.

![Omarchy Desk in a nested Hyprland session with tabs and a tray menu](docs/images/desktop.png)

*Isolated demo with test tray icons. Desk is an independent community project for Omarchy.*

**0.2.0-beta.2** · Tested on ARM64 with Omarchy 4.6.3, Hyprland 0.57.2, Quickshell 0.3.2 and Folio 0.8.7. Some features run C++ inside Hyprland. Save your work and try a separate login first. Other architectures, multiple monitors and live thumbnail capture still need testing. See [known limits and recovery](docs/recovery.md).

## Get started

Use your normal desktop account with Omarchy's Lua configuration and standard XDG directories. You need Git and Python 3.10+. For the Windows profile, also install Bash, jq, patch, GCC with C++23, pkg-config, matching Hyprland headers, Lua and luac, PangoCairo, Quickshell and Omarchy's plugin tools. The installer uses local sources and never runs sudo.

```sh
git clone --branch v0.2.0-beta.2 https://github.com/tebiondl/omarchy-desk.git
cd omarchy-desk
./desk setup
```

The interactive picker starts with your existing selection, or an empty one. Pick a number to toggle a feature and edit its settings. Press Enter to review and confirm. **Already using Desk?** Read the [migration guide](docs/recovery.md) before applying changes.

### Prefer a ready-made desktop?

```sh
./desk plan --profile windows
./desk install --profile windows
./desk doctor
```

Sign out and back in after native changes. Check `./desk doctor` again. The bar can refresh as soon as its files change.

| Starting point | What it selects |
| --- | --- |
| `windows` | Floating windows, click focus, maximization, memory, snapping, guides, shortcuts, bottom taskbar, hidden dock, desktop menu and tray |
| `minimal` | Empty selection. Add exactly what you want |
| `classic` | Desk's original defaults, including terminal and folder tabs, Bambu tooltips and OLED bar care, without the new tray. Used by a bare first `./desk install` |

Profiles initialize an installation once. Updates use your saved choices. New features stay off until selected. [Compare defaults](docs/features.md).

### Prefer to ask an agent?

> Read AGENTS.md. Keep my current layout and shortcuts. Add the background apps menu with options on the right. Show me what will change, apply only that selection and check it.

The same operation in a terminal works on its own.

```sh
./desk plan --enable tray.apps --set tray.apps.menuSide=right
./desk apply --enable tray.apps --set tray.apps.menuSide=right
```

The tray shows active, visible tray icons. Right-click its arrow for settings. Choose a side or replace the list with a menu and a Back button. Desk tries the opposite side if space is tight.

If Proton VPN or another app loses its icon when the bar restarts, run `./desk set tray.apps.recoverIcons true` with the tray enabled. This optional [startup check](tray/README.md) requires `python-dbus`. Set it to `false` to turn it off.

| Left | Right | Replace |
| --- | --- | --- |
| ![Left](docs/images/left.png) | ![Right](docs/images/right.png) | ![Replace](docs/images/replace.png) |

```sh
./desk set tray.apps.menuMode replace
./desk disable tray.apps
```

## Tabs for any compatible app

![Three terminal tabs](docs/images/tabs.png)

Open two separate floating windows with the same class. Drag a tab sideways to reorder, pull it out to detach, then drop it onto a matching tab strip to rejoin. Each group gets one taskbar button. Sessions keep running.

```sh
./desk enable apps.terminal.tabs
./desk enable apps.folio.tabs
./desk tabs list
./desk tabs add org.example.Editor --launcher org.example.Editor
```

Replace the example class with an exact one from `tabs list`. The optional launcher is a desktop entry ID for the **+** button. Apps that reuse one window may need their own New Window action. [Examples, exclusions and personal variants](docs/apps.md).

Run `./desk apply --enable apps.folio.newText --set apps.folio.newText.background=true` and reopen Folio. Right-click a folder or empty space inside one and choose **Create Text Document (.txt)**.

With Steam’s extra titlebar hidden, the optional [Steam controls](docs/apps.md#steam) let you drag the empty middle of the header, double-click to maximize and use the three corner buttons.

## Remember window sizes

On a floating workspace, drag the outside edge or a corner of a restored window. **Super + right-drag** also works from inside the window. To remember the last manual size and whether the app closed maximized, use this command.

```sh
./desk apply --enable windows.resize --enable windows.memory --set windows.memory.manualSize=true --set windows.memory.position=false --set windows.memory.maximized=true --set windows.memory.size=true
```

The next launch restores the main window. If it opens maximized, restore it to get the saved size. Set `windows.memory.manualSize` to `false` to return to saving the size on close. [Details and exclusions](docs/desktop.md#windows)

## Everyday controls

| Action | Windows profile |
| --- | --- |
| Snap to a half, quarter or maximize | Drag to a side, corner or top |
| Place with keys | Super + ← / →, then ↑ / ↓ for a quarter |
| Maximize, restore or minimize | Super + ↑ / ↓ |
| Files, launcher, close | Super + E, Super + R, Alt + F4 |
| Restore a minimized window | Click its taskbar button |
| Desktop actions, wallpaper | Right-click the background, or double-click |

[Window behavior and OLED](docs/desktop.md) · [Configuration and profiles](docs/configuration.md) · [Testing](docs/testing.md)

## Update or remove

Check out the release tag you want, then run `./desk plan` and `./desk update`. Restore minimized windows before removal. `./desk rollback` reverses the most recent managed change if the affected files still match. `./desk uninstall` removes the managed installation while keeping personal choices, recovery data and independently installed extras. Sign out and back in.

[Recovery and paths](docs/recovery.md) · [Contribute](CONTRIBUTING.md) · [Changelog](CHANGELOG.md) · [MIT](LICENSE)
