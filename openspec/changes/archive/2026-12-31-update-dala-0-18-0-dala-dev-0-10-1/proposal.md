# Proposal

## Why

Dala 0.18.0 and Dala Dev 0.10.1 are the current releases to target. The generator still pins generated projects and its own guidance/tests to dala 0.17.0 / dala_dev 0.8.0, so newly generated apps do not pick up the current framework and tooling defaults.

## What Changes

- Bump the generator's default Dala target from `0.17.0` to `0.18.0` and Dala Dev target from `0.8.0` to `0.10.1` (`lib/dala_new/project_generator.ex` version constants used by generated `mix.exs` deps and `.tool-versions`).
- Update user-facing version guidance in `README.md` and any generator help/output text that names the old defaults so they describe dala 0.18.0 / dala_dev 0.10.1, while keeping existing `--local` and native-rebuild guidance intact.
- Update template-adjacent comments/labels that name the old dala_dev version where they describe current generated behavior (for example LiveView patcher/build shim comments), and refresh tests to assert the new versions.
- Verify generated templates still compile and pass DSL verification against local `dala 0.18.0` / `dala_dev 0.10.1`; adjust template code only if the version bump exposes an incompatibility (no API/behavior change intended).
- Record the compatibility update in `CHANGELOG.md`.

## Capabilities

### New Capabilities

<!-- None. This change updates existing generated-project version/default behavior. -->

### Modified Capabilities
- `generated-project-dependencies`: Generated project dependency pins, toolchain metadata, and version guidance move from dala 0.17.0 / dala_dev 0.8.0 to 0.18.0 / 0.10.1.
- `generated-ui-screens`: Generated screens must compile and pass DSL verification against dala 0.18.0 / dala_dev 0.10.1 (same starter UI/ML behavior, updated target versions).

## Impact

- Affected code: `lib/dala_new/project_generator.ex`, `lib/dala_new/live_view_patcher.ex` (versioned comments/labels as needed), `README.md`, `CHANGELOG.md`.
- Affected templates: `priv/templates/dala.new/mix.exs.eex`, `priv/templates/dala.new/dala.exs.eex`, `priv/templates/dala.new/.tool-versions.eex` (version values/metadata only unless compatibility requires code changes).
- Affected tests: `test/dala_new/project_generator_test.exs`, `test/dala_new/live_view_patcher_test.exs`, and any other tests asserting old version strings.
- No API or runtime behavior change intended; generated apps remain on the same public Dala screen/widget/ML APIs, validated against the newer framework releases.
