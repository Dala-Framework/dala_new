# Tasks

## 1. Bump generator version defaults

- [x] 1.1 Update `@dala_version` to `"0.18.0"` and `@dala_dev_version` to `"0.10.1"` in `lib/dala_new/project_generator.ex`, and update any versioned comments/labels in `lib/dala_new/live_view_patcher.ex` that describe the generated target; verify with `rg -n "0\\.17\\.0|0\\.8\\.0" lib` returns no stale generator defaults.
- [x] 1.2 Update version assertions in `test/dala_new/project_generator_test.exs` and `test/dala_new/live_view_patcher_test.exs` to expect dala 0.18.0 / dala_dev 0.10.1 (including Hex pin strings, tool-versions, and local-mode negative assertions); verify with `mix test test/dala_new/project_generator_test.exs test/dala_new/live_view_patcher_test.exs`.

## 2. Update user-facing guidance

- [x] 2.1 Update `README.md` to describe generated projects targeting dala 0.18.0 / dala_dev 0.10.1 while keeping `--local` and native rebuild guidance unchanged; verify the README contains the new versions and no stale 0.17.0/0.8.0 target text.
- [x] 2.2 Add a `CHANGELOG.md` entry documenting the dala 0.18.0 / dala_dev 0.10.1 template and version update; verify the entry names both versions and the affected generator surfaces.

## 3. Compatibility verification

- [x] 3.1 Run `mix test` in this repo and confirm all tests pass with the updated defaults.
- [x] 3.2 Generate a sample native project (default and `--local` as needed) and verify it compiles and passes `mix dala.verify --dsl` against local dala 0.18.0 / dala_dev 0.10.1 checkouts; if an incompatibility is found, adjust generated templates minimally and add/refresh the covering test before marking complete.
