# Design

## Context

See `proposal.md` for motivation. The three native screen templates under `priv/templates/dala.new/lib/__app_name__/` currently implement `render/1` by composing `Dala.Ui.Widgets.*` structs manually. The Dala 0.13 screen DSL (used via `use Dala.Screen`) supports a declarative `screen name: ... do ... end` block that compiles to the same UI structure. The generator emits these templates as EEx; EEx conditionals are evaluated at generation time, before Elixir compilation.

Constraints / observations:
- `HomeScreen` contains EEx conditionals (`simple_app`, `ml_enabled`) that change the rendered tree and the generated `handle_event` clauses.
- `InfoScreen` is static (no assigns, only a back event).
- `MlScreen` uses assigns (`@ml_status`, `@ml_output`) and a data helper (`run_burn_demo/0`) called from `mount/3` and `handle_event/3`. The helper does not compose UI; it only returns data. The repo AGENTS note about "complex screens..." applies to UI-composition helpers inside the DSL block, not data helpers.
- Existing spec `generated-ui-screens` is behavior-neutral about authoring form ("Widget-based and DSL-based screens SHALL use only props..." / DSL verification scenarios). No spec delta is required (`skip_specs: true`).

## Goals / Non-Goals

**Goals:**
- Express all three native screen templates (including Home `simple_app` variant) as Spark DSL screen blocks with equivalent UI structure, props, and events.
- Preserve generated module names, mount/event behavior, navigation targets, and ML demo behavior.
- Keep templates compatible with Dala 0.13 DSL validation (`mix dala.verify --dsl`).

**Non-Goals:**
- No behavior, copy, layout, prop, or navigation changes.
- No LiveView template changes.
- No generator logic changes (`DalaNew.ProjectGenerator`) unless a template-path issue is discovered during implementation (none observed).
- No conversion of MlScreen data flow to DSL attributes/computeds; it keeps explicit `mount/3` assigns.

## Decisions

### 1. Use top-level `screen name:` block (no `dala do` wrapper)
- **Decision:** Each converted template will declare `screen name: :home|:info|:ml do ... end` directly, without a `dala do`/`attributes` wrapper.
- **Rationale:** The screens do not declare DSL attributes; Dala's documented simple-screen form uses `screen name:` directly. This is the smallest equivalent change.
- **Alternative considered:** Wrap in `dala do ... end`. Rejected as unnecessary boilerplate for no-attribute screens.

### 2. Preserve `mount/3` and event handlers; remove only `render/1`
- **Decision:** Keep existing `mount/3`, `handle_event/3`, and `run_burn_demo/0` definitions. Remove the manual `render/1` functions.
- **Rationale:** DSL generates render; mount/events remain normal callbacks. Keeping mount explicit preserves current behavior and avoids relying on implicit defaults.
- **Alternative considered:** Remove `mount/3` where it only returns `{:ok, socket}`. Rejected to minimize behavioral surface area.

### 3. Represent MlScreen dynamic values with assign interpolation
- **Decision:** Use DSL text nodes with assign interpolation for status/output (e.g. `text "@ml_status", ...`), matching Dala DSL interpolation support.
- **Rationale:** MlScreen's UI structure is static; only two text values are dynamic. This fits the DSL without UI-composition helpers.
- **Alternatives considered:** (a) Keep MlScreen as `render/1` — rejected because user confirmed all three screens should convert, and no UI-composition helper blocks the DSL. (b) Introduce DSL attributes/computed values — rejected as unnecessary refactor.

### 4. Keep EEx conditionals around DSL blocks/content
- **Decision:** Retain EEx `<%= if ... %>` guards in templates, placed so the generated `.ex` contains valid DSL syntax.
- **Rationale:** EEx runs at generation time; the DSL macro sees only the rendered result. This preserves existing variant selection (`simple_app`, `ml_enabled`).
- **Alternative considered:** Duplicate templates per variant. Rejected; generator/template structure already uses EEx conditionals.

### 5. Use idiomatic DSL positional args for text/button
- **Decision:** Prefer the DSL's idiomatic positional form shown by Dala examples (`text "..." , opts`, `button "..." , opts`) and keyword props for containers (`scroll background: :background do ... end`).
- **Rationale:** Matches Dala 0.13 DSL examples and keeps generated code readable.
- **Alternative considered:** Keep keyword-only `text: "..."` style. Not chosen because examples favor positional text/button labels.

## Risks / Trade-offs

- [DSL syntax mismatch] A prop/name form that differs from Dala 0.13's DSL entities could fail compile/verify → Mitigation: use only props already present in templates and follow Dala 0.13 DSL examples; implementation should run `mix test` and, for a generated sample, `mix dala.verify --dsl` where available.
- [EEx + DSL formatting] EEx conditionals inside DSL blocks can produce awkward but valid code → Mitigation: keep conditionals at block/item boundaries already used by templates.
- [MlScreen interpolation/runtime behavior] Assign interpolation must resolve as it did in manual render → Mitigation: keep same assign keys/default flow and cover with generated-project verification during apply.

## Migration Plan

No deployment/migration. Template change takes effect for newly generated projects after installing the updated archive. Existing generated projects are unaffected.

## Open Questions

<!-- None. Scope and target form were clarified by the user; remaining work is straightforward template translation. -->
