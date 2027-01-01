# Migration, compatibility and recovery

## Before changing a desktop

Back up personal settings and save open work. Use a regular account. Start with `./desk status --json` and `./desk plan`. A read-only plan can run validators and stage plugins in temporary storage. It never writes to the selected home. Inspect `external` before changing an existing desktop.

- **Managed 0.1 installation.** Keep its original installation receipt. Review `./desk plan --json` and use `./desk migrate`. The importer reads literal values from options.lua, the existing taskbar settings, layout, titlebar choices and installed modules. It never executes a user's Lua file to infer preferences. If you have computed expressions, save a copy and supply an explicit [config](configuration.md) before migration. An existing receipt is required. Check `./desk doctor`, then sign out and back in.
- **Manual setup.** Custom taskbars, tray copies, independent native tab loaders and standalone helpers remain external. A custom taskbar requires an explicit replacement ID. A separate desk-tabs loader blocks a second native installation, even if it checks for a particular filename. Do not remove personal modules just to pass this check. Use a clean test login to compare setups. Standalone app or screen-shift receipts keep their own commands.
- **Beta installation.** Review the new release and plan. Use `./desk update` from the selected checkout. `./desk maintain` is reserved for the post-update hook. It rebuilds the native module from the private source copy after Omarchy upgrades. It does not fetch another version or select a new profile.

## Symptoms

| Observation | Check |
| --- | --- |
| New selection saved but windows unchanged | Start a new login. Compare `./desk doctor --json`, `hyprctl configerrors` and `hyprctl plugin list`. The verifier alone cannot prove a native module is running. |
| A build stops after upgrading Hyprland | Check the installed headers and compiler. Review `~/.local/state/omarchy-desk/post-update.log`. Run `./desk update` from a compatible release or remove the affected features. |
| Tray patch does not apply | Keep your original plugin. Check your Omarchy version. Desk refuses to apply an incompatible patch. |
| Custom file conflict | Compare the affected file with your backup. Preserve manual work. Use the config file for managed settings and review a new plan. |
| No tabs | Check exact class, two independent newly opened windows, an Omarchy floating workspace and native module status. Try Foot first. |
| No live preview | Minimized windows and unavailable capture use an icon. Check the Hyprland session and `taskbar.previews`. |

## Undo

Restore minimized windows first. `./desk rollback` reverses the last managed write if the affected files still match. Only one snapshot is kept. Explicit edits to the configuration file, running processes, standalone tools and changes made externally are outside that snapshot. To remove the installation, run `./desk uninstall`. Without a checkout, use `~/.local/share/omarchy-desk/src/desk uninstall`. If the desktop cannot start, run that command from a text console as the same user. Log back in to unload the old components.

Desk uses marked imports in `~/.config/hypr/hyprland.lua`, generated modules under `~/.config/hypr/desk`, Omarchy's user shell settings and plugins, a user workspace layout, and `~/.config/omarchy/hooks/post-update.d/85-omarchy-desk`. Native builds and helper sources are under `~/.local/share/omarchy-desk`. The stacking option adjusts a matching call in Omarchy's workspace code in memory. Desk leaves packaged files alone.

**Private data.** Keep `~/.local/state/omarchy-desk` private. It can contain configuration backups, rollback contents, file hashes, logs and up to 256 app IDs with geometry. The taskbar does not persist preview images or window titles. Personal preferences under `~/.config/omarchy-desk` survive removal. Avoid attaching raw receipts or logs to public issues.
