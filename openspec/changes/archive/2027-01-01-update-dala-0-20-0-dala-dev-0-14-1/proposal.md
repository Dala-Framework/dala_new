# Proposal

## Why

The generator currently pins generated projects to `dala 0.18.0` and `dala_dev 0.10.1`, while the framework repos have released `dala 0.20.0` and `dala_dev 0.14.1`. Updating the generator keeps newly scaffolded projects on the current supported framework/tooling versions (including dala 0.19.x/0.20.0 changes and dala_dev 0.11.x–0.14.1 fixes) without requiring users to manually bump deps after generation.

## What Changes

- Bump the generator's default target versions from `dala 0.18.0` / `dala_dev 0.10.1` to `dala 0.20.0` / `dala_dev 0.14.1`.
- Update generated project dependency constraints (`mix.exs` / injected LiveView deps) to `~> 0.20.0` for `:dala` and `~> 0.14.1` for `:dala_dev`.
- Update generated toolchain metadata (`.tool-versions`) to pin `dala 0.20.0`.
- Update generator help/docs/README/changelog-facing text and version assertions in tests to reflect the new targets.
- Update LiveView patcher comments that name the old `dala_dev 0.10.1` alignment to the new target version where the comment is version-specific.
- Keep `--local` mode behavior unchanged (path deps, no Hex version constraints).

## Capabilities

### New Capabilities

<!-- None. -->

### Modified Capabilities
- `generated-project-dependencies`: raise the pinned/generated `dala` and `dala_dev` version targets from 0.18.0/0.10.1 to 0.20.0/0.14.1, including generated mix deps, tool-versions, and generator documentation/expectations.
- `liveview-generation`: update LiveView generation compatibility expectations and version-specific guidance/comments to target `dala 0.20.0` / `dala_dev 0.14.1` while preserving the existing LiveView wiring/build behavior.

## Impact

- Code: `lib/dala_new/project_generator.ex` (`@dala_version`, `@dala_dev_version`), `lib/mix/tasks/dala.new.ex` help text, `lib/dala_new/live_view_patcher.ex` version-named comments.
- Templates: `priv/templates/dala.new/.tool-versions.eex` (via assigns) and any version-literal template text (none currently besides rendered assigns).
- Tests: `test/dala_new/project_generator_test.exs`, `test/dala_new/live_view_patcher_test.exs` assertions/messages that name 0.18.0/0.10.1.
- Docs: `README.md`, and release notes/changelog entry when the change is released.
- No API/runtime behavior change in the generator itself beyond emitted version targets; no dependency changes to this repo's own `mix.exs`.
