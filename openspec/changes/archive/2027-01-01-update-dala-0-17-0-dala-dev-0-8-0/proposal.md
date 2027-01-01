# Proposal

## Why

Dala 0.17.0 and Dala Dev 0.8.0 are the current releases in the Dala workspace. The generator still pins generated projects and its own guidance/tests to 0.16.0 / 0.7.1, so newly generated apps do not pick up the current framework and tooling defaults.

## What Changes

- Bump the generator's default Dala target from `0.16.0` to `0.17.0` and Dala Dev target from `0.7.1` to `0.8.0` (`mix.exs` deps, `.tool-versions`, and generator constants).
- Update user-facing version guidance in `mix dala.new` help text and README to describe the new defaults and keep the existing `--local` / native rebuild guidance accurate.
- Update template-adjacent comments/labels that name the old dala_dev version where they describe current generated behavior (for example LiveView build shim comments), and refresh tests to assert the new versions.
- Verify generated templates still compile and pass DSL verification against local `dala 0.17.0` / `dala_dev 0.8.0`; adjust template code only if the version bump exposes an incompatibility.
- Record the compatibility update in `CHANGELOG.md`.

## Capabilities

### New Capabilities

<!-- None. This change updates existing generated-project version/default behavior. -->

### Modified Capabilities
- `generated-project-dependencies`: Generated project dependency pins, toolchain metadata, and version guidance move from dala 0.16.0 / dala_dev 0.7.1 to 0.17.0 / 0.8.0.
- `generated-ui-screens`: Generated screens must compile and pass DSL verification against dala 0.17.0 / dala_dev 0.8.0 (same UI/ML starter behavior, updated target versions).

## Impact

- Affected code: `lib/dala_new/project_generator.ex`, `lib/mix/tasks/dala.new.ex`, `lib/dala_new/live_view_patcher.ex` (versioned comments/labels as needed), `README.md`, `CHANGELOG.md`.
- Affected templates: `priv/templates/dala.new/mix.exs.eex`, `priv/templates/dala.new/dala.exs.eex`, `priv/templates/dala.new/.tool-versions.eex` (version values/metadata only unless compatibility requires code changes).
- Affected tests: `test/dala_new/project_generator_test.exs`, `test/dala_new/live_view_patcher_test.exs`, and any other tests asserting old version strings.
- No API or runtime behavior change intended; generated apps remain on the same public Dala screen/widget/ML APIs, validated against the newer framework releases.
