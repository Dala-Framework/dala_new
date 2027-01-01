# Generated Project Dependencies Specification

## Purpose

Defines the dependency versions, toolchain metadata, and configuration emitted
into newly generated Dala projects so they resolve and work with the current
frameworks (dala 0.12.0 and dala_dev 0.5.0).

## Requirements
### Requirement: Generated projects pin current dala and dala_dev releases

When generating a project in default Hex mode, the generated `mix.exs` SHALL
declare `{:dala, "~> 0.20.0"}` and
`{:dala_dev, "~> 0.14.1", only: :dev, runtime: false}`. In `--local` mode the
generated `mix.exs` SHALL instead use `path:` deps pointing at local dala and
dala_dev checkouts and SHALL NOT emit Hex version constraints for them.

#### Scenario: Default generation pins dala 0.20.0 and dala_dev 0.14.1

- **WHEN** `mix dala.new my_app` generates a project without `--local`
- **THEN** its `mix.exs` contains `{:dala, "~> 0.20.0"}` and `{:dala_dev, "~> 0.14.1", only: :dev, runtime: false}`

#### Scenario: Local generation uses path dependencies

- **WHEN** `mix dala.new my_app --local` runs against local checkouts
- **THEN** its `mix.exs` contains `path:` deps for `:dala` and `:dala_dev` and no Hex version constraint for either

#### Scenario: LiveView generation uses the same dependency pins

- **WHEN** `mix dala.new my_app --liveview` generates a project
- **THEN** the injected `dala` and `dala_dev` deps in the Phoenix `mix.exs` use the same 0.20.0 / 0.14.1 constraints (or path deps for `--local`)

### Requirement: Toolchain metadata and config match dala_dev 0.10.1

Generated `.tool-versions` SHALL reference dala 0.20.0. Generated `dala.exs`
SHALL be valid input for dala_dev 0.14.1 configuration resolution: it contains
`dala_dir`, contains `elixir_lib` as an optional value that dala_dev can
auto-detect when absent or stale, contains `bundle_id` in `config :dala_dev`
defaulted to the generated app bundle identifier (`<bundle_prefix>.<app_name>`,
default prefix `com.example`), and does not require keys removed from
dala_dev 0.6.0.

#### Scenario: Generated tool versions pin dala 0.20.0

- **WHEN** a project is generated in default mode
- **THEN** its `.tool-versions` includes `dala 0.20.0`

#### Scenario: Generated dala.exs is readable by dala_dev 0.14.1

- **WHEN** a generated project's `dala.exs` is loaded by dala_dev 0.14.1 tooling
- **THEN** `dala_dir` resolves and `elixir_lib` is accepted as configured, while an omitted or stale `elixir_lib` falls back to auto-detection without an error

#### Scenario: Generated dala.exs includes default bundle id from app name

- **WHEN** `mix dala.new my_app` generates a project with the default bundle prefix
- **THEN** its `dala.exs` contains `config :dala_dev` with `bundle_id` set to `"com.example.my_app"`

#### Scenario: Generated dala.exs bundle id honors bundle prefix

- **WHEN** `mix dala.new my_app` generates a project with `DALA_BUNDLE_PREFIX=net.acme`
- **THEN** its `dala.exs` contains `config :dala_dev` with `bundle_id` set to `"net.acme.my_app"`

### Requirement: Generator documentation describes current versions

Generator help output, README guidance, and CHANGELOG SHALL describe generated
projects as targeting dala 0.20.0 and dala_dev 0.14.1. First-deploy guidance
SHALL continue to state that protocol v4 requires rebuilding the native
runtime together with the BEAM files (`mix dala.deploy --native`).

#### Scenario: Help and README reflect current targets

- **WHEN** a user reads `mix dala.new --help` or the README next-steps section
- **THEN** guidance pins generated projects to dala 0.20.0 / dala_dev 0.14.1 and the native rebuild requirement after the protocol v4 upgrade is documented

#### Scenario: Changelog records the compatibility update

- **WHEN** the change is released
- **THEN** `CHANGELOG.md` contains an entry summarizing the dala 0.20.0 / dala_dev 0.14.1 template and version updates
