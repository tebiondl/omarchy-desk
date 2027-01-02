# Checking Omarchy Desk

## Automated tests

| Command | Prerequisites | Scope |
| --- | --- | --- |
| `make test` | Linux, Bash, Make, C++20, Python 3.10+, Lua 5.4+ and luac | Snap geometry, tab detachment boundaries, mocked Lua events, config merging, rollback, safety checks, folders and translations |
| `make test-tabs` | Qt 6 Quick Test, C++20 and PangoCairo | Render the strip at 150% scale, check hit targets, reordering and pointer offsets, and verify button counts when group metadata arrives late or tabs split. |
| `./tests/folio-cmd` | Folio, Qt 6 Quick and Test, C++20 and pkg-config | Install in a temporary home, create a text file in the selected folder’s column, check that files omit the action, test path clicks in both panes, breadcrumb and arrow navigation, search and terminal arguments in offscreen Folio and remove the extension. |
| `make check` | Omarchy build dependencies and Qt 6 Quick Test | Portable tests, native build, manifest validation, installation in a temporary home, simulated update recovery, Hyprland config verification and removal |
| `make test-oled` | Omarchy, Hyprland headers, C++20, Qt 6 Quick Test, Mesa EGL and GLES 3.2 | Link all nine shaders with Hyprland's vertex shader, compare every output pixel at 1920×1200 and verify the bar, hover and fallback in offscreen Qt. |
| `make render` | Omarchy, Sway, QtTest, Foot and Grim | Renders the widget, translations and snap guide on a private headless display. A stationary pointer must open one preview card while terminal metadata refreshes every 65 ms. |

