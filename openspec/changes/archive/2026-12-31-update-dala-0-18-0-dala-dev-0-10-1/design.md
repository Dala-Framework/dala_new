# Design

## Context

The generator emits version-pinned Dala dependencies and toolchain metadata from central constants in `lib/dala_new/project_generator.ex` (see proposal.md for motivation). Templates and LiveView patcher comments also carry version labels that must stay aligned with those defaults.

## Goals / Non-Goals

**Goals:**
- Update default generated targets to `dala 0.18.0` / `dala_dev 0.10.1` consistently across generator code, templates, docs, and tests.
- Keep `--local` path-dependency behavior unchanged.
- Confirm generated templates remain compatible with the new versions; only adjust template code if verification/compile exposes an incompatibility.

**Non-Goals:**
- No new generator features, CLI flags, or template behavior changes.
- No dependency upgrades for this repo's own mix deps (only generated-project defaults).

## Decisions

- **Single source of truth for versions:** Keep `@dala_version` / `@dala_dev_version` in `ProjectGenerator` as the canonical defaults and update tests to assert those values/strings. *Alternative:* hardcode in templates — rejected because constants already drive generation and tests.
- **Docs/changelog alignment:** Update README and add a CHANGELOG entry in the same change so released guidance matches emitted projects. *Alternative:* code-only bump — rejected because previous bumps include user-facing guidance.
- **Compatibility check before template edits:** Run targeted generation/compile/DSL verification against local dala 0.18.0 / dala_dev 0.10.1; change templates only on proven incompatibility. *Alternative:* preemptive template rewrites — rejected as unnecessary risk.

## Risks / Trade-offs

- [Upstream API/DSL changes in 0.18.0/0.10.1] → Run `mix test`, generate a sample project, and verify `mix compile` / `mix dala.verify --dsl` against local checkouts; fix template only for concrete failures.
- [Missed version string in tests/docs] → Use repo-wide search for old version strings and update all generator-owned references.
