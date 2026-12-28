# Spec Delta

## ADDED Requirements

### Requirement: LiveView generation honors template variants

LiveView project generation SHALL apply the selected template variant to the generated Phoenix/Dala starter content. A `--simple-app` LiveView project SHALL emit the minimal home page content and omit the default notes demo modules/routes. A non-simple LiveView project SHALL emit the default multi-screen starter and SHALL include or omit ML starter content according to `--no-ml`.

#### Scenario: Simple LiveView project omits notes demo

- **WHEN** a user runs `mix dala.new my_app --liveview --simple-app`
- **THEN** the generated project does not include the default notes demo context, database, or note routes and its home page shows `Đà Lạt`

#### Scenario: Default LiveView project includes selected starter content

- **WHEN** a user runs `mix dala.new my_app --liveview` without `--simple-app`
- **THEN** the generated project includes the default multi-screen LiveView starter and includes ML starter content unless `--no-ml` is specified

#### Scenario: LiveView no-ml project omits ML starter content

- **WHEN** a user runs `mix dala.new my_app --liveview --no-ml`
- **THEN** the generated LiveView project omits ML startup setup and ML demo route/page while keeping the non-simple multi-screen starter
