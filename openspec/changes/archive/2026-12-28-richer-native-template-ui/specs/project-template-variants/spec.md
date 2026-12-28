# Spec Delta

## MODIFIED Requirements

### Requirement: Generator supports simple skeleton variant
The generator SHALL support a `--simple-app` option for native and `--liveview` project generation. When `--simple-app` is selected, the generated project SHALL contain only the minimal application wiring and a Home screen that prominently displays the text `Đà Lạt`, with no additional demo screens, no demo data modules, and no machine-learning setup or demo screen. The native simple-app Home screen MAY include decorative visual presentation, but it MUST remain a single-screen minimal starter.

#### Scenario: Native simple app generation
- **WHEN** a user runs `mix dala.new my_app --simple-app`
- **THEN** the generated native project compiles as a minimal app whose Home screen prominently shows `Đà Lạt` with no other demo screens or demo data modules generated

#### Scenario: LiveView simple app generation
- **WHEN** a user runs `mix dala.new my_app --liveview --simple-app`
- **THEN** the generated LiveView project includes the minimal LiveView/Dala wiring and a home page that shows `Đà Lạt` without the default notes demo content
