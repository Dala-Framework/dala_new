# Tasks

## 1. Bump generator defaults and template metadata

- [x] 1.1 Update `DalaNew.ProjectGenerator` default versions to `dala 0.17.0` / `dala_dev 0.8.0` and confirm `mix.exs.eex` / `.tool-versions.eex` render the new pins (verify with `rg -n "0\\.17\\.0|0\\.8\\.0|0\\.16\\.0|0\\.7\\.1" lib/dala_new/project_generator.ex priv/templates/dala.new` showing only intended 0.17.0/0.8.0 defaults).
- [x] 1.2 Update version-named comments/labels in `lib/dala_new/live_view_patcher.ex` that describe current generated behavior to reference `dala_dev 0.8.0` where appropriate, keeping shim behavior unchanged (verify with `rg -n "0\\.7\\.1" lib/dala_new/live_view_patcher.ex` returning no stale current-default references).

## 2. Update user-facing guidance

- [x] 2.1 Update `lib/mix/tasks/dala.new.ex` moduledoc/help text and `README.md` to state generated projects target `dala 0.17.0` / `dala_dev 0.8.0` while preserving `--local` and native rebuild guidance (verify by reading the rendered/help text and `rg -n "0\\.16\\.0|0\\.7\\.1" README.md lib/mix/tasks/dala.new.ex` shows no stale defaults).
- [x] 2.2 Add a `CHANGELOG.md` entry describing the dala 0.17.0 / dala_dev 0.8.0 default bump and any template compatibility adjustment made (verify the new entry names both versions and the affected generator/template areas).

## 3. Refresh tests for new defaults

- [x] 3.1 Update `test/dala_new/project_generator_test.exs` version assertions/names to expect `0.17.0` / `0.8.0` for default generation and keep `--local` path-dep assertions intact (verify with `mix test test/dala_new/project_generator_test.exs`).
- [x] 3.2 Update `test/dala_new/live_view_patcher_test.exs` (and any other tests) that assert old current-default version strings/names to `0.17.0` / `0.8.0` as needed (verify with `mix test test/dala_new/live_view_patcher_test.exs`).

## 4. Verify template compatibility against dala 0.17.0 / dala_dev 0.8.0

- [x] 4.1 Run the full generator test suite (`mix test`) and confirm no stale default-version assertions remain (`rg -n "0\\.16\\.0|0\\.7\\.1" lib priv README.md test lib/mix/tasks/dala.new.ex` reviewed; only intentional historical changelog entries remain).
- [x] 4.2 Generate a native non-simple project with local `--local` paths (or path deps) against dala 0.17.0 / dala_dev 0.8.0, run `mix compile` and `mix dala.verify --dsl`, and fix any template incompatibility found; record the result in the change notes/PR (verify commands exit 0).
