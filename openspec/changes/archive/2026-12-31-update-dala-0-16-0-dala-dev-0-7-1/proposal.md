# Proposal

## Why

Generated projects currently target `dala 0.15.0` / `dala_dev 0.7.0`, but the local Dala framework and tooling have released `dala 0.16.0` and `dala_dev 0.7.1`. Bumping the generator defaults keeps new apps on the current framework/tooling line and avoids generating projects pinned to an older release.

## What Changes

- Update generator default dependency/version targets from `dala 0.15.0` / `dala_dev 0.7.0` to `dala 0.16.0` / `dala_dev 0.7.1` for default Hex generation (keep `--local` path deps unchanged).
- Update generator help/README, template metadata, and version-pinned tests to the new defaults.
- Inspect `dala 0.16.0` and `dala_dev 0.7.1` changes for generator impact; update generated code/scripts only if required by upstream API/build behavior changes. (Inspection found no required template/script/code changes in this repo beyond version pins: dala 0.16.0 changes are internal DSL/ML warning-cleanup and additive DSL inline-ref-expression support; dala_dev 0.7.1 changes are internal task/TUI/debugger fixes.)

## Capabilities

### New Capabilities

<!-- None. This updates existing generator target-version behavior. -->

### Modified Capabilities

- `generated-project-dependencies`: Generated default Hex deps/toolchain metadata and version guidance move from `dala 0.15.0` / `dala_dev 0.7.0` to `dala 0.16.0` / `dala_dev 0.7.1`.
- `generated-ui-screens`: Version-pinned validation/compatibility expectations for generated screens move to `dala 0.16.0` / `dala_dev 0.7.1`.

## Impact

- Affected code: `lib/dala_new/project_generator.ex` (default version constants), `lib/mix/tasks/dala.new.ex` (help text), `README.md`, and version-related tests.
- Affected templates/metadata: generated defaults flow through EEx assigns (`.tool-versions.eex`, `mix.exs.eex`, `dala.exs.eex`) so no template structure change is expected; confirm during implementation.
- Affected specs: `openspec/specs/generated-project-dependencies/spec.md`, `openspec/specs/generated-ui-screens/spec.md` (version-target text).
- No dependency/API changes in this repo; no expected generated template/script behavior changes beyond pinned versions.
