# Design

## Context

The generator emits native and LiveView projects from EEx templates and hardcoded version constants (see proposal.md - Why). Current defaults target `dala 0.12.1` / `dala_dev 0.5.0` (`lib/dala_new/project_generator.ex`) and tests/docs assert those strings. The default native starter screens (`home_screen.ex.eex`, `info_screen.ex.eex`, `ml_screen.ex.eex`) are functional but minimal.

Constraints:
- Planning only: no project code changes in this workflow.
- Keep `--local` mode path-based (no Hex pins) and preserve existing variant behavior (`--simple-app`, `--no-ml`, LiveView generation).
- Use Dala public APIs/widgets already supported by the target release; do not guess new prop names (AGENTS.md: unknown widget props are silently dropped by `Dala.Ui.Widgets.*`).

## Goals / Non-Goals

**Goals:**
- Align generated defaults and metadata to `dala 0.13.0` / `dala_dev 0.6.0`.
- Make the default Home screen a clearer starter entry point with better hierarchy/copy.
- Keep generated screens compatible with Dala 0.13 validation/runtime expectations and existing tests patterns.

**Non-Goals:**
- No new template variants, screens, routes, or ML features.
- No redesign of the simple-app (`Đà Lạt` only) screen.
- No LiveView UI redesign beyond any version-pin alignment already required by generator behavior.
- No speculative use of Dala 0.13-only APIs without confirming them during implementation.

## Decisions

1. **Single-source version bump in generator constants**
   - Update `@dala_version` / `@dala_dev_version` in `DalaNew.ProjectGenerator` and let templates/docs/tests follow.
   - Rationale: avoids drift across `mix.exs.eex`, `.tool-versions.eex`, README/help, and tests.
   - Alternative: edit templates only. Rejected because generator assigns and tests also encode versions.

2. **UI polish via layout/copy, not new component surface**
   - Improve Home screen structure (header, subtitle, grouped actions, spacing) using existing widgets (`scroll`, `column`, `text`, `button`, `spacer`).
   - Apply small consistency tweaks to Info/ML screens (spacing/text hierarchy) only where needed.
   - Rationale: satisfies "improve UI screen" with low risk and no dependency on unverified new widgets.
   - Alternative: introduce new widgets (card/icon/tab_bar etc.). Rejected for now because 0.13 widget/prop support is not verified in this planning context.

3. **Treat version references in specs/docs/tests as part of the same change**
   - Update README, `mix dala.new` help text, tests, and changelog entry.
   - Rationale: current tests assert exact version strings; docs/help are user-facing contract.
   - Alternative: code-only bump. Rejected because it leaves stale guidance and failing tests.

4. **Assumption recorded for underspecified UI request**
   - "Improve UI screen of template app" means default Home screen polish + minor consistency polish to Info/ML.
   - Rationale: user said "go ahead" without details; this is the smallest useful interpretation.
   - Alternative: redesign all screens aggressively. Rejected as scope creep.

## Risks / Trade-offs

- [Dala 0.13/0.6 API drift] → During implementation, compile/verify generated output against actual `dala 0.13.0`/`dala_dev 0.6.0` (or local checkouts) and adjust templates only as needed.
- [String-coupled tests break] → Update generator/unit tests and template expectations in the same change.
- [UI "improvement" is subjective] → Keep acceptance concrete: clearer Home layout/content and passing compile/verification; avoid subjective visual claims.
- [LiveView patch assumptions] → Confirm LiveView patcher/tests still align with dala_dev 0.6.0 behavior before finalizing.

## Migration Plan

1. Bump version constants and any version-specific generator messages.
2. Update templates/docs/help/changelog that mention old versions.
3. Refresh Home/Info/ML templates with conservative UI polish.
4. Update/add tests for version pins and Home screen content/layout markers.
5. Verify with `mix test` and, before release, integration generation/compile checks against target Dala versions.
6. Rollback: revert the version/constants/template/doc changes as one unit.

## Open Questions

- Should the Home screen polish also be mirrored in LiveView-generated UI (if any template equivalent exists), or remain native-template only? (Can be confirmed during implementation; does not change the stated spec deltas.)
