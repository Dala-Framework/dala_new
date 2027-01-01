# Tasks

## 1. Update generator version targets

- [x] 1.1 Update `@dala_version` to `"0.20.0"` and `@dala_dev_version` to `"0.14.1"` in `lib/dala_new/project_generator.ex`, and update version-named help/comments in `lib/mix/tasks/dala.new.ex` and `lib/dala_new/live_view_patcher.ex` to reference dala 0.20.0 / dala_dev 0.14.1; verify no stale target-version strings remain in code with `rg "0\.18\.0|0\.10\.1" lib/`.
- [x] 1.2 Update version assertions and version-named test descriptions in `test/dala_new/project_generator_test.exs` and `test/dala_new/live_view_patcher_test.exs` to expect dala 0.20.0 / dala_dev 0.14.1; verify with `mix test test/dala_new/project_generator_test.exs test/dala_new/live_view_patcher_test.exs`.

## 2. Update user-facing documentation

- [x] 2.1 Update `README.md` generated-project target text to dala 0.20.0 / dala_dev 0.14.1; verify with `rg "0\.20\.0|0\.14\.1" README.md` and confirm no stale 0.18.0/0.10.1 target references remain in `README.md`.

## 3. Verify

- [x] 3.1 Run `mix test` and confirm the full suite passes with the updated version targets.

## Workflow follow-up

- Add a CHANGELOG.md entry summarizing the dala 0.20.0 / dala_dev 0.14.1 template and version updates when the change is released.
- Archive the change after implementation and review are complete.
