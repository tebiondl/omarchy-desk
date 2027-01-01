# Working with Omarchy Desk

## Configure a desktop

1. Read `./desk status --json`, `./desk list --json` and `./desk describe ID --json`. Preserve external integrations. An empty managed selection does not mean the user has a stock desktop.
2. Select only requested changes. Profiles initialize new installations. Do not use a bare install to add one feature. Use `./desk tabs list` to identify exact classes. Never collect window titles or paste private receipts into a report.
3. Preview and apply the same options. Inspect enabled features, previous values, files, compilation, conflicts and restart guidance. Re-plan on a stale ID. A plan ID is a fingerprint, not a stored command.

```bash
set -euo pipefail
selection=(--enable tray.apps --set tray.apps.menuSide=right)
plan=$(./desk plan "${selection[@]}" --json)
printf '%s\n' "$plan" | jq '{enabled,build,files,warnings,external,restart}'
id=$(printf '%s\n' "$plan" | jq -er .planId)
./desk apply "${selection[@]}" --plan-id "$id" --json
./desk doctor --json
```

4. Check the result. If the native status is offline or pending, explain the login requirement. Never force a logout. Report any remaining limitations. Keep user-owned files out of commits. Never edit packaged Omarchy files.

## Develop a change

Read [CONTRIBUTING.md](CONTRIBUTING.md). Use a temporary HOME and an isolated display. Add manifests under `features/` or `apps/`, keep executable changes in reviewed code and avoid implicit new defaults. Regenerate references with `python3 scripts/catalog-docs.py`. Run `make test` and relevant integration checks. For an existing selection, demonstrate that unrelated changes do not activate the new behavior.
