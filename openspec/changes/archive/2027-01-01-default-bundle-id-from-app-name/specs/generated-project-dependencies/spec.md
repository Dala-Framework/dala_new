# Spec Delta

## MODIFIED Requirements

### Requirement: Toolchain metadata and config match dala_dev 0.10.1

Generated `.tool-versions` SHALL reference dala 0.18.0. Generated `dala.exs`
SHALL be valid input for dala_dev 0.10.1 configuration resolution: it contains
`dala_dir`, contains `elixir_lib` as an optional value that dala_dev can
auto-detect when absent or stale, contains `bundle_id` in `config :dala_dev`
defaulted to the generated app bundle identifier (`<bundle_prefix>.<app_name>`,
default prefix `com.example`), and does not require keys removed from
dala_dev 0.6.0.

#### Scenario: Generated tool versions pin dala 0.18.0

- **WHEN** a project is generated in default mode
- **THEN** its `.tool-versions` includes `dala 0.18.0`

#### Scenario: Generated dala.exs is readable by dala_dev 0.10.1

- **WHEN** a generated project's `dala.exs` is loaded by dala_dev 0.10.1 tooling
- **THEN** `dala_dir` resolves and `elixir_lib` is accepted as configured, while an omitted or stale `elixir_lib` falls back to auto-detection without an error

#### Scenario: Generated dala.exs includes default bundle id from app name

- **WHEN** `mix dala.new my_app` generates a project with the default bundle prefix
- **THEN** its `dala.exs` contains `config :dala_dev` with `bundle_id` set to `"com.example.my_app"`

#### Scenario: Generated dala.exs bundle id honors bundle prefix

- **WHEN** `mix dala.new my_app` generates a project with `DALA_BUNDLE_PREFIX=net.acme`
- **THEN** its `dala.exs` contains `config :dala_dev` with `bundle_id` set to `"net.acme.my_app"`
