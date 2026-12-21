# Changelog

All notable changes to this chart will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [v0.2.9] - 2026-12-21

### Changed
- Bump appVersion from 26.8.2 to 26.8.3 (refresh templates/crd-*.yaml from upstream)

## [v0.2.8] - 2026-11-09

### Changed
- Bump appVersion from 26.8.0 to 26.8.2 (refresh templates/crd-*.yaml from upstream)

## [v0.2.7] - 2026-10-16

### Removed
- Drop Role/keycloak-operator-role and its RoleBinding, which upstream removed in 26.7.1; the ClusterRoles already grant all of its rules except batch/jobs update, which upstream dropped too. resourceMetadata.role is now ignored but stays in the schema so existing values still install

## [v0.2.6] - 2026-10-16

### Fixed
- Grant keycloakcontroller-cluster-role the configmaps get/list/watch, pods list and pods/log get rules upstream moved there in 26.7.1; with rbac.useClusterBindings=true, operator 26.8.0 failed every reconcile in watched namespaces with a 403

## [v0.2.5] - 2026-10-05

### Changed
- Bump appVersion from 26.7.4 to 26.8.0 (refresh templates/crd-*.yaml from upstream)

## [v0.2.4] - 2026-09-21

### Changed
- Bump appVersion from 26.7.3 to 26.7.4 (refresh templates/crd-*.yaml from upstream)

## [v0.2.3] - 2026-09-07

### Changed
- Bump appVersion from 26.7.2 to 26.7.3 (refresh templates/crd-*.yaml from upstream)

## [v0.2.2] - 2026-08-24

### Changed
- Bump appVersion from 26.7.1 to 26.7.2 (refresh templates/crd-*.yaml from upstream)

## [v0.2.1] - 2026-08-10

### Changed
- Bump appVersion from 26.7.0 to 26.7.1 (refresh templates/crd-*.yaml from upstream)

## [v0.2.0] - 2026-07-13

### Added
- KeycloakOIDCClient and KeycloakSAMLClient CRDs plus their controller ClusterRoles, RoleBindings, and watch-namespace env vars (new in operator 26.7.0).

### Changed
- Bump appVersion from 26.6.4 to 26.7.0 (refresh CRD templates from upstream).

## [v0.1.7] - 2026-07-06

### Changed
- Render the Deployment annotations through the shared keycloak-operator.annotations helper instead of an inline merge (no change to rendered output).

## [v0.1.6] - 2026-06-29

### Changed
- Bump appVersion from 26.6.3 to 26.6.4 (refresh templates/crd-*.yaml from upstream)

## [v0.1.5] - 2026-06-15

### Changed
- Bump appVersion from 26.6.2 to 26.6.3 (refresh templates/crd-*.yaml from upstream)

## [v0.1.4] - 2026-05-25

### Changed
- Bump appVersion from 26.6.1 to 26.6.2 (refresh templates/crd-*.yaml from upstream)

## [v0.1.3] - 2026-05-04

### Fixed
- Quote artifacthub.io/changes descriptions so chart-releaser/ArtifactHub linter accepts the prior release content (unquoted form failed annotation validation).

## [v0.1.2] - 2026-04-30

### Changed
- Sync upgrade.sh from canonical helm-charts/external-tracked template (RESET annotation model + JSON dry-run schema v1).

## [v0.1.1] - 2026-04-30

### Added
- rbac.useClusterBindings option (default false) to bind keycloakcontroller-cluster-role and keycloakrealmimportcontroller-cluster-role via ClusterRoleBinding instead of in-namespace RoleBinding. Required for any cross-namespace watchNamespaces value because RoleBindings only grant their bound rules within their own namespace, so the operator silently 403s on list/watch in other namespaces otherwise.

### Changed
- Documented the correct Quarkus Operator SDK constants for watchNamespaces — JOSDK_WATCH_CURRENT (own ns) and JOSDK_ALL_NAMESPACES (cluster-wide). The previous JOSDK_WATCH_ALL example was not a valid constant and the operator interpreted that string as a namespace name, returning 403 on startup.
