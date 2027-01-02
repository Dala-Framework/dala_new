# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [0.16.0]

### Changed

- Generated iOS build scripts (native and LiveView) now resolve `DALA_BUILD_ENV` (`ios-simulator` default, or `ios-device`) and simulator arch (`DALA_IOS_SIM_ARCH`, host default), with matching SDK/clang/Swift target/OTP include selection, actionable missing-OTP-include errors, and target-aware Rust staticlib builds via `dala/ios/rust/build_ios.sh`.
- Generated Android Gradle/CMake templates now support selectable ABIs via `DALA_ANDROID_ABIS` / `dala.android_abis` (default `arm64-v8a,armeabi-v7a`; emulator `x86_64`/`x86` supported), with per-ABI OTP runtime inputs, NDK host-prebuilt/linker discovery, clear unsupported-ABI/missing-OTP errors, and preserved 16 KB ELF alignment settings.
- Updated generator help text, template comments, and tests for the new iOS/Android build-target selection inputs.

## [0.15.0]

### Changed

- Generated projects now target **dala 0.20.0** and **dala_dev 0.14.1** (Hex constraints `~> 0.20.0` / `~> 0.14.1`; `--local` still emits `path:` deps). Updated generator defaults, help/README, versioned LiveView patcher comments, and tests.

## [0.14.2]

### Fixed

- Hardened generated Android JNI CMake template for 16 KB page-size compatibility: Rust Android builds now pass both `max-page-size=16384` and `common-page-size=16384` linker settings (matching the existing app shared-library link flags), reducing misalignment risk for template-owned native artifacts (`lib<app>.so`).
- Documented scope in the template: Erlang/OTP prebuilts from `DALA_ANDROID_OTP_RELEASE` and third-party AAR native libraries are outside `dala_new` control and must be 16 KB-aligned by their producers.

## [0.14.1]

### Added

- Generated `dala.exs` now includes a default `bundle_id` in `config :dala_dev` (derived from the generated bundle identifier, `DALA_BUNDLE_PREFIX`/`com.example` + app name) for both native and LiveView projects, so `mix dala.battery_bench` and other `dala_dev` tooling work without manual config.

## [0.14.0]

### Changed

- Generated projects now target **dala 0.18.0** and **dala_dev 0.10.1** (Hex constraints `~> 0.18.0` / `~> 0.10.1`; `--local` still emits `path:` deps). Updated generator defaults, help/README, versioned LiveView patcher comments, and tests.

## [0.13.0]

### Changed

- Generated projects now target **dala 0.17.0** and **dala_dev 0.8.0** (Hex constraints `~> 0.17.0` / `~> 0.8.0`; `--local` still emits `path:` deps). Updated generator defaults, help/README, template metadata, LiveView patcher version labels, and tests.
- Adjusted default native templates for strict DSL verification compatibility: profile email is now an attribute (avoids `@` literal being parsed as an attr ref) and Home/Profile handler refs are inlined instead of passed as defui handler args.

## [0.12.0]

### Changed

- Generated projects now target **dala 0.16.0** and **dala_dev 0.7.1** (Hex constraints `~> 0.16.0` / `~> 0.7.1`; `--local` still emits `path:` deps). Updated generator defaults, help/README, template metadata, and tests.
- Confirmed no generated template or build-script code changes required for `dala 0.16.0` / `dala_dev 0.7.1` (upstream changes reviewed; generator output is assign-driven).

## [0.10.0]

### Changed

- Generated projects now target **dala 0.15.0** and **dala_dev 0.7.0** (Hex constraints `~> 0.15.0` / `~> 0.7.0`; `--local` still emits `path:` deps). Updated generator defaults, help/README, template metadata, and tests.

## [0.9.0]

### Changed

- Generated projects now target **dala 0.15.0** (Hex constraint `~> 0.15.0`; `--local` still emits `path:` deps). Updated generator defaults, template metadata, and tests.
- Native starter screen templates now use canonical Dala event delivery (`handle_event/4` with `%Dala.Event.Address{id: ...}` and `:tap`/`:change`/`:select` event kinds) instead of legacy `handle_event/3` / `event_delivery: :legacy`.
- Native starter screen templates now use Spark DSL `screen` blocks (`attributes do` + `screen name: ... do ... end`) with `defui` for reusable UI pieces, instead of manual `render/1` trees built with `Dala.Ui.Widgets.*`. Mount is generated from declared attributes; screens that need custom init (e.g. ML demo) define `mount/3` explicitly.

## [0.8.0]

### Changed

- **BREAKING:** Default native `mix dala.new` starter now generates a richer multi-screen showcase (`HomeScreen`, `ComponentsScreen`, `ProfileScreen`, and `MlScreen` when ML is enabled) with modern layouts and working `push_screen`/`pop_screen` navigation; the old `InfoScreen` starter screen is no longer generated.
- Native simple-app (`--simple-app`) template now renders a polished, decorative single-screen Home that prominently shows `Đà Lạt` while preserving minimal single-screen/no-demo/no-ML invariants.
- Restyled the generated ML demo screen to match the new starter design while keeping the public `Dala.ML`/`Dala.ML.Burn` demo flow.
- Updated generator tests to cover the new native screen set, navigation wiring, and template variant expectations.

## [0.7.1]

### Changed

- Generated native screen templates (Home, Info, ML, including the `--simple-app` Home variant) now use Spark DSL `screen name: ... do ... end` blocks instead of manual `render/1` + `Dala.Ui.Widgets.*` composition; mount/event handlers and screen behavior are unchanged.

## [0.7.0]

### Changed

- Generated projects now target **dala 0.13.0** and **dala_dev 0.6.0** (Hex constraints `~> 0.13.0` / `~> 0.6.0`; `--local` still emits `path:` deps).
- Updated generator help/README and template metadata (`.tool-versions` / `dala.exs`) for the new target versions.
- Default native starter Home screen now uses a clearer entry layout (app name, descriptive subtitle, grouped navigation actions), with small consistency polish on Info and ML screens.

## [0.6.0]

### Changed

- **BREAKING:** Generated native and LiveView projects now use CubDB
  (`~> 2.0`) for local persistence instead of Ecto + `ecto_sqlite3`/`exqlite`.
  Starter apps no longer generate Ecto repos, schemas, migrations, or SQLite
  NIF build steps; data lives under `<DALA_DATA_DIR>/cubdb` (or
  `priv/data/cubdb` off-device). Existing SQLite `app.db` data is not
  auto-migrated.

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
