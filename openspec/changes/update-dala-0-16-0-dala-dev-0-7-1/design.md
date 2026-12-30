# Design

## Context

See `proposal.md` for motivation. The generator emits default Hex dependency constraints and version metadata from `DalaNew.ProjectGenerator` (`@dala_version`, `@dala_dev_version`) and from user-facing help/README text. Generated templates (`.tool-versions.eex`, `mix.exs.eex`, `dala.exs.eex`) consume assigns, so version bumps normally do not require template structure edits.

Upstream inspection (local checkouts):
- `dala` 0.16.0 (`/Volumes/Manh500G1/Dala/dala`, v0.16.0): changelog notes clean-compile warning annotations for optional ML/GPU deps; recent commits include additive Spark DSL inline ref-bearing expression support and ML/internal fixes. No generated-template API/shape break identified.
- `dala_dev` 0.7.1 (`/Volumes/Manh500G1/Dala/dala_dev`, v0.7.1): recent commits are internal task/TUI/debugger/server fixes; no generated project config/build script contract change identified.

## Goals / Non-Goals

**Goals:**
- Bump generated defaults to `dala 0.16.0` / `dala_dev 0.7.1`.
- Keep help/README/tests/spec version pins consistent with the generator.
- Confirm no template/script code change is required for the upstream releases; make only targeted fixes if implementation verification finds one.

**Non-Goals:**
- Adopting new dala 0.16.0 DSL features in starter templates (additive only).
- Changing dala/dala_dev source.
- Changing generator behavior beyond version targets/metadata.

## Decisions

### 1. Bump constants and version-facing docs/tests only
- **Decision:** Update `@dala_version`/`@dala_dev_version` and all version-pinned tests/docs/specs; leave template structure unchanged unless verification proves incompatibility.
- **Rationale:** Templates are assign-driven and upstream changes inspected are non-breaking for generated output.
- **Alternative:** Preemptively rewrite templates for new DSL features. Rejected (unneeded, adds churn).

### 2. Verify with existing generator tests
- **Decision:** Use existing project generator/liveview patcher tests as the primary verification.
- **Rationale:** They already pin emitted versions, config, and build scripts.
- **Alternative:** Add new tests beyond version assertions. Not needed unless a real incompatibility is found.

## Risks / Trade-offs

- [Upstream 0.16.0/0.7.1 has an uninspected runtime/build incompatibility] → Mitigation: during apply, run generator tests and, if environment permits, smoke-generate/compile a sample; adjust templates/scripts only for confirmed incompatibility.
- [Stale version strings remain in docs/specs] → Mitigation: update living specs and version-facing docs/tests in the same change.

## Migration Plan

- Release a new `dala_new` version with updated defaults/changelog.
- Existing generated projects can bump their own `mix.exs`/`.tool-versions` deps; `--local` flow unchanged.

## Open Questions

<!-- None. -->
