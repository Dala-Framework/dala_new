# Liveview Generation Specification

## Purpose

Ensures projects generated with `mix dala.new --liveview` configure and build
correctly with dala 0.12.0 and dala_dev 0.5.0, including the shared protocol v4
iOS build steps and dala_dev configuration resolution.

## Requirements

### Requirement: LiveView dala.exs is compatible with dala_dev 0.5.0

A generated LiveView project's `dala.exs` SHALL contain `config :dala_dev` with
`dala_dir`, optional `elixir_lib`, and `bundle_id` defaulted to the generated
app bundle identifier (`<bundle_prefix>.<app_name>`, default prefix
`com.example`), plus `config :dala` with the derived `liveview_port`,
`secret_key_base`, and `signing_salt`. `--local` mode SHALL pre-fill real local
paths; default mode SHALL resolve `dala_dir` to the project's `deps/dala` and
`elixir_lib` to the generating installation.

#### Scenario: LiveView config parses and resolves

- **WHEN** a LiveView project is generated and `dala.exs` is read with `Config.Reader.read!/1`
- **THEN** it yields a `:dala_dev` keyword list with `dala_dir`, `elixir_lib`, and `bundle_id`, and a `:dala` keyword list with `liveview_port`, `secret_key_base`, and `signing_salt`

#### Scenario: Local mode pre-fills paths

- **WHEN** `mix dala.new my_app --liveview --local` runs
- **THEN** `dala.exs` contains the resolved local dala checkout path as `dala_dir`

#### Scenario: LiveView dala.exs includes default bundle id from app name

- **WHEN** `mix dala.new my_app --liveview` generates a project with the default bundle prefix
- **THEN** its `dala.exs` contains `config :dala_dev` with `bundle_id` set to `"com.example.my_app"`

### Requirement: LiveView iOS build script matches the native dala 0.12.0 build flow

The LiveView-generated `ios/build.sh` SHALL use the same native protocol and
runtime build steps as the native template: compile and link
`DalaBinaryProtocol.m`, compile `DalaNode.m` and the Swift view/model sources,
build and link the required Rust iOS static libraries (`libdala_beam_ios.a` and
`libdala_nif.a`, resolved from each crate's cargo target output), and exclude
removed dala C/ObjC sources. Required Rust staticlibs SHALL NOT be silently
omitted from the link command. Simulator deployment target settings SHALL match
the native template.

#### Scenario: LiveView build script has v4 protocol support

- **WHEN** inspecting `ios/build.sh` in a generated LiveView project
- **THEN** it contains compile and link entries for `DalaBinaryProtocol.m`, builds/links the Rust iOS static libraries including `libdala_nif.a`, and does not reference `dala_nif.m`, `dala_beam.m`, `driver_tab_ios.c`, or other removed sources

#### Scenario: LiveView build script stays in sync with native template

- **WHEN** both native and LiveView templates are rendered for the same app
- **THEN** their native protocol/renderer compile and link steps are equivalent, including Dala NIF staticlib lookup and force-load linking, differing only by LiveView-specific asset, crypto, and ssl handling

### Requirement: LiveView wiring boots with dala 0.12.0

Generated LiveView bridge files (`DalaScreen`, `DalaApp`, Erlang bootstrap,
JavaScript hook, layout bridge element) SHALL use dala 0.20.0 public APIs and
start a Phoenix endpoint plus the Dala WebView screen on the derived port.

#### Scenario: Generated LiveView project compiles

- **WHEN** a generated LiveView project is compiled with local dala 0.20.0 and dala_dev 0.14.1 path dependencies
- **THEN** `mix compile` succeeds and the generated `DalaScreen`, `DalaApp`, and Erlang entry modules reference existing dala 0.20.0 APIs

#### Scenario: Next steps avoid stale configuration guidance

- **WHEN** `mix dala.new my_app --liveview` prints post-generation instructions
- **THEN** instructions refer to configuring `dala.exs` via dala_dev 0.14.1 semantics, creating/migrating the database, building assets, and running `mix dala.deploy --native` for the protocol v4 native rebuild

### Requirement: LiveView generation honors template variants

LiveView project generation SHALL apply the selected template variant to the generated Phoenix/Dala starter content. A `--simple-app` LiveView project SHALL emit the minimal home page content and omit the default notes demo modules/routes. A non-simple LiveView project SHALL emit the default multi-screen starter and SHALL include or omit ML starter content according to `--no-ml`.

#### Scenario: Simple LiveView project omits notes demo

- **WHEN** a user runs `mix dala.new my_app --liveview --simple-app`
- **THEN** the generated project does not include the default notes demo context, database, or note routes and its home page shows `Đà Lạt`

#### Scenario: Default LiveView project includes selected starter content

- **WHEN** a user runs `mix dala.new my_app --liveview` without `--simple-app`
- **THEN** the generated project includes the default multi-screen LiveView starter and includes ML starter content unless `--no-ml` is specified

#### Scenario: LiveView no-ml project omits ML starter content

- **WHEN** a user runs `mix dala.new my_app --liveview --no-ml`
- **THEN** the generated LiveView project omits ML startup setup and ML demo route/page while keeping the non-simple multi-screen starter
