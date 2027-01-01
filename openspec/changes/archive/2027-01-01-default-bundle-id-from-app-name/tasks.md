# Tasks

## 1. Emit default bundle id in generated dala.exs

- [x] 1.1 Update `priv/templates/dala.new/dala.exs.eex` to include `bundle_id` in `config :dala_dev` using the existing computed `bundle_id` assign, and update native generator tests in `test/dala_new/project_generator_test.exs` to assert generated `dala.exs` contains the default bundle id (`"com.example.<app_name>"`) and honors `DALA_BUNDLE_PREFIX`; verify with `mix test test/dala_new/project_generator_test.exs`.
- [x] 1.2 Update LiveView generator tests in `test/dala_new/project_generator_test.exs` to assert generated LiveView `dala.exs` contains the default `bundle_id` in `config :dala_dev` while preserving existing LiveView config keys; verify with `mix test test/dala_new/project_generator_test.exs --include integration`.

## 2. Verify generator output

- [ ] 2.1 Run `mix test` to confirm the generator test suite passes with the new default `bundle_id` config; verify the command exits 0.
