# Changelog

## Unreleased

- Preserves widgets moved ahead of the taskbar or tray when applying unrelated updates.

- Keeps Bambu Studio’s splash at its native size with manual window memory enabled, avoiding black margins and protecting the editor’s saved size and maximization.

- Restores maximized windows during the opening event to prevent a flash at the normal size.

- Adds `windows.memory.manualSize` to remember a floating window’s last manual size across snaps, maximization and relaunches. Closing the app still records whether to open maximized.

- Adds an optional Folio action to create a .txt file by right-clicking a folder or, with `apps.folio.newText.background`, empty space inside it.

- Adds optional Steam controls, header dragging and minimum opening size for the floating XWayland client.

- Fixes Steam and Chromium opening tiled on floating workspaces and causing the previous maximized window to lose its size.

- Adds optional recovery of missing tray icons such as Proton VPN when the bar restarts with `tray.apps.recoverIcons` enabled.

- Fixes taskbar icons for LocalSend and user-installed Flatpaks such as Bambu Studio when the shell cannot find their icons in the current theme.

## 0.2.0-beta.1

- Adds 29 selectable features, Windows, Classic and Minimal profiles, an interactive picker and a JSON interface for agents.
- Introduces class-based tabs for compatible apps beyond the terminal and Folio. An optional desktop ID provides the new-tab action.
- Adds left, right, automatic and replacement menus for background apps. Separates the desktop menu and snap guide from the taskbar.
- Adds app compatibility manifests and personal and community variants. Includes configurable Folio path actions, Bambu Studio controls and scaling, ChatGPT controls, browser routing, media keys and tab button hover states.
- Preserves explicit choices on update, imports managed 0.1 settings, detects manual installations and adds a one-step rollback.
- Includes English and Spanish introductions, generated feature references, screenshots and contribution guidance.

### Beta limits

Tested locally on ARM64, Omarchy 4.6.3, Hyprland 0.57.2, Quickshell 0.3.2 and Folio 0.8.7. Native modules run in the compositor. Test in a separate login. Multi-monitor operation, live thumbnail capture and other architectures need more coverage. Some apps reuse their windows or have incompatible decorations. Manual setups stay external.

## 0.1.0 preview

Floating workspaces, taskbar, snap guides, window history, terminal and folder tabs, titlebar overrides and optional global pixel shift.
