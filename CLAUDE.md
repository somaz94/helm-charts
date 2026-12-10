# CLAUDE.md — helm-charts

Repo-specific guidance for this Helm chart collection. Assume the global user-level Claude config rules (commit style, push safety, language) already apply — this file only adds conventions unique to this repo.

<br/>

## When adding a new chart

Adding a chart under `charts/<name>/` **requires updating three index files in the same PR**. This is the most frequently missed step:

| File | What to update |
|---|---|
| `README.md` | Append a row to the "Charts" table — chart name (linked to its directory) and a one-line description. The table carries no version column on purpose; released versions live in the Helm repo / OCI tags / GitHub Releases. |
| `SECURITY.md` | Append a row to the "Supported Versions" table. Every chart the repo owner commits to patching must be listed, otherwise the new chart is silently out of security policy scope. |
| `CONTRIBUTING.md` | Only update if the chart introduces a new pattern (e.g. `upgrade.sh` tooling, new helper script). No change needed for plain wrapper charts. |

Run `git status` before every chart-adding commit and confirm `SECURITY.md` and `README.md` are both modified.

Before proposing a new `-cr` chart, check three things: the CR is cluster-singleton infrastructure config (a `Rollout` is not: it belongs in the app's own chart), the upstream chart's current `values.yaml` really does not template it, and the consuming infrastructure actually contains that `kind:`; running the operator is not the same as having its CRs (Decided 2026-07-29).

<br/>

## Chart conventions

### File layout (required)

```
charts/<chart-name>/
├── Chart.yaml                      # apiVersion: v2, kubeVersion: ">=1.25.0-0"
├── values.yaml                     # heavy comments, safe defaults
├── values.schema.json              # JSON Schema draft-07, additionalProperties: false at top level
├── README.md                       # English only (no Korean, no *-en.md siblings)
├── .helmignore                     # add `upgrade.sh` and `backup/` if shipping upgrade.sh, plus `upstream/` if it sets `UPSTREAM_MANIFEST`
└── templates/
    ├── NOTES.txt                   # post-install instructions
    ├── _helpers.tpl                # defines <chart>.labels and <chart>.annotations
    └── *.yaml                      # one file per resource kind
```

### Chart.yaml required annotations

```yaml
annotations:
  artifacthub.io/category: <category>     # networking | monitoring | security | storage | database
  artifacthub.io/license: Apache-2.0
  artifacthub.io/links: |
    - name: Source
      url: https://github.com/somaz94/helm-charts
    # plus upstream doc / source links
  artifacthub.io/prerelease: "false"
  artifacthub.io/changes: |
    - kind: added | changed | deprecated | removed | fixed | security
      description: <one-line change summary>
```

Every `Chart.yaml` `version` bump **replaces** the `artifacthub.io/changes` entries with the ones for that release; never append. The block describes only the version being released (RESET model, `CONTRIBUTING.md`): `make changelog` renders every entry in it with no dedup, so an entry left over from the previous release repeats in the new `CHANGELOG.md` section. History lives in `CHANGELOG.md`.

### values.schema.json conventions

- `additionalProperties: false` at the **top level only** — blocks unknown keys at root, forces callers to use declared paths.
- Escape-hatch blocks (`specExtra`, `podTemplateExtra`, `containerExtra`, `nodeSetExtra`, `<resource>Extra`) must use `additionalProperties: true` so arbitrary YAML passes through.
- Use `$defs` for reusable shapes (`resources`, `metadataBlock`, etc.).

### Template conventions

- `_helpers.tpl` defines `<chart>.labels` (includes standard `app.kubernetes.io/*` labels + `.Values.commonLabels`) and `<chart>.annotations` (merges `.Values.commonAnnotations` with a per-resource extras dict).
- Per-resource metadata override via `.Values.resourceMetadata.<resource>.{labels,annotations}` — consumer can annotate only the ServiceMonitor without polluting the primary CR.
- Every template file is gated by a `.Values.<feature>.enabled` boolean (except the primary CR and `NOTES.txt`).

### README structure

```markdown
# <chart-name>

<one-sentence summary>

## What it deploys         # resource table
## Versioning              # only if appVersion has semantic meaning
## Prerequisites           # k8s version, required operators/CRDs, storageclass notes
## Install                 # OCI registry + Classic Helm repo
## Quick examples          # 3–5 complete, paste-ready examples
## Values reference        # tables by block
## Maintaining this chart  # only if upgrade.sh / make bump flow exists
## License
```

One framing section may precede `## What it deploys` when the rest of the README does not make sense without it — `unity-mcp-server` opens with "Bring your own image" (the chart ships no default image, so a bare install fails to render) and `karpenter-cr` with "Modes" (the mode decides which resources render at all). That is the only sanctioned deviation from the order above; everything else follows it.

Chart-specific extras (`Required values`, `Notes`, `NFS notes`, `Known limitations`) go after `## Quick examples` and before `## Maintaining this chart`.

Add `<br/>` between every `##` and `###` heading. English only — this repo does not have Korean `README.md` siblings.

<br/>

## `upgrade.sh` pattern

Include a chart-local `upgrade.sh` **only** when the chart wraps a third-party component with its own release cadence (e.g. `elasticsearch-eck`, `kibana-eck`). Skip for pure CR-wrapper charts (`nginx-gateway-cr`, `certmanager-letsencrypt`).

`upgrade.sh` must:

- Live at `charts/<chart>/upgrade.sh`, marked executable, gitignored-from-packaging via `.helmignore` (add `upgrade.sh` and `backup/`, plus `upstream/` when it sets `UPSTREAM_MANIFEST`).
- Have a `# upgrade-template: <template-path>` header on line 2 for future aggregator (`check-versions.sh`) discovery. `<template-path>` is the canonical template's path **relative to `scripts/upgrade-sync/templates/`** — e.g. `chart-appversion` for `templates/chart-appversion.sh`, or `helm-charts/external-tracked` for `templates/helm-charts/external-tracked.sh`.
- Be **file-only**: rewrite `Chart.yaml` `appVersion` and `values.yaml` `version`. **Never** call `kubectl`, `helm`, or `helmfile`.
- Ship `--dry-run`, `--version <v>`, `--rollback`, `--list-backups`, `--cleanup-backups`, `--yes`.
- Never prompt with `read -rp`: zsh reads `-p` as "from the coprocess", which aborts the script under `set -e`. Use the canonical body's `prompt_confirm` / `prompt_read` helpers — they print with `printf`, honour `--yes`, and refuse to block when stdin is not a terminal.
- Never put a bare `local NAME` (no assignment) inside a loop: on the second pass the parameter is already set, and zsh's `local` then **prints `NAME=<value>` to stdout**, corrupting the output of any function whose stdout is captured. Declare it once above the loop. bash prints nothing, so this only ever shows up under zsh.
- Do not pipe a still-producing function into `head -1`: the reader exits first, the producer takes SIGPIPE, and `pipefail` + `set -e` turn that into a silent exit 141. Capture the output, then slice it (`${all%%$'\n'*}`).
- `zsh -n` in `make shell-lint` only parses — it catches none of the three above. They need a real run under both shells.
- Back up to `backup/<timestamp>/` before writing. Keep `KEEP_BACKUPS` (default 5).
- When `templates/rbac.yaml` re-implements an upstream raw manifest, set `UPSTREAM_MANIFEST` and commit the `upstream/<file>` snapshot it writes; `make validate` then fails on RBAC drift (`scripts/validate/check-upstream-rbac.sh`).
- Reset `annotations.artifacthub.io/changes` to a single `- kind: changed` `Bump appVersion ...` entry on successful bump (replace, never append).
- **Not** mirror `appVersion` into `Chart.yaml` `version` — chart SemVer stays under maintainer control via `make bump`.

For sibling-dependent charts (e.g. `kibana-eck` needs Kibana ≤ Elasticsearch), read the sibling's `values.yaml` directly — never query a cluster. When latest exceeds the sibling, cap to the newest GA at or below it rather than refusing to move; never substitute an explicitly requested `--version`, and never downgrade below the chart's current version.
- Anything the `fetch_ga_versions` python filters read from the environment (`MAJOR_PIN`, `GITHUB_TAG_PREFIX`) must be **exported**, not passed as a command prefix on one call. Every walk-down helper calls that function too, and an unexported pin makes them search unpinned — a 9.x chart will happily propose an 8.x release.

<br/>

## Versioning

- `Chart.yaml` **version** → chart's own SemVer. Bumped by maintainer via `make bump CHART=<name> LEVEL=patch|minor|major` for template or schema changes.
- `Chart.yaml` **appVersion** → the version of whatever the chart wraps. For pure CR-wrapper charts this is arbitrary (e.g. `"1.0.0"`); for charts wrapping a versioned component it tracks upstream and is bumped by `upgrade.sh`.
- `values.yaml` **version** (when present) → injected into the rendered CR's `spec.version`. Defaults to `appVersion`; consumer may override.

<br/>

## Validation before commit

```bash
make lint CHART=<name>           # helm lint
make template CHART=<name>       # helm template smoke render
make ci                          # full CI locally (helm lint + ct lint + helm template + kubeconform)
make ct-lint ALL=1               # ct lint every chart, not just the changed ones
```

`ct lint` defaults to **changed-charts detection**, so the `ct-lint` step of `make ci` lints *nothing* on a clean tree — unlike `lint` / `template` / `validate`, which always cover all charts. Use `ALL=1` when you want full ct coverage.

`ct` validates maintainers by requesting `https://<git-remote-host>/<name>`. A multi-account SSH alias remote (`git@github.com-<account>:…`) is not a resolvable host, so `make ct-lint` detects that and skips just this check, printing a NOTE. CI checks out over HTTPS and still validates maintainers there.

<br/>

### Every template must be reachable from a `ci/` fixture

`make template` / `make validate` render **each** `charts/<name>/ci/*.yaml` as its own case (matching `ct lint`) and `make validate` then fails on anything kubeconform could not check. A template that no fixture ever enables is silently untested — it can break without turning CI red.

So when adding a template gated on a new `*.enabled` flag:

- turn the flag on in `charts/<name>/ci/install-values.yaml`, **or**
- add a second fixture (`ci/<scenario>-values.yaml`) when the scenario contradicts the first — `keycloak-cr` needs this because it rejects `httproute.enabled` and `ingress.enabled` together.

Fixtures are excluded from the packaged tarball via each chart's `.helmignore` (`ci/`) — verify with `helm package` if you add a chart.

If the template emits a **custom resource**, `make validate` will fail with `undeclared skip` unless a schema exists for that kind. Vendor one with `scripts/validate/vendor-crd-schema.sh <upstream-crd-url>`, or declare it in `scripts/validate/allowed-skips.txt` when no CRD is obtainable. See [`scripts/validate/README.md`](scripts/validate/README.md).

<br/>

## Release mechanics

Releases are fully automatic — merging a `Chart.yaml` `version` bump to `main` triggers `release.yml`, which:

1. Packages changed charts via `chart-releaser-action`
2. Creates a GitHub Release tagged `<chart>-<version>`
3. Updates the `gh-pages` `index.yaml` (serves `https://charts.somaz.blog`)
4. Pushes the OCI artifact to `ghcr.io/somaz94/charts/<chart>`

Never tag releases manually; never push to `gh-pages` manually.

<br/>

## Things that live elsewhere

- **Commit style, push safety, conventional commits** — the global user-level Claude config
- **Korean vs English rules** — this repo is English-only (README.md is the only doc, no `README-en.md` siblings)
- **Sensitive value sanitization** — this is a public repo; there should be nothing to sanitize. If you see a real internal domain/token in a PR, reject it.
