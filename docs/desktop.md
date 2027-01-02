# Desktop behavior

![Context menu and snap guide in the test fixture](desktop.png)

The test fixture shows both surfaces at once. In everyday use, right-click empty wallpaper for the menu or drag a window for the guide. The menu can create a folder, open Files or a terminal, switch wallpaper or theme, or show settings. It uses xdg-open and, when available, xdg-user-dir. Choose the visible actions and their order with `desktop.menu.actions`. The background double-click is independent.

## Windows

- Explicit layouts on individual workspaces win over the floating default. Arrow keys keep directional focus on tiled workspaces. True fullscreen, PiP and pinned windows have their own behavior.
- On floating workspaces, regular app windows follow the workspace layout from the first frame, even when Omarchy normally tiles them. This includes Chromium and the main Steam client. Steam's friends list, dialogs and games retain their own rules.
- Click an exposed window to raise it. Hyprland has one native maximized slot per workspace. Desk keeps covered maximized windows at work-area size and transfers the slot when activated. Tools reading the native fullscreen flag may report a covered window as unmaximized.
- Snap to a side and press Super + Up or Down to select a quarter. Repeat from a quarter to restore free size. Drop a snapped window away from the edge to restore its previous size. Manual resizing clears the old snap on the next placement. Resize grips and magnetic edges are separate features.
- The taskbar opens pinned launchers, focuses windows and restores minimized windows on click. Middle-click requests a normal close. Shift-click Files or Terminal to launch another window. Live previews fall back to icons when capture is unavailable.
- Window memory records the primary normal window per app class. Dialogs and independently floated windows are excluded. Position, size and maximization can be switched independently. With `size` and `manualSize` enabled, Desk saves the normal size on release after a pointer resize. Maximizing, snapping or opening on a smaller screen preserves that size. With `maximized` enabled, closing the main window updates its maximized state independently. True fullscreen is excluded. Desk keeps up to 256 class names and their geometry in `~/.local/state/omarchy-desk/windows`. Run `./desk disable windows.memory` to stop saving and restoring them.

## Input

`input.media` is opt-in. Get the target keyboard name from `hyprctl devices`. Set `mediaDevice` for the full F1–F12 row and use Super with each F key for the original key. The row handles displays, emoji, brightness, keyboard light, mute, volume, microphone, playback, apps and screenshots. `volumeDevice` selects F7/F8 on a second keyboard. `launchDevice` handles a separate XF86Launch2 key. Leave device names empty if unused.

## OLED

`oled.bar` can dim the horizontal bar to 78% and move contents by up to two logical pixels horizontally and one vertically. The default interval is four minutes. Hover restores full opacity and pauses movement. When the shared row cannot be found, only the task list changes.

`oled.screen` uses a final screen shader on all outputs. It requires GLES 3.2 and cycles between nine positions up to one physical pixel from center. A shifted frame trims an edge and leaves a black edge opposite it. Touch coordinates stay fixed. Desk skips an occupied shader slot and stops cycling if another shader takes over. The global import pauses bar movement while keeping dimming available.

Compositing the cursor, disabling direct scanout and repainting more of the screen can increase power consumption. Compare video playback and battery life on your own hardware. This cannot prevent burn-in. Keep idle power-off enabled. Desk leaves lock and screensaver timeouts alone.
