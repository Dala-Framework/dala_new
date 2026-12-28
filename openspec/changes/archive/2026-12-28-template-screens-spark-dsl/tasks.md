# Tasks

## 1. Convert native screen templates to Spark DSL

- [x] 1.1 Update `priv/templates/dala.new/lib/__app_name__/home_screen.ex.eex` to use a `screen name: :home do ... end` Spark DSL block for both the `simple_app` and default branches; keep existing `mount/3` and `handle_event/3` clauses and preserve the same UI props/text/events. Verify by inspecting the template has no `Dala.Ui.Widgets.*` calls and no manual `render/1`.
- [x] 1.2 Update `priv/templates/dala.new/lib/__app_name__/info_screen.ex.eex` to use a `screen name: :info do ... end` Spark DSL block; keep `mount/3` and `go_back` handler unchanged. Verify by inspecting the template has no `Dala.Ui.Widgets.*` calls and no manual `render/1`.
- [x] 1.3 Update `priv/templates/dala.new/lib/__app_name__/ml_screen.ex.eex` to use a `screen name: :ml do ... end` Spark DSL block with assign interpolation for status/output; keep `mount/3`, `handle_event/3`, and `run_burn_demo/0` unchanged. Verify by inspecting the template has no `Dala.Ui.Widgets.*` calls and no manual `render/1`.

## 2. Verify generator output

- [x] 2.1 Run `mix test` and confirm it passes (covers generator/template unit tests). If a template regression is exposed, fix the affected template and rerun until green.
- [x] 2.2 Run an integration smoke check for native generation (`mix test --include integration` or the smallest relevant integration test) and confirm generated native projects compile with the DSL-based screens. Record the command/result in the implementation notes or PR.
