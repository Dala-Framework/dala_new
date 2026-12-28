# Design

## Context

The native Dala templates in `priv/templates/dala.new/lib/__app_name__/` currently generate three minimal screens (`HomeScreen`, `InfoScreen`, `MlScreen`) and an `app.ex` that wires them. The generator (`lib/dala_new/project_generator.ex`) selects templates by variant (`--simple-app`, `--no-ml`) and the existing specs (`generated-ui-screens`, `project-template-variants`) define the expected behavior. See `proposal.md` for motivation and `specs/` for requirement changes.

Constraints:
- Native templates only; do not touch LiveView generation/patching.
- Generated screens must compile and pass Dala 0.13.x DSL/UI validation with public APIs only.
- `--simple-app` remains a single-screen minimal variant (no extra screens/demo data/ML setup) but should look decorative/modern.
- Default (non-simple) template should showcase as many practical Dala components/use cases as possible while keeping navigation working (`push_screen` / `pop`).

## Goals / Non-Goals

**Goals:**
- Provide a modern, visually rich default native starter with real use-case screens and working navigation.
- Showcase a broad, representative set of Dala UI widgets with valid props/events.
- Keep simple-app output minimal in structure but polished in presentation.
- Keep ML demo behavior intact when ML is enabled.

**Non-Goals:**
- Changing LiveView templates or the `--liveview` generation path.
- Adding new generator CLI options or new runtime dependencies.
- Guaranteeing backward compatibility with previous generated screen module names/content (except variant rules captured in specs).
- Building a full production app; this remains starter/demo content.

## Decisions

### 1. Screen set and navigation wiring
- **Decision:** Replace `InfoScreen` with `ComponentsScreen` and `ProfileScreen` for the default template. Keep `HomeScreen` as root and `MlScreen` only when `ml_enabled`.
- **Rationale:** Gives two realistic non-ML use cases (component showcase + profile/settings) and preserves the ML demo path. Home becomes the navigation hub.
- **Alternatives considered:**
  - Keep `InfoScreen` and add more screens: adds clutter and keeps a low-value placeholder screen.
  - Add many more screens: increases maintenance and risk of invalid widget prop usage; three/four screens are enough to feel rich.

### 2. Rendering style for rich screens
- **Decision:** Use `render/1` with `Dala.Ui.Widgets.*` for default rich screens (`HomeScreen`, `ComponentsScreen`, `ProfileScreen`, restyled `MlScreen`) and keep simple `HomeScreen` as either DSL or simple `render/1` (prefer `render/1` for consistency in the new templates).
- **Rationale:** `render/1` avoids DSL entity limitations and makes it safe to compose larger component trees. AGENTS guidance allows/encourages this for complex screens.
- **Alternatives considered:**
  - Use Spark DSL `screen do ... end` for all: simpler for tiny screens but risks DSL-entity gaps for a broad component showcase.

### 3. Component selection strategy
- **Decision:** Use a curated "real use case" set that maps to known widget modules: layout/containers (`scroll`, `column`, `row`, `box`, `card`, `divider`, `spacer`), content/basic (`text`, `icon`, `avatar`, `badge`, `button`), inputs (`text_field`, `search_bar`, `switch`/`toggle`, `checkbox`, `radio`, `slider`, `chip`, `segmented_button`, `dropdown_select`, `date_picker`, `time_picker`), feedback/status (`progress_bar`, `activity_indicator`), and list-style rows where supported.
- **Rationale:** Demonstrates breadth without inventing unsupported props/components. Covers the user's "show as much as possible" request with practical compositions.
- **Alternatives considered:**
  - Try to include every widget: high risk of invalid props/runtime assumptions (e.g. camera/webview/media specifics) and noisy UX.

### 4. Simple-app presentation
- **Decision:** Keep a single `HomeScreen` that prominently displays `Đà Lạt` with decorative modern layout (hero/card/icon/spatial hierarchy), no navigation actions, no ML setup.
- **Rationale:** Satisfies "decor that more beauty" while preserving the simple single-screen contract.

### 5. Navigation/event contract
- **Decision:** Home emits explicit navigation events (`:open_components`, `:open_profile`, `:open_ml` when enabled) that call `Dala.Socket.push_screen/2` (or `/3` with default params). Child screens implement a back action (`:go_back`) that calls `Dala.Socket.pop/1`.
- **Rationale:** Matches existing Dala screen navigation pattern and is easy to verify by inspection/tests.

## Risks / Trade-offs

- [Widget prop mismatch with Dala 0.13.x] → Mitigation: during implementation, confirm each used component/prop against `Dala.Ui.Widgets.*` and generated-project compile/`mix dala.verify --dsl`; prefer common props (`padding`, `text_size`, `text_color`, `background`, `fill_width`, `on_tap`, `value`, `on_change`).
- [Spec change breaks existing generator tests] → Mitigation: update tests to assert new screen set/content while preserving variant invariants (simple single-screen, no-ml still multi-screen, ML default).
- [Showcase becomes visually busy/unusable] → Mitigation: group components into labeled cards/sections with consistent spacing and short labels.
- [Removing `InfoScreen` breaks assumptions] → Mitigation: update app wiring, template selection, and tests in the same change; no LiveView references to native Info screen.

## Migration Plan

- No runtime migration. This is a generator template output change.
- Rollback: revert the template/spec/test changes and regenerate projects.
- Verification (implementation phase): generate default and `--simple-app` projects, compile them, run `mix dala.verify --dsl` for native default, and manually inspect generated navigation handlers (`push_screen`/`pop`).

## Open Questions

- None blocking. Component-by-component prop compatibility will be confirmed against the Dala 0.13.x widget API during implementation (no spec/approach change expected).
