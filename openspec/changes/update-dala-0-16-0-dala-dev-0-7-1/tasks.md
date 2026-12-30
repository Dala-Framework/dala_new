# Tasks

## 1. Bump default Dala/DalaDev targets

- [x] 1.1 Update `DalaNew.ProjectGenerator` default version constants to `dala 0.16.0` and `dala_dev 0.7.1` (keep `--local` path dep resolution unchanged). Verify by running `mix test test/dala_new/project_generator_test.exs`.
- [x] 1.2 Update version-pinned generator tests and any version-facing expectations (`test/dala_new/project_generator_test.exs`, `test/dala_new/live_view_patcher_test.exs` as needed) to `0.16.0` / `0.7.1`. Verify with `mix test test/dala_new/project_generator_test.exs test/dala_new/live_view_patcher_test.exs`.
- [x] 1.3 Update version-facing docs/help (`README.md`, `lib/mix/tasks/dala.new.ex` moduledoc) to `dala 0.16.0` / `dala_dev 0.7.1`. Verify by confirming no stale default-target `0.15.0`/`0.7.0` strings remain in those files (except unrelated historical notes, if any).

## 2. Confirm upstream compatibility and finalize metadata

- [x] 2.1 Confirm dala 0.16.0 / dala_dev 0.7.1 require no generated template or build-script code changes in this repo (beyond version pins); if a concrete incompatibility is found, apply the minimal template/script fix and add/update the covering test in the same change. Verify by running `mix test test/dala_new/project_generator_test.exs test/dala_new/live_view_patcher_test.exs` after any fix.
- [x] 2.2 Add a `CHANGELOG.md` entry and bump `mix.exs` package version for the release that carries the new defaults. Verify `mix compile` succeeds and the changelog entry names `dala 0.16.0` / `dala_dev 0.7.1`.

## Workflow follow-up

- Archive the change after the project's review requirements are satisfied.
- Verify the archived result.
