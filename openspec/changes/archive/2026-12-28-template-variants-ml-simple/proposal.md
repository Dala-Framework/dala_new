# Proposal

## Why

`mix dala.new` currently emits one fixed native demo app (a large feature showcase with DB/round demo files) and a fixed LiveView notes starter, with no way to generate a minimal skeleton or an ML-focused starter. This makes the default template noisy for new projects and misses an easy on-ramp for Dala's ML/Burn capabilities.

## What Changes

- Replace the current default native demo screen set with a smaller multi-screen starter template (no legacy Text/List/Dice/WebView/Audio/Camera/Storage/DB/Round demo set).
- Add a machine-learning starter template that is **default on** for generated projects and can be disabled with `--no-ml`.
- The ML starter includes app-start ML setup and an ML demo screen that demonstrates a Burn flow (`Dala.ML.Burn`) as the default ML example.
- Add `--simple-app` to generate a skeleton-only app: minimal app wiring plus a Home screen that displays `Đà Lạt` (no extra demo screens, no demo data modules, no ML setup/screen).
- Apply template variant selection to both native generation and `--liveview` generation (LiveView starter shape follows the selected variant).
- Update generator CLI/help/docs/tests to cover the new options and generated output.

## Capabilities

### New Capabilities
- `project-template-variants`: Selectable project starter variants (`default` multi-screen, `--simple-app` skeleton) and ML template inclusion (default on, `--no-ml` opt-out) across native and LiveView generation.

### Modified Capabilities
- `generated-ui-screens`: The default generated native screen set and screen-content requirements change (new multi-screen starter + Burn ML demo screen; legacy demo-screen-specific requirements are replaced).
- `liveview-generation`: LiveView generation must honor template variant options and emit the corresponding starter wiring/content while preserving dala 0.12.0 / dala_dev 0.5.0 compatibility.

## Impact

- Affected code: `lib/mix/tasks/dala.new.ex` (option parsing/help), `lib/dala_new/project_generator.ex` (assigns/render selection), `lib/dala_new/live_view_generator.ex` / `lib/dala_new/live_view_patcher.ex` (variant-aware LiveView scaffolding), templates under `priv/templates/dala.new/`.
- Affected tests: `test/mix/tasks/dala.new_test.exs`, `test/dala_new/project_generator_test.exs`, `test/dala_new/live_view_generator_test.exs`, and related patcher/tests for generated content.
- APIs/behavior: new CLI flags (`--simple-app`, `--no-ml`); default generated project contents change (new-project generation only).
- Dependencies: no new hex dependencies expected; generated ML template uses existing Dala ML/Burn APIs (`Dala.ML`, `Dala.ML.Burn`).
