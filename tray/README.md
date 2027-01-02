# Aplicaciones en segundo plano · Background apps

```sh
./desk plan --enable tray.apps --set tray.apps.menuSide=right
./desk apply --enable tray.apps --set tray.apps.menuSide=right
./desk set tray.apps.menuMode replace
./desk disable tray.apps
```

Haz clic en la flecha para ver las aplicaciones con iconos activos. El clic derecho sobre la flecha conserva los ajustes y los widgets. El modo `side` coloca el menú junto a la lista. `menuSide` acepta `auto`, `left` y `right`. El modo `replace` ocupa el mismo espacio y permite volver. `primaryClick` admite `menu` o `activate`. El clic central conserva la acción secundaria.

Desk stages the patch against a private copy of Omarchy's original tray. It refuses incompatible sources and existing custom replacements. The patch preserves the existing pin and hide controls and never writes to the packaged plugin. [Settings](../docs/features.md) · [Screenshots](../README.md)

## Recuperar iconos · Recover icons

Con la bandeja activada, usa `./desk set tray.apps.recoverIcons true` para recuperar iconos como el de Proton VPN al cargar la barra. Requiere `python-dbus`. Se ejecuta una sola vez por carga y respeta los iconos ocultos. Usa `./desk set tray.apps.recoverIcons false` para desactivarlo.

With the tray enabled, opt in with `./desk set tray.apps.recoverIcons true`. Desk installs `~/.local/share/omarchy-desk/bin/desk-tray-recover` and runs it once after the widget loads. It uses `python-dbus` to register missing active or attention icons that still advertise an `org.kde.StatusNotifierItem-*` service at `/StatusNotifierItem`. Apps without that service or path must register themselves. Hidden icons stay hidden. The default is off. Run `./desk set tray.apps.recoverIcons false` to remove the helper.
