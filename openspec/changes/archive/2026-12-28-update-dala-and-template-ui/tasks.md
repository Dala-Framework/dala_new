# Tasks

## 1. Bump generator version targets

- [x] 1.1 Update `DalaNew.ProjectGenerator` default version constants/dep strings to `dala 0.13.0` and `dala_dev 0.6.0` (keeping `--local` path deps unchanged) and verify by running `mix test test/dala_new/project_generator_test.exs`.
- [x] 1.2 Update version-related generator tests to assert `0.13.0`/`0.6.0` for default generation, `.tool-versions`, and `dala.exs`/`mix.exs` expectations; verify the updated tests pass with `mix test test/dala_new/project_generator_test.exs`.
- [x] 1.3 Update user-facing version guidance in `README.md` and `mix dala.new` help text to reference `dala 0.13.0` / `dala_dev 0.6.0`; verify by running `mix test` (or targeted tests covering help/output) and confirming no `0.12.1`/`0.5.0` default-target references remain in those files.

## 2. Align templates and release notes

- [x] 2.1 Update native template metadata/config (`priv/templates/dala.new/.tool-versions.eex`, `priv/templates/dala.new/dala.exs.eex`, and any version-pinned comments) to match `dala 0.13.0` / `dala_dev 0.6.0`; verify by generating a temp project and confirming emitted `.tool-versions` and `dala.exs` contain the new versions.
- [x] 2.2 Add a `CHANGELOG.md` entry describing the `dala 0.13.0` / `dala_dev 0.6.0` target update and template UI polish; verify the entry is present and references the new versions.

## 3. Improve default starter screens

- [x] 3.1 Refresh `priv/templates/dala.new/lib/__app_name__/home_screen.ex.eex` (non-simple variant) to show a clearer entry layout (app name, short descriptive subtitle, and navigation actions for included starter screens) with improved spacing/hierarchy using supported Dala widgets; verify by updating/generating tests that inspect the rendered template output.
- [x] 3.2 Apply small consistency polish to `priv/templates/dala.new/lib/__app_name__/info_screen.ex.eex` and `priv/templates/dala.new/lib/__app_name__/ml_screen.ex.eex` without changing navigation or ML flow behavior; verify by running template/generator tests covering these screens.
- [x] 3.3 Add or adjust generator tests to assert the default Home screen includes the new descriptive subtitle/layout markers and still includes Info/ML navigation actions when enabled; verify with `mix test test/dala_new/project_generator_test.exs`.

## 4. Verification

- [x] 4.1 Run `mix test` and confirm all generator/template tests pass with the new version targets and screen expectations.
- [x] 4.2 Confirm the open question in `design.md` (whether LiveView-generated UI needs equivalent polish) with the maintainer during implementation; if it requires UI changes, record/handle as follow-up scope before archive.

## Workflow follow-up

- Archive the change after implementation and review requirements are satisfied.
- Verify the archived result.
