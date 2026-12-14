# Changelog

All notable changes to this chart will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [v0.3.7] - 2026-12-14

### Changed
- Bump appVersion from 9.5.7 to 9.6.0

## [v0.3.6] - 2026-11-30

### Changed
- Bump appVersion from 9.5.6 to 9.5.7

## [v0.3.5] - 2026-11-09

### Changed
- Bump appVersion from 9.5.5 to 9.5.6

## [v0.3.4] - 2026-10-12

### Changed
- Bump appVersion from 9.5.4 to 9.5.5

## [v0.3.3] - 2026-09-21

### Changed
- Bump appVersion from 9.5.3 to 9.5.4

## [v0.3.2] - 2026-09-16

### Changed
- The single-node example now uses auto_expand_replicas 0-1 instead of pinning number_of_replicas to 0, so a replica is restored automatically when a second node joins

## [v0.3.1] - 2026-09-16

### Changed
- Document that stackConfigPolicy requires an ECK Enterprise licence; on a Basic licence the CR renders but the operator applies nothing

## [v0.3.0] - 2026-09-16

### Added
- Optional StackConfigPolicy resource for declarative index templates, cluster settings, ILM/SLM policies, ingest pipelines and security roles; the resourceSelector defaults to this chart's own cluster so it never matches everything
- volumeClaimDeletePolicy, so the data PVCs can be kept when the Elasticsearch resource is deleted instead of being removed with it
- revisionHistoryLimit and remoteClusterServer as named values, plus nodeSets[].zoneAwareness for topology-aware scheduling and shard allocation awareness

## [v0.2.0] - 2026-09-16

### Added
- sysctlInitContainer.sysctls map so the init container can manage any node sysctl, not only vm.max_map_count

### Changed
- Raise the default vm.max_map_count from 262144 to 1048576, matching Elastic's current documented requirement

### Fixed
- The sysctl init container no longer lowers a node that is already tuned above the desired value; it now applies a floor and only raises, since the write is node-level and outlives the pod

## [v0.1.16] - 2026-09-07

### Changed
- Bump appVersion from 9.5.2 to 9.5.3

## [v0.1.15] - 2026-08-24

### Changed
- Bump appVersion from 9.5.0 to 9.5.2

## [v0.1.14] - 2026-08-10

### Changed
- Bump appVersion from 9.4.3 to 9.5.0

## [v0.1.13] - 2026-07-13

### Changed
- Exclude ci/ from the packaged chart via .helmignore (CI-only values, matching ghost/unity-mcp-server).

## [v0.1.12] - 2026-07-06

### Changed
- Housekeeping: stop tracking upgrade.sh backup snapshots in git (no change to the packaged chart).

## [v0.1.11] - 2026-07-06

### Changed
- Bump appVersion from 9.4.2 to 9.4.3

## [v0.1.10] - 2026-06-01

### Changed
- Bump appVersion from 9.4.1 to 9.4.2

## [v0.1.9] - 2026-05-18

### Changed
- Bump appVersion from 9.4.0 to 9.4.1

## [v0.1.8] - 2026-05-11

### Changed
- Bump appVersion from 9.3.4 to 9.4.0

## [v0.1.7] - 2026-05-04

### Changed
- Bump appVersion from 9.3.3 to 9.3.4

## [v0.1.6] - 2026-05-04

### Fixed
- Quote artifacthub.io/changes descriptions so chart-releaser/ArtifactHub linter accepts the prior release content (unquoted form failed annotation validation).

## [v0.1.5] - 2026-04-30

### Changed
- Add ci/install-values.yaml for kubeconform/chart-testing CI coverage; sync upgrade.sh from canonical chart-appversion template (RESET annotation model + JSON dry-run schema v1).

## [v0.1.4] - 2026-04-30

### Added
- Initial release. Elasticsearch ECK CR with nodeSets[] array, optional elastic-user Secret, HTTPRoute, BackendTLSPolicy, PodDisruptionBudget and ServiceMonitor.
- `caConfigMapName` helper restored in `_helpers.tpl`. `_helpers.tpl` comments clarify the ConfigMap source-of-truth relationship.

### Changed
- BREAKING for non-NGF Gateway implementations. BackendTLSPolicy now references the ECK-managed Secret `<name>-es-http-certs-public` directly via `caCertificateRefs`, eliminating the `lookup`-based CA ConfigMap copy. `helm diff` / `helmfile diff` now render deterministically. Migration: NGINX Gateway Fabric users — no action. Gateway API Core-only implementations (which do not support Secret kind in caCertificateRefs) — set `backendTLSPolicy.caCertificateRef.kind: ConfigMap` and provision the ConfigMap out-of-band (e.g. via Reflector or External Secrets).

### Removed
- Unused `elasticsearch-eck.resourceLabels` helper in `_helpers.tpl`. Dead code since 0.1.0 — templates use inline `with .Values.resourceMetadata.<key>.labels`. Pure refactor, zero functional change.
- The auto-generated `<name>-ca` ConfigMap and the `caConfigMapName` helper. Existing installs will leave an orphaned ConfigMap — safe to delete manually once BackendTLSPolicy is reconciled against the Secret.

### Fixed
- Correct artifacthub.io/category to `monitoring-logging` (was `monitoring`, rejected by ArtifactHub).
- DO NOT USE 0.1.3 — NGINX Gateway Fabric rejects `type: Opaque` Secrets for `caCertificateRefs`, so the 0.1.3 default (`kind: Secret`) breaks BTP resolution against ECK (which ships Opaque Secrets). 0.1.4 reverts to the 0.1.2 behavior: `caCertificateRef.kind: ConfigMap` with chart-rendered CA ConfigMap via `helm lookup`. The `caCertificateRef` values block is retained for advanced consumers — `kind: Secret` + `type: kubernetes.io/tls`, or consumer-managed external ConfigMap via `name: <custom>`. README documents the helm-diff lookup limitation as a known trade-off.
