# Tasks

## 1. CLI options and generator inputs

- [x] 1.1 Add `--simple-app` and `--no-ml` options to `Mix.Tasks.Dala.New` (switches, defaults, usage/help text, option plumbing) and verify with `test/mix/tasks/dala.new_test.exs` cases for default ML-on behavior, `--no-ml`, and `--simple-app`.
- [x] 1.2 Extend `DalaNew.ProjectGenerator.assigns/2`/generator option handling to carry normalized variant flags (`simple_app`, ML enabled) for native and LiveView paths and verify with `test/dala_new/project_generator_test.exs` assertions for default and overridden assigns.

## 2. Native multi-screen starter and simple skeleton

- [x] 2.1 Replace the legacy native demo screen/data templates with the new default multi-screen starter (Home + Info + ML screen when enabled) and add variant-aware template filtering in `DalaNew.ProjectGenerator`; verify with `test/dala_new/project_generator_test.exs` that legacy demo files are absent and expected files exist for default and `--no-ml` generations.
- [x] 2.2 Implement the native `--simple-app` skeleton (`app.ex` + Home screen showing `Đà Lạt`, no extra screens/demo data/ML setup) and verify with generator tests that only the minimal screen/app files are emitted and the Home screen content contains `Đà Lạt`.
- [x] 2.3 Implement the native ML starter (startup `Dala.ML.setup()` wiring and an ML screen that demonstrates a Burn flow via public `Dala.ML`/`Dala.ML.Burn` APIs with visible status/output and graceful unavailable handling) and verify with template/generator tests plus `mix test test/dala_new/project_generator_test.exs`.

## 3. LiveView variant support

- [x] 3.1 Refactor `DalaNew.LiveViewGenerator`/`DalaNew.LiveViewPatcher` to support `--simple-app` and `--no-ml` (simple home-only starter, non-simple multi-screen starter, omit notes/CubDB for simple, omit ML content when disabled) and verify with `test/dala_new/live_view_generator_test.exs` and `test/dala_new/live_view_patcher_test.exs`.
- [x] 3.2 Add LiveView ML demo/simple-home content (Burn flow demo page and `Đà Lạt` home for simple variant) with ML setup only when enabled, and verify with LiveView generator tests covering `--liveview`, `--liveview --no-ml`, and `--liveview --simple-app`.

## 4. End-to-end verification

- [x] 4.1 Run `mix test` and confirm all updated generator/task tests pass for native and LiveView variant combinations.
- [x] 4.2 Run `mix test --include integration` (or the closest available integration subset in this environment) and confirm generated native/LiveView variant projects compile with the expected variant-specific files.
