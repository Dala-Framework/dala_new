# Tasks

## 1. Simple-App Home Template

- [x] 1.1 Update `priv/templates/dala.new/lib/__app_name__/home_screen.ex.eex` simple-app branch to a decorative modern single-screen layout that prominently displays `Đà Lạt` (no navigation/actions/extra screens), and verify by inspecting the rendered template branch contains `Đà Lạt` and no `push_screen`/demo navigation events.
- [x] 1.2 Update simple-app generator expectations in `test/dala_new/project_generator_test.exs` (and any related assertions) to cover the polished simple Home content while preserving single-screen/no-ML/no-demo-module invariants, and verify with `mix test test/dala_new/project_generator_test.exs`.

## 2. Default Home and App Wiring

- [x] 2.1 Update `priv/templates/dala.new/lib/__app_name__/app.ex.eex` and the default `HomeScreen` branch in `home_screen.ex.eex` to wire the new starter screen set (Home, Components, Profile, ML when enabled) with modern hero/layout and explicit Home navigation events, and verify by inspecting generated template wiring uses `Dala.Socket.push_screen/2` for each included destination.
- [x] 2.2 Update generator tests for default/non-simple generation to assert the new Home entry content and app screen list/navigation wiring (including `--no-ml` omitting ML action/screen but keeping other starter screens), and verify with `mix test test/dala_new/project_generator_test.exs`.

## 3. Showcase, Profile, and ML Screen Templates

- [x] 3.1 Add `priv/templates/dala.new/lib/__app_name__/components_screen.ex.eex` with a rich components/form showcase (grouped sections using valid Dala 0.13.x widgets/props) and a working back action, and verify the template defines `:go_back` using `Dala.Socket.pop/1` and includes representative input/display widgets.
- [x] 3.2 Add `priv/templates/dala.new/lib/__app_name__/profile_screen.ex.eex` with a realistic profile/settings layout (identity/header plus settings/info rows) and a working back action, and verify the template defines `:go_back` using `Dala.Socket.pop/1` and includes profile/settings UI elements.
- [x] 3.3 Replace `priv/templates/dala.new/lib/__app_name__/info_screen.ex.eex` with the new screen set wiring (remove old template if unused) and restyle `ml_screen.ex.eex` to match the modern layout while preserving the Burn demo behavior, and verify ML template still uses `Dala.ML`/`Dala.ML.Burn` APIs and provides a back action.
- [x] 3.4 Update generator tests/fixtures for generated screen files and content expectations (Components/Profile present, Info absent, ML conditional behavior unchanged), and verify with `mix test test/dala_new/project_generator_test.exs`.

## 4. Integration Verification

- [x] 4.1 Run focused generator tests for the touched native-template behavior and verify `mix test test/dala_new/project_generator_test.exs` passes.
- [x] 4.2 Smoke-generate native projects (default, `--no-ml`, and `--simple-app`) in a temp directory and verify expected screen files/navigation handlers exist for each variant; for the default generated project, run `mix compile` and `mix dala.verify --dsl` to confirm screens pass Dala 0.13.x validation.
