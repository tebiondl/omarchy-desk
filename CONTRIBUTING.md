# Contributing to Omarchy Desk

Choose the smallest change that serves the user.

| Goal | Contribution |
| --- | --- |
| Change placement, click policy or appearance | A typed setting on the existing feature |
| Add behavior that makes sense independently | A feature with its own switch and reversible changes |
| Customize an existing app | A [declarative variant](docs/extensions.md) |
| Support an app with unique behavior | An app manifest, a focused implementation, compatibility notes and tests |

## Feature checklist

1. Copy the shape of [tray.apps](features/tray.apps/manifest.json). Give the feature a stable ID, schema version, English and Spanish names, a supported engine, dependencies and settings with explicit defaults. Add a brief user guide with an example and reversal. A manifest by itself does not implement a feature.
2. Resolve and validate data in `desk_core/catalog.py`. Wire the selected behavior in `desk_core/runtime.py`, `shared.py` and `install.py` as appropriate. Reuse shared engines in `hypr/`, `native/` and `plugin/`. Document new system prerequisites and every file touched. Keep changes inside the user's home. Use the transaction layer for writes.
3. Keep the feature off unless explicitly selected. When adding settings to an existing feature, default to the old behavior for existing installations or add an explicit migration. Preserve user overrides and unrelated settings. Expose conflicts instead of silently overriding them.
4. App integrations live in `apps/APP/manifest.json`. Record exact classes, tested versions, source, limitations and the author. Bundled variants live in `apps/APP/variants/` and use `community/name`. Maintainers can promote accepted contributions to the official Desk catalog with credit. The catalog is data only. Do not download or automatically execute submitted scripts.
5. Regenerate the schema and option tables with `python3 scripts/catalog-docs.py`. Update both landing pages when the user workflow changes and include a changelog entry. Match translation keys in both languages.
6. Run `make test`. On Omarchy, run `make check`, `make test-oled`, `./tests/folio-cmd` and `make render` where relevant. Include a test for installing only your change, disabling it, migrating old settings and applying the same update twice. See [testing](docs/testing.md).

Pull requests should describe visible behavior, affected modules, compatibility, how to undo and what was tested. Include screenshots for visual changes. Use a disposable session and remove private paths, titles, application data and identifiers. Keep source and test assets under the project's [license](LICENSE).
