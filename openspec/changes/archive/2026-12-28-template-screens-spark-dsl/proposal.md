# Proposal

## Why

The generated native screen templates (`home_screen.ex.eex`, `info_screen.ex.eex`, `ml_screen.ex.eex`) currently build UI by manually calling `Dala.Ui.Widgets.*` inside `render/1`. Dala 0.13's Spark screen DSL (`screen name: ... do ... end`) is the idiomatic declarative form for screens and matches the framework's documented examples; updating the templates aligns generated starter code with that convention.

## What Changes

- Convert `HomeScreen` template to a Spark screen DSL block for both variants: the `--simple-app` branch and the default multi-screen branch.
- Convert `InfoScreen` template to a Spark screen DSL block.
- Convert `MlScreen` template to a Spark screen DSL block, keeping its existing `mount/3`, `handle_event/3`, and data helper (`run_burn_demo/0`); the screen will read assigns via DSL interpolation (`@ml_status`, `@ml_output`).
- Remove the explicit `render/1` Widget-builder implementations from the converted templates; keep navigation/event handlers and module docs unchanged.
- No runtime API, navigation, prop, or user-visible behavior changes are intended.

## Capabilities

### New Capabilities

<!-- None. This is a template refactor with no spec-level behavior change (skip_specs: true). -->

### Modified Capabilities

<!-- None. Existing generated-ui-screens/project-template-variants requirements remain unchanged; this only changes template authoring form. -->

## Impact

- Affected code: `priv/templates/dala.new/lib/__app_name__/home_screen.ex.eex`, `priv/templates/dala.new/lib/__app_name__/info_screen.ex.eex`, `priv/templates/dala.new/lib/__app_name__/ml_screen.ex.eex`.
- Affected systems: native project generator output (`mix dala.new` / `mix dala.new --simple-app` / ML-enabled default). LiveView templates are unaffected.
- Dependencies/APIs: uses existing Dala 0.13 Spark screen DSL already supported by `Dala.Screen`; no new dependencies.
- Assumption (from user clarification): all three screens, including the `simple_app` Home variant, are converted to Spark DSL blocks; `MlScreen` is also converted (not left as `render/1`) because its helper is data-only and does not compose UI inside the DSL block.
