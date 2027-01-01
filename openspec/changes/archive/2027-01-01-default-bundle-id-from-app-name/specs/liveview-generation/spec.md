# Spec Delta

## MODIFIED Requirements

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
