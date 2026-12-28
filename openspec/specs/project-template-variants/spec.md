# Project Template Variants Specification

## Purpose

Defines selectable project starter variants for `mix dala.new` so generated apps can start as a minimal skeleton or as a default multi-screen template with optional machine-learning demo content.

## Requirements

### Requirement: Generator supports simple skeleton variant
The generator SHALL support a `--simple-app` option for native and `--liveview` project generation. When `--simple-app` is selected, the generated project SHALL contain only the minimal application wiring and a Home screen that prominently displays the text `Đà Lạt`, with no additional demo screens, no demo data modules, and no machine-learning setup or demo screen. The native simple-app Home screen MAY include decorative visual presentation, but it MUST remain a single-screen minimal starter.

#### Scenario: Native simple app generation
- **WHEN** a user runs `mix dala.new my_app --simple-app`
- **THEN** the generated native project compiles as a minimal app whose Home screen prominently shows `Đà Lạt` with no other demo screens or demo data modules generated

#### Scenario: LiveView simple app generation
- **WHEN** a user runs `mix dala.new my_app --liveview --simple-app`
- **THEN** the generated LiveView project includes the minimal LiveView/Dala wiring and a home page that shows `Đà Lạt` without the default notes demo content

### Requirement: Default generation produces a multi-screen starter
When `--simple-app` is not selected, the generator SHALL produce a multi-screen starter project. The default starter SHALL include a Home screen and at least one additional navigable screen in both native and LiveView generation modes.

#### Scenario: Native default generation is multi-screen
- **WHEN** a user runs `mix dala.new my_app` without `--simple-app`
- **THEN** the generated native project contains a Home screen and at least one additional screen reachable from the app's navigation

#### Scenario: LiveView default generation is multi-screen
- **WHEN** a user runs `mix dala.new my_app --liveview` without `--simple-app`
- **THEN** the generated LiveView project contains a home route and at least one additional navigable route/page

### Requirement: Machine-learning template is enabled by default
When `--simple-app` is not selected, the generator SHALL include machine-learning starter content by default. The generator SHALL support a `--no-ml` option that disables machine-learning starter content. The `--no-ml` option MUST NOT convert a non-simple project into a single-screen app.

#### Scenario: Default generation includes ML starter
- **WHEN** a user generates a non-simple project without `--no-ml`
- **THEN** the generated project includes machine-learning startup setup and an ML demo screen/page

#### Scenario: No-ML generation omits ML starter
- **WHEN** a user generates a non-simple project with `--no-ml`
- **THEN** the generated project omits machine-learning startup setup and the ML demo screen/page while still containing a multi-screen starter

#### Scenario: Simple app excludes ML starter
- **WHEN** a user generates a project with `--simple-app`
- **THEN** the generated project omits machine-learning startup setup and the ML demo screen/page even when `--no-ml` is not passed
