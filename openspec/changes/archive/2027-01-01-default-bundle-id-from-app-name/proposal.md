# Proposal

## Why

Generated projects omit `bundle_id` from `config :dala_dev` in `dala.exs`, so `mix dala.battery_bench` (and any dala_dev tooling that reads the app bundle id) reports it as missing and asks the user to add it manually. The generator already derives a default bundle id from the app name (`#{bundle_prefix}.#{app_name}`), but does not emit it into `dala.exs`.

## What Changes

- Generate `bundle_id` in `config :dala_dev` inside `dala.exs` by default for both native and LiveView projects, using the same computed bundle id already derived from the app name/bundle prefix (`DALA_BUNDLE_PREFIX`, default `com.example`).
- Update the `dala.exs.eex` template so the emitted config is valid for dala_dev 0.10.1 and includes the default bundle id without requiring manual edits for `mix dala.battery_bench`.
- Add/adjust generator tests to assert the default bundle id is present in generated `dala.exs` for native and LiveView projects.

## Capabilities

### New Capabilities

<!-- None. -->

### Modified Capabilities
- `generated-project-dependencies`: Generated `dala.exs` must include a default `bundle_id` in `config :dala_dev` derived from the app name/bundle prefix, alongside existing `dala_dir`/`elixir_lib` requirements.
- `liveview-generation`: LiveView-generated `dala.exs` must also include the default `bundle_id` in `config :dala_dev` while preserving existing `:dala`/`:dala_dev` keys.

## Impact

- Template: `priv/templates/dala.new/dala.exs.eex`
- Generator: `lib/dala_new/project_generator.ex` (assigns already provide `bundle_id`; verify no extra wiring needed)
- Tests: `test/dala_new/project_generator_test.exs` (native and LiveView `dala.exs` assertions)
- Generated project config: `dala.exs` (new `config :dala_dev, bundle_id: ...` default)
- No dependency or API changes; no breaking changes.
