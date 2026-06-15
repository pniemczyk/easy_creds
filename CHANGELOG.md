# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.0.1] - 2026-06-15

### Added

- Static documentation site under `docs/` (GitHub Pages): overview, getting
  started, CLI & rake reference, TUI navigator, 1Password sync, local overlay,
  configuration, templates, and Rails integration.
- `documentation_uri` metadata pointing at the published docs site.

## [0.1.0] - 2026-06-15

First public release, extracted and generalized from fishme/backend
`lib/credentials_op_sync`.

### Added

- `EasyCreds::Overlay.apply!` now accepts either a Rails application
  (`apply!(Rails.application)`, the form the installer-generated initializer
  emits) or the explicit `apply!(creds, root, env)` triple. Previously the
  installer-written initializer passed a single argument to a 3-arity method,
  which raised `ArgumentError` at boot.
- Test suite ported from `credentials_op_sync`: `CredentialsIO`,
  `Providers::OnePassword`, the local overlay actions, and a dedicated
  `overlay_test` that locks both `apply!` call forms.

- Interactive TUI (sync, push, pull, init, edit, editor, local overlay management).
- 1Password CLI provider (`EasyCreds::Providers::OnePassword`) over the
  `op://<vault>/<env>/<field>` URI scheme.
- Standalone mode — works outside a Rails project.
- Onboarding wizard (`easy_creds init`, `easy_creds onboard`).
- Bundled templates: `rails-fullstack`, `rails-api`, `microservice-minimal`.
- Thor CLI entrypoint (`easy_creds` binary).
- Doctor command for health checks.
- Rails integration via Railtie (`credentials:sync`, `easy_creds:install`,
  `easy_creds:onboard`).
- **Rails-derived value generation with fallback** — inside a Rails project the
  init navigator generates `secret_key_base` / `devise_secret_key` / `crypt_secret`
  via `rails secret`, and the three `active_record_encryption.*` keys via
  `rails db:encryption:init`. Falls back to `SecureRandom` when the shell-out
  fails or when run standalone. This matches the behavior of the original
  `credentials_op_sync` tool.
- Provider audit logging to `log/easy_creds.log` when running inside a project.

[0.1.0]: https://github.com/way2do-it/easy_creds/releases/tag/v0.1.0
