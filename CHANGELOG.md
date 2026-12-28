# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [0.6.0]

### Added

- `--simple-app` option for `mix dala.new` to generate a minimal skeleton app
  (App + Home screen showing "Đà Lạt") with no extra demo screens, demo data
  modules, or ML starter. Works for native and `--liveview` projects.
- `--no-ml` option to disable the machine-learning starter for non-simple
  projects (ML starter is enabled by default).
- Default ML starter template: app startup calls `Dala.ML.setup()` and
  generates an ML screen/page that demonstrates a Burn flow via public
  `Dala.ML`/`Dala.ML.Burn` APIs with visible status/output.

### Changed

- **BREAKING:** Generated native and LiveView projects now use CubDB
  (`~> 2.0`) for local persistence instead of Ecto + `ecto_sqlite3`/`exqlite`.
  Starter apps no longer generate Ecto repos, schemas, migrations, or SQLite
  NIF build steps; data lives under `<DALA_DATA_DIR>/cubdb` (or
  `priv/data/cubdb` off-device). Existing SQLite `app.db` data is not
  auto-migrated.
- **BREAKING:** Default native starter template was replaced with a smaller
  multi-screen starter (Home + Info, plus ML demo when enabled) instead of the
  previous Text/List/Dice/WebView/Audio/Camera/Storage/DB/Round demo set.
- Default LiveView starter template was replaced with a variant-aware
  multi-screen starter (Home/About + ML demo page when enabled) instead of the
  previous notes/CubDB demo app; `--simple-app` generates only a minimal home
  page showing "Đà Lạt".

## [0.5.1]

### Fixed

- Generated projects now pin `{:dala, "~> 0.12.1"}` (and `.tool-versions`
  references `dala 0.12.1`), avoiding `dala` 0.12.0's stale `lib/dala_preview`
  modules that fail compilation in `mix dala.install` with
  `module Phoenix.LiveView is not loaded and could not be found`.

## [0.5.0]

### Changed

- Generated projects now target **dala 0.12.0** and **dala_dev 0.5.0** (Hex
  constraints `~> 0.12.0` / `~> 0.5.0`; `--local` still emits `path:` deps).
- Updated `.tool-versions` template to `dala 0.12.0` and aligned `dala.exs`
  guidance with dala_dev 0.5.0 (optional `elixir_lib`, auto-detected when
  absent or stale).
- iOS simulator build scripts for native and LiveView projects share native
  compile/link steps: `DalaBinaryProtocol.m` is compiled and linked for UI
  binary protocol v4, Rust iOS staticlib is linked, and references to removed
  C/ObjC sources are gone. LiveView deployment target aligned to iOS 17.
- Android `DalaBridge` decodes protocol v4 full-tree frames (12-byte header,
  layout hash, TLV properties, canonical 58 kinds), exposes boolean
  `setRootFromBinary` matching the Rust JNI contract, reports incremental
  patches unsupported for full-tree fallback, and renders current component
  type names plus legacy aliases.
- Generated storage demo uses the public `Dala.Storage` facade with
  `{location, relative_path}` inputs and structured error handling.
- Generator help, README, and CHANGELOG document the protocol v4 native rebuild
  requirement (`mix dala.deploy --native`).

### Fixed

- Generated native `dala.exs` is valid Config syntax (the commented
  `config :dala` block no longer leaves a dangling comma).

## [0.4.0]

### Added

- `DalaNew.LiveViewGenerator` module — owns the entire `--liveview` generation
  pipeline (`mix phx.new` subprocess, native boilerplate copy with the
  Phoenix-owned blocklist, and Dala bridge patches). `ProjectGenerator` now
  delegates via `liveview_generate/3`.
- Per-app LiveView port derivation: `DalaNew.ProjectGenerator.liveview_port/1`
  computes `4200 + :erlang.phash2(bundle_id, 100)`. The port flows into
  `dala_screen.ex`, `dala.exs`, `dala_app.ex`, and the patched
  `config/{dev,test,runtime}.exs`, so two installed LiveView apps no longer
  collide on hardcoded port 4200 (tracked in dala/issues.md #4).
- Endpoint secrets (`secret_key_base`, `signing_salt`) are generated into
  gitignored `dala.exs`; `dala_app.ex` reads them via `Application.get_env`
  instead of embedding literals in committed source.
- Loud warnings when a regex patch matches nothing during LiveView generation
  (deps injection, port patches, `erlc_paths`, notes routes, Repo supervision,
  `ecto_repos`) — usually a signal that `phx.new` changed its output format.
- App-name validation rejects reserved words and consecutive/trailing
  underscores with actionable error messages.

### Changed

- `elixir_lib` in generated `dala.exs` is resolved from the running Elixir
  installation at generation time instead of baking in a machine-specific
  default path.
- Template placeholder directories renamed to distinct tokens:
  `lib/__app_name__/`, `src/__app_name__.erl.eex`,
  `android/.../java/__java_path__/`. Paths that merely contain the substring
  `app_name` can no longer be corrupted by substitution.
- Partially-generated project directories are removed on failure so a retry
  doesn't hit "Directory already exists".
- Missing required files during LiveView patching (`assets/js/app.js`,
  `root.html.heex`, `mix.exs`) are hard errors instead of silent skips.
- Fixed the `config/runtime.exs` port patch, which previously matched the wrong
  pattern and left Phoenix's default `PORT` fallback of 4000 in place.

### Fixed

- Duplicate `logo:` key in `mix.exs` docs config; pinned `dialyxir` to
  `"~> 1.4"` instead of an open version range.

## [0.3.2] - 2026-08-21

### Changed

- Template updates tracking recent changes in the dala framework.

## [0.3.1]

### Changed

- Template updates.

## [0.3.0]

### Changed

- Template updates.

## [0.2.1]

### Changed

- Updated logo for project & template, removed old docs.

## [0.2.0]

### Added

- New features.

## [0.1.1]

### Changed

- Updated test cases.

## [0.1.0]

### Changed

- Template updates.

## [0.0.6]

### Changed

- Template updates.

## [0.0.5]

### Removed

- Sigil style from template.

## [0.0.3]

### Changed

- Followed changes from Dala.

## [0.0.2]

### Changed

- Template updates.