The render fixture injects a guide rectangle and adapts Sway toplevels to the widget model. The output lives under build/. Sway exercises the icon fallback. Live window capture uses [Quickshell ScreencopyView](https://quickshell.org/docs/v0.2.1/types/Quickshell.Wayland/ScreencopyView/) with a Wayland toplevel and requires Hyprland's toplevel export protocol.

## Window size and maximization

On XWayland with manual size memory enabled, launch Bambu Studio 2.9 with another maximized window behind it. At 150% with unscaled XWayland and GDK_SCALE=1, check that the splash is centered at 320 × 320 logical pixels with no black margins. Check the splash separately from the editor, which can still flash white and black while loading Home and initializing OpenGL. Resize the editor, maximize with Bambu's own button, close and reopen. Only the editor should maximize. Restore and verify its size, then close and reopen without maximizing. The splash must leave the editor's saved state intact in both cases.

With opening animations enabled, reopen a saved maximized window over another maximized app. Check that the first visible frame fills the work area. In an isolated Wayland test client the first nonzero size sent after mapping should be the maximized size. Restore the window and verify the saved dimensions. Repeat with a single terminal tab and with no other window open.

Enable `windows.resize` and `windows.memory` with `manualSize`, `size` and `maximized` on and `position` off. Drag an outside edge, maximize, close and reopen. Restore the maximized window and check its exact previous size. Repeat with Super + right-drag, snap to one side, close and reopen. Expect the last manual size without maximization. Repeat with another app maximized behind it and with a tab group. Confirm that an unrelated app and a secondary dialog retain their own geometry.

## Window stacking checks

On a floating workspace with `windows.stacking` enabled, maximize ChatGPT and launch Steam. Check that the main Steam window floats and that returning to ChatGPT fills the work area. Repeat with Chromium and with each client starting maximized. Check the size of Steam's friends list and repeat on an explicitly tiled workspace to confirm that its layout still wins.

1. Maximize A and open B already maximized. Capture the first frame when B opens and again when switching back to A. Both should fill the work area immediately. In `hyprctl -j clients`, check the covered window’s size, its disabled input above fullscreen and its `desk-max-behind` tag.
2. With A in front, open a small C near a corner. Activate B and restore it manually. Expect A, C and B, back to front, with B focused. Click the exposed content of each in turn. Minimize B while C is directly below it but outside B’s center. C should get focus.
3. Alternate quickly, minimize both maximized apps and bring them back in reverse order. Manually restore each to check the original bounds. Enter and leave fullscreen. Repeat with a tabbed window, changing and closing the selected tab while maximized.

## Live Folio checks

1. Open two different paths with `folio`. Select the first, then press **+**. Expect three folder tabs with the new one last, one task button and unchanged window geometry. Enter a directory and verify the active tab label changes.
2. Drag the first tab to the end and then below the strip. Verify the detached window keeps its floating size and grab point. Repeat from a maximized window and verify the remaining group stays maximized. Rejoin and close one background tab.
3. Drop a folder tab on a terminal strip and a terminal tab on a folder strip. Both groups must stay separate. Check previews and file pickers too. Minimize Files, then use Super + E or Shift-click Files to append a tab to the restored group.

## Live terminal checks

Verify that the first regular window has a single centered header. Move it off center and click **+**. Check the client coordinates and size before and after the new tab opens. Check a narrow window, titles that need ellipses, scrolling, the per-tab close button and canceling a close by releasing outside it. Double-click empty space to maximize and restore. Verify a detached tab keeps its own header.

1. Open Foot three times using Super + Enter, Shift-click and the desktop menu. Expect three tabs and one task button. Select the first and open a fourth. It should appear last without moving the window. Check the working directory of the shell opened from the desktop menu.
2. At 150% scale, check the rounded top corners and the flush join with the terminal content. Run a counter in one tab. Drag it from first to last and back, moving up to 20 logical pixels beyond the strip. The order should change while dragging, with one task button throughout.
3. Pull the tab down more than 20 logical pixels into the terminal content. Expect a separate window, a second task button and an uninterrupted counter. The pointer should stay over the same spot on the tab. Release it and check that the windows stay separate.
4. Grab empty space next to the detached tab and drop the window on the original tab strip. Expect two separate windows. Repeat with a compositor move binding. Now grab the tab itself and drop it on the original strip. Expect one button again. Repeat detachment above the strip and past each end. At 150% scale the 20-pixel margin corresponds to 30 physical pixels.
5. With two separate windows, focus each before opening another shell and check which group receives it. Try a maximized and a minimized host, a different workspace, and opening an unrelated GUI or dedicated TUI while a group is focused. Reloading the config should preserve detached sessions.
6. Close a background tab, then close the selected tab with `exit`. Both should disappear immediately. Closing the last tab should still use the normal window animation.

## Window and tab drops

With two Foot sessions grouped, open an unrelated application such as ChatGPT. Drag its title bar onto the terminal strip and release. Repeat over the terminal content. The other app must stay independent and the terminal must retain both tabs and its custom controls. Try a second terminal app with a different app ID. Dropping its tab on Foot must leave both windows separate. Verify that a subsequent Foot tab drop still works and that a group locked before the test stays locked.

## Per-app titlebars

Open two instances of an app with Omarchy titlebars. Right-click a running task button and enable **Hide Omarchy titlebar**. Check both windows, an unrelated app and a newly opened instance. Verify that only the matching class loses its extra header and the app’s own controls stay visible. Run `desk-titlebar list`, reload Hyprland, then restore the default with `desk-titlebar show CLASS`. Check the switch again. Confirm that middle-click and Shift-click still work and the menu dismisses on outside click.

With a disposable Linux ChatGPT profile, hide the Omarchy titlebar and verify all three corner buttons. Maximize and restore, minimize and return from the taskbar, then press close and release outside. Confirm the window stays open. Press and release on close to request a normal shutdown. Check fullscreen, dialogs and disabling the override.

With the Bambu Studio Flatpak on XWayland, hide the Omarchy titlebar. Check the three native buttons, including canceling a close by releasing outside. Drag the blank header, check for flicker and double-click to maximize and restore. Verify File, Save, Undo, the navigation tabs and dialogs still receive normal input. Hover over Preview and Calibration in both maximized and restored windows. Each tooltip should fit its label, appear near the pointer and disappear when the pointer leaves. The main window should retain focus. Repeat at GTK scales 1 and 2 on a display large enough for each minimum size. Show the Omarchy titlebar again and check that Desk releases the client controls.


With Steam controls enabled, test a disposable XWayland client of class `steam` with the main Steam window rule, a minimum of 1515 × 900 and 2× UI on a 150% monitor. Hide the extra titlebar. Check a minimum of 1010 × 600 logical units where space permits, the three rightmost 64-pixel cells, release outside to cancel, and dragging from the blank header before and after maximizing. Verify the menus and account area receive clicks, the friends list is unaffected, and showing the extra titlebar restores normal input.

## Live OLED checks

Run `./desk pixel-shift on`, then `hyprctl reload` and `hyprctl configerrors`. Compare `./desk pixel-shift status` twice, just over four minutes apart. Check the physical edge and a stationary line in a window, pointer alignment, small scrolling updates, fullscreen playback, sleep and multiple outputs. A screen capture may be taken before the final shader. Check for renderer warnings, then compare power use under the same workload with `./desk pixel-shift off`. Verify that the previous cursor, shader, damage and scanout settings return on reload.

## Before a stable release

Use a disposable Omarchy login with a matching Hyprland package and headers. Save open work. Run the tests above, install, sign out and back in, then run `./desk doctor`, `hyprctl configerrors` and `hyprctl plugin list`. Check that omarchy-desk is loaded. A valid Lua configuration alone cannot verify the plugin ABI or event handling.

1. Open a file manager, maximize it, then open a second window and a modal dialog. The first window should remain maximized. Close the dialog and move the second window normally.
2. With a terminal over a maximized browser, click the exposed browser content. Check that the browser covers the terminal, then reactivate the terminal from the bar. Repeat with a pinned window and verify it stays visible. Maximize two overlapping apps in turn. Alternate between them, minimize and restore both, and enter and leave fullscreen. A manual restore should keep the app at its normal size.
3. Drag a normal window along each side, all four corners and the top edge. Check that the guide disappears on release. Detach it, resize manually and repeat with a fixed-size dialog. Test negative origins, fractional scaling and reserved bars on a second monitor.
4. Exercise every shortcut in the README. Check that arrows move focus on tiled workspaces. Try a video in fullscreen and a picture-in-picture window.
5. Hover over a running clock or video in the taskbar. Confirm the thumbnail updates and stops when the pointer leaves. Check the close button, the minimized fallback and lock/unlock. Change the system default browser and check its launcher and icon.
6. Move and resize the main app window, close and reopen. Repeat with a smaller screen and verify the titlebar is reachable. Secondary windows should retain their own geometry.
7. Open the desktop menu on each monitor and near screen corners. Try Escape, outside clicks, two consecutive folder creations, opening a terminal and the settings actions.
8. Change an unrelated shell setting, run `./desk update`, restore all minimized windows and run `./desk uninstall`. Log back in and verify the previous layout, dock and unrelated setting survived.

## Optional app settings

1. Check `./desk apps` in a fresh account and toggle each titlebar preset independently. Check the taskbar menu reflects each choice.
2. With Zen selected in Omarchy, enable `./desk apps browser on`. Verify `omarchy-cmd-default-browser` and `xdg-mime query default x-scheme-handler/https` agree. Turn it off and compare the original MIME file.
3. Enable `./desk apps bambu-scale auto` and open Bambu Studio from the desktop. On a 1920 × 1200 display at 150% with unscaled XWayland and a 40-unit bottom bar, expect GDK_SCALE=1 and GDK_DPI_SCALE=1.30. Check Device and Prepare, maximize and restore, and test file forwarding from Folio. Repeat with a fixed factor and then disable scaling. Confirm the original Flatpak launcher and any prior overrides remain intact.

## Modular beta checks

Run `./tests/modular` on Omarchy to test tray-only installation, changing menu mode, rollback, exact class matching, the Windows profile, repeat updates and removal. The tray test uses `dbus-run-session`, `python-dbus` and `python-gobject` to simulate surviving apps across two offscreen Quickshell starts. `make check` includes it. Run `python3 scripts/catalog-docs.py --check` for generated references.

In a separate Hyprland session, enable the generic tabs feature with two classes containing different IDs. Give one a desktop launcher. Open two windows per class and an unrelated window. Expect two disjoint groups, two buttons for those groups and an independent unrelated window. Check the + button only where configured. Drag between mismatched classes and verify the drop is rejected. Test detaching, closing, a fresh login and switching off the feature.

For the tray use inactive, hidden and active test icons, with and without menus. Exercise left, right, automatic and replacement modes, including Back, switching apps, dismissal, an item disappearing while selected, a narrow output and both horizontal bar positions. Check the original pin and hide state after removal.

For migration, use a temporary home with a prior checkout. Disable file tabs and desktop keys, migrate, verify terminal tabs remain enabled and run update twice. Compare shell.json and hyprland.lua byte for byte with their pre-install versions after removal. A manual native tabs loader, a custom taskbar and a custom tray must survive a rejected installation untouched.
