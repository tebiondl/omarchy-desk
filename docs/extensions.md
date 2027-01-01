# Personal variants and community integrations

A variant is a named set of changes to one official app integration. You can keep it private or contribute it. No network service or arbitrary script loader is required.

1. Find the integration with `./desk apps --json`.
2. Create `~/.config/omarchy-desk/variants/my-folio.json` with the following content.

```json
{
  "id": "local/my-folio",
  "extends": "desk/folio@1",
  "author": "Local user",
  "features": {
    "apps.folio.tabs": { "enabled": true },
    "apps.folio.path": {
      "enabled": true,
      "settings": { "blankClick": false, "keyword": "console" }
    }
  }
}
```

3. Review the variant and apply it.

```sh
./desk variants --json
./desk plan --variant local/my-folio
./desk variant local/my-folio
```

Desk copies the variant's declared feature entries into your settings and records the selection per app. Unmentioned features stay as they were. A second selection for the same app supersedes the first label. Settings can be customized afterwards. Editing the variant file or updating the repository does not automatically reapply it. `./desk variant desk/folio` resets that app's managed switches to off. Use rollback to return to the exact previous selection.

For a new app that only needs tabs, use `./desk tabs add CLASS` and optionally `--launcher DESKTOP_ID`. No pull request is needed. To contribute a reusable variant, see [the sample](../apps/folio/variants/compact.json) and use the `community/` prefix. A new app integration with behavior beyond the current catalog needs a reviewed implementation and tests. External code is never loaded from the local variants folder.

**En español.** Copia el ejemplo en la ruta indicada, elige un nombre bajo `local/` y conserva la versión de la base oficial. Puedes compartir el JSON sin enviar tu configuración personal. Para proponerlo en el repositorio, cambia el prefijo a `community/` y sigue la [guía de contribución](../CONTRIBUTING.md).
