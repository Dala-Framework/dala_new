# Design

## Context

The native generator renders every `*.eex` template under `priv/templates/dala.new/` (see `DalaNew.ProjectGenerator.render_templates/3`) and the LiveView generator runs `mix phx.new` then patches/generates a fixed notes starter (`DalaNew.LiveViewGenerator.generate_notes_app/3`, `DalaNew.LiveViewPatcher` note/liveview content). The CLI (`Mix.Tasks.Dala.New`) currently supports platform/local/liveview/no-install options only. Existing specs (`generated-ui-screens`, `liveview-generation`) assume the current demo/notes starter contents.

Constraints:
- Planning only; this document defines implementation approach for a follow-up apply.
- Do not break the LiveView Phoenix-owned file blocklist (`DalaNew.LiveViewGenerator.liveview_phoenix_owned?/3`).
- Generated code must use current dala 0.12.x public APIs (see `openspec/specs/`).
- "Simple app" and "ML default on / --no-ml" must work for both native and `--liveview` (confirmed).

## Goals / Non-Goals

**Goals:**
- Add `--simple-app` and `--no-ml` CLI options and propagate them through generator assigns/options.
- Make the default (non-simple) native template a small multi-screen starter and remove the legacy demo screen/data set.
- Make ML starter content default for non-simple projects, with a Burn-flow demo screen/page; allow opt-out via `--no-ml`.
- Make LiveView generation variant-aware with equivalent outcomes (simple skeleton home, default multi-screen, ML on/off).
- Keep generated projects compile-ready and aligned with existing specs except where deltas intentionally change behavior.

**Non-Goals:**
- Adding new runtime ML features to the `dala` framework (use existing `Dala.ML`/`Dala.ML.Burn` APIs only).
- Changing dependency versions, deploy/provision flows, or Android/iOS boilerplate unrelated to variant content.
- Supporting arbitrary template names/packs beyond the two requested modes.

## Decisions

### 1) Represent variants as explicit generator options/assigns
**Decision:** Add boolean options `simple_app` and `ml` (default `ml: true`) in `Mix.Tasks.Dala.New`, pass through generator opts, and expose normalized assigns (e.g. `simple_app`, `ml_enabled`) from `DalaNew.ProjectGenerator.assigns/2`.
**Rationale:** Keeps selection explicit across native and LiveView paths and makes templates/patchers deterministic.
**Alternatives:** Infer from app name or add a single `--template` enum. Rejected because the request specifies concrete flags and defaults.

### 2) Native template selection by filtering + EEx conditionals
**Decision:** Keep one template tree under `priv/templates/dala.new/` and make it variant-aware:
- mark template files as variant-specific by path (e.g. ML screen template only emitted when ML enabled; demo-only files removed/replaced).
- add a small generator filter (or path-based skip list) so `render_templates/3` does not emit files excluded by `simple_app`/`ml`.
- use EEx conditionals in `app.ex.eex` and `home_screen.ex.eex` for small wiring/content differences.
**Rationale:** Minimizes duplication and keeps platform boilerplate shared.
**Alternatives:** Separate template roots per variant. Rejected due to high duplication and drift risk.

### 3) Default native multi-screen starter composition (assumption)
**Decision:** Default non-simple native starter becomes:
- `HomeScreen` (navigation hub)
- `InfoScreen` (small secondary screen; keeps non-simple starter multi-screen even when `--no-ml` is used)
- `MlScreen` (Burn flow demo) only when ML enabled
Legacy demo files (`audio/camera/dice/list/storage/text/webview/round/rounds/db` screens/modules) are removed from the default template set.
`--simple-app` emits only minimal `App` + `HomeScreen` showing `Đà Lạt`.
**Rationale:** Satisfies "multi-screen", "don't keep current demo screen set", and "ML default on / disable by option" without leaving `--no-ml` as a single-screen app. (Assumption confirmed by user "ok" to a small multi-screen default.)
**Alternatives:** Keep one old demo screen. Rejected by user clarification.

### 4) Burn ML demo is safe, local, and visible
**Decision:** The ML screen demonstrates a Burn flow through public `Dala.ML`/`Dala.ML.Burn` APIs with local, small operations (setup/status + a tiny tensor/model inference-style computation) and renders status/output in UI; no network services and no large training job.
**Rationale:** Matches request (Burn flow) while remaining runnable on-device/simulator per Dala ML caveats.
**Alternatives:** Training demo. Rejected due to memory/time risk on mobile.

### 5) LiveView generation becomes variant-aware
**Decision:** Branch LiveView patching by variant:
- `--simple-app`: generate minimal `DalaScreen`/`DalaApp` wiring and a simple Phoenix home page/live route showing `Đà Lạt`; skip notes DB/context/liveviews and skip CubDB injection.
- default non-simple: replace notes starter with a small multi-screen LiveView starter (home + about/info + ML demo page when enabled).
- `--no-ml`: omit ML setup/demo route/page but keep non-simple multi-screen starter.
ML setup for LiveView ML-enabled variant is invoked from generated app startup (e.g. `DalaApp`/application path) using `Dala.ML.setup()`.
**Rationale:** Applies the same user-visible variant semantics to `--liveview` mode while preserving existing Dala bridge/port/config wiring.
**Alternatives:** Only support variants for native mode. Rejected (user requested liveview support).

### 6) CLI validation and help text
**Decision:** Extend option parsing/usage text in `Mix.Tasks.Dala.New` for `--simple-app` and `--no-ml`; keep platform conflict validation unchanged. `--simple-app` takes precedence for content shape (ML content not emitted).
**Rationale:** Matches existing CLI style (`--no-*` flags) and avoids ambiguous combinations.
**Alternatives:** Error on `--simple-app --no-ml`. Rejected as unnecessary friction.

## Risks / Trade-offs

- [Template drift / missed file cleanup] → Add/adjust generator tests to assert removed legacy files are absent and required variant files are present.
- [LiveView notes-specific code paths remain hardcoded] → Refactor `generate_notes_app`/patch helpers into variant-aware content generation with clear branch coverage.
- [Burn demo may be unavailable on some environments] → Demo must handle unavailable backend gracefully and display status/error text (no crash).
- [Spec compatibility with existing tests] → Update tests and spec deltas together; keep dala 0.12.x API usage checks.

## Migration Plan

1. Add/adjust CLI options and generator assigns.
2. Replace native templates with variant-aware starter templates; update render/copy filtering.
3. Refactor LiveView generator/patcher content for simple/default/ML variants.
4. Update tests and docs/help text; run `mix test` and `mix test --include integration` before publish.
5. Rollback: revert generator/template changes; no data migration (affects newly generated projects only).

## Open Questions

- None blocking. The default non-simple screen set is an assumption recorded above (Home + Info + ML when enabled; Home + Info when `--no-ml`; Home only for `--simple-app`).
