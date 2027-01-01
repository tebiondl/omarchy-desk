# Configuration and profiles

Start with `./desk setup` or choose a [profile](../profiles). Inspect options with `./desk describe windows.snap`. Text values are plain strings. Booleans, numbers, arrays and objects use JSON. Quote arrays and objects in your shell.

```sh
./desk plan --enable taskbar --set 'taskbar.pins=["folio","omarchy-terminal"]'
./desk apply --enable taskbar --set 'taskbar.pins=["folio","omarchy-terminal"]'
./desk set taskbar.previews false
./desk set taskbar.previewDelay 600
./desk set taskbar.restore origin
./desk apply --enable input.shortcuts --set 'input.shortcuts.close=ALT + F4' --set 'input.shortcuts.launcher='
```

An empty shortcut leaves that binding untouched. Changing a setting does not activate a disabled feature. Disable dependent features in the same operation. For example, to remove tasks and restore the old dock in a Classic setup:

```sh
./desk apply --disable oled.bar --disable dock.visibility --disable taskbar
```

The taskbar supports horizontal bars. Its default replacement is `omarchy.workspaces`. Set `taskbar.replace` to an empty string to keep the workspace widget. Use `--replace-widget YOUR.ID` to explicitly replace a custom taskbar. The tray requires the original `omarchy.tray` entry and a compatible Omarchy source. The installer patches a private copy and never edits packaged files.

## Edit by hand

The saved selection lives at `~/.config/omarchy-desk/config.json`. A minimal file for a new user is shown below. Merge edits into an existing file to preserve other choices. [JSON Schema](../schemas/config.schema.json) · [Setting reference](features.md).

```json
{
  "schemaVersion": 1,
  "features": {
    "tray.apps": {
      "enabled": true,
      "settings": { "menuMode": "side", "menuSide": "right" }
    }
  }
}
```

Run `./desk plan` and `./desk apply`. Desk saves resolved settings, including defaults, so later changes to profile values do not change prior selections. A missing feature is off. Removing a feature entry by hand forgets its values. Disabling it retains them.

`./desk status --json` reports desired settings. `./desk doctor --json` checks managed files and running native status when IPC is available. If settings have been edited but not applied, review the plan before updating. `./desk rollback` reverses managed writes only, including config writes by the CLI. Keep your own copy before editing by hand.

## What loads

The CLI reads manifests as JSON. It builds application rules and a private Lua options file. The native library is compiled for the selected capabilities and guarded by the Hyprland ABI check. A tray-only installation needs Python, patch and the Omarchy shell tools. It has no compiler requirement. Enabling tabs uses a C++ build and needs a compatible floating workspace. To tune the shared tab settings when only the bundled presets are selected, enable `tabs` as well. The generic class list may be empty.

The shell receives a taskbar widget, a tray clone and a desktop service independently. The desktop service supplies the wallpaper actions and snap overlay even without the taskbar. The taskbar requires the minimize helper to restore stack order. `windows.guides` depends on `windows.snap`. `oled.bar` needs `taskbar`.

## Updating

Use a tagged checkout. Run `git fetch --tags` and `git switch --detach TAG` with the desired published tag. Review `./desk plan`, run `./desk update` and check `./desk doctor`. Changing a profile upstream does not subscribe you to its new features. To compare profiles, read their JSON and the [feature tables](features.md).
