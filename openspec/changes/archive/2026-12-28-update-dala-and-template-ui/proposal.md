# Proposal

## Why

Generated projects currently target `dala 0.12.1` / `dala_dev 0.5.0`, so new apps do not start on the requested `dala 0.13` / `dala_dev 0.6` release line. The default starter UI is also minimal and can be clearer as a first-run template.

## What Changes

- Update generator version targets from `dala 0.12.1` / `dala_dev 0.5.0` to `dala 0.13.0` / `dala_dev 0.6.0` for default Hex generation.
- Update generated toolchain metadata, config comments/expectations, help/README/CHANGELOG guidance, and tests to match the new target versions.
- Improve the default native template Home screen UI (primary entry screen) with clearer layout/copy and visual hierarchy using supported Dala widgets.
- Apply small consistency polish to the default Info and ML template screens so the starter feels cohesive (no new screens, no new navigation flow, no ML-flow behavior change).
- Keep `--local` path-dependency behavior unchanged.
- Keep `--simple-app`, `--no-ml`, and LiveView generation behavior unchanged except for version-pin alignment where applicable.

## Capabilities

### New Capabilities

- None.

### Modified Capabilities

- `generated-project-dependencies`: Update the generated dependency/toolchain/documentation target from `dala 0.12.0`/`dala_dev 0.5.0` to `dala 0.13.0`/`dala_dev 0.6.0`.
- `generated-ui-screens`: Update generated-screen compatibility expectations to `dala 0.13.0` and define the improved default starter screen presentation while preserving existing runtime/API/ML-demo behavior.

## Impact

- Affected code: `lib/dala_new/project_generator.ex`, `lib/mix/tasks/dala.new.ex`, `README.md`, `CHANGELOG.md`, template files under `priv/templates/dala.new/` (notably `mix.exs.eex`, `.tool-versions.eex`, `dala.exs.eex`, and native screen templates), and generator tests under `test/`.
- Affected APIs/dependencies: generated projects will declare `{:dala, "~> 0.13.0"}` and `{:dala_dev, "~> 0.6.0", only: :dev, runtime: false}` in default mode; local path mode remains supported.
- Affected systems: `mix dala.new` native and LiveView generation output, generated project compile/verify expectations, and release documentation.
- Assumption (recorded because request was underspecified): "improve UI screen of template app" is interpreted as a polish pass on the default Home screen, plus minor consistency polish to Info/ML screens; no new product features, screens, or ML behavior changes.
