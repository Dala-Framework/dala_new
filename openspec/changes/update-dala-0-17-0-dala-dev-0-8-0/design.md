# Design

## Context

The generator emits Dala project templates and versioned guidance (see `proposal.md` — Why). Current defaults and assertions target `dala 0.16.0` / `dala_dev 0.7.1` in `DalaNew.ProjectGenerator` constants, template metadata, README/task help, LiveView patcher comments, and tests. Local workspace checkouts show `dala 0.17.0` and `dala_dev 0.8.0` releases available.

Observed upstream changes are additive for generated templates: dala 0.17.0 adds ExBurn mobile runtime support and screen-DSL inline expressions but keeps existing public APIs used by templates; dala_dev 0.8.0 adds diagnostics/doctor/deploy/connect reporting and does not change the `dala.exs` config keys the templates emit (`dala_dev` `dala_dir`/`elixir_lib`, `:dala` options).

## Goals / Non-Goals

**Goals:**
- Make default (`Hex`) and `--local` generation target `dala 0.17.0` / `dala_dev 0.8.0`.
- Keep generated native and LiveView templates, help/README, and tests consistent with those defaults.
- Confirm template compatibility against local 0.17.0/0.8.0 and make only minimal template/code edits if a real incompatibility is found.

**Non-Goals:**
- Adopting new dala 0.17.0 or dala_dev 0.8.0 features in starter templates (mobile ExBurn runtime, doctor/reporting UX changes) beyond version compatibility.
- Rewriting historical CHANGELOG entries or unrelated OpenSpec specs that still mention older versions for past behavior.
- Changing template structure, starter UX, or public generator options.

## Decisions

### 1. Centralize the bump through existing version constants

Update `@dala_version` / `@dala_dev_version` in `DalaNew.ProjectGenerator` and let templates/tests that already derive from assigns follow. Update hard-coded version strings in docs/help/tests/comments that are not assign-driven.

*Alternatives considered:* touching only mix.exs template — rejected because README/help/tests/.tool-versions/liveview comments would drift, as in prior bumps.

### 2. Treat as version-compatibility update, not feature adoption

Keep template code unchanged unless `mix compile` / `mix dala.verify --dsl` (or equivalent local checks) against dala 0.17.0 / dala_dev 0.8.0 shows a break.

*Rationale:* upstream changelogs show no breaking API change for the generated starter's current surface. This minimizes risk and matches the previous 0.16.0/0.7.1 bump.
*Alternative considered:* proactively rework templates for new 0.17/0.8 features — rejected as out of scope and unnecessary for correctness.

### 3. Update version-named test/comments only where they assert current defaults

Rename or adjust tests/comments that include old version numbers in their expected default target (e.g. "pins dala 0.16.0") to 0.17.0/0.8.0. Leave unrelated historical assertions alone.

*Rationale:* keeps tests meaningful and avoids false-positive drift.

## Risks / Trade-offs

- [Upstream behavior change not covered by local inspection] → Mitigation: during implementation, generate/compile a native project and run `mix dala.verify --dsl` with local dala 0.17.0 / dala_dev 0.8.0 path deps; fix any template incompatibility found.
- [Missed hard-coded version string] → Mitigation: repo-wide search for `0.16.0` / `0.7.1` and review each hit for current-default meaning vs historical record.
- [LiveView patcher comment names 0.7.1 but behavior is unchanged] → Mitigation: update the comment to 0.8.0 for consistency after confirming the shim behavior remains the same.

## Migration Plan

- Land the version bump and tests, then publish a new `dala_new` archive release (version/changelog handled at release time per normal repo flow).
- Existing generated projects are unaffected; users regenerate or manually bump deps to adopt 0.17.0/0.8.0.
- Rollback is a revert of the version/constants/docs/tests commit.

## Open Questions

<!-- None. The target versions are explicit and no spec/approach/task-breakdown decision depends on unresolved information. -->
