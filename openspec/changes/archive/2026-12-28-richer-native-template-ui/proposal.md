# Proposal

## Why

The native `mix dala.new` starter templates are functionally minimal (three sparse screens with plain text/buttons), which makes the generated app feel like a placeholder rather than a modern Dala starting point. Updating the default native template to showcase richer, real-world screen patterns gives new projects a better visual baseline and a clearer reference for composing Dala UI.

## What Changes

- Redesign the native default (non-`--simple-app`) starter as a richer multi-screen showcase with modern visual layout (clear hierarchy, cards/surfaces, spacing, icons/avatars/badges/progress and form controls where appropriate).
- Add new starter screens/use cases to the native default template: `HomeScreen` (dashboard/hero entry), `ComponentsScreen` (UI controls/form showcase), and `ProfileScreen` (profile/settings-style use case), with navigation actions from Home.
- Keep `MlScreen` as the ML demo use case when ML starter content is enabled (default for non-simple apps), restyled to match the new design and reachable from Home.
- Keep the `--simple-app` native variant as a single-screen app (no extra demo screens, no demo data modules, no ML setup/screen), but replace the current bare `Đà Lạt`-only layout with a more decorative, modern single-screen presentation.
- Update native template wiring (`app.ex` screen list/navigation root, screen templates, and generator template selection expectations/tests) so generated navigation works (`push_screen` / `pop`) for the new screen set.
- **BREAKING** (template output): generated native screen modules/content for the default and simple variants change (including replacing `InfoScreen` with the new starter screen set and changing the simple Home screen content).

## Capabilities

### New Capabilities

<!-- None. This change evolves existing template-generation capabilities. -->

### Modified Capabilities
- `generated-ui-screens`: update requirements for the default native Home/ML screen content and add requirements for the new starter showcase screens and navigation completeness.
- `project-template-variants`: update the simple-app native Home screen content requirement (still single-screen/minimal variant, but visually decorative rather than text-only `Đà Lạt`) while preserving variant-selection/ML inclusion rules.

## Impact

- Affected code: `priv/templates/dala.new/lib/__app_name__/app.ex.eex`, `priv/templates/dala.new/lib/__app_name__/home_screen.ex.eex`, `priv/templates/dala.new/lib/__app_name__/info_screen.ex.eex` (replaced/removed), `priv/templates/dala.new/lib/__app_name__/ml_screen.ex.eex`, new native screen templates under `priv/templates/dala.new/lib/__app_name__/`, and possibly `lib/dala_new/project_generator.ex` if template-selection logic/comments need adjustment.
- Affected tests: `test/dala_new/project_generator_test.exs` (and any golden/expectation tests) for generated screen files, content, and navigation wiring.
- APIs/dependencies: no new deps; templates must continue to use public Dala 0.13.x APIs/components supported by the generated project (no LiveView template changes).
- Systems: native `mix dala.new` generated project output only; LiveView generation behavior is out of scope.