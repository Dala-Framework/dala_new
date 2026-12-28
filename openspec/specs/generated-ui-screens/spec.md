# Generated Ui Screens Specification

## Purpose

Defines the behavior of sample screens emitted by `mix dala.new` so they compile
and run against dala 0.12.0 public APIs and pass the framework's strict UI
validation.

## Requirements

### Requirement: Generated screens pass strict dala 0.13.0 UI validation

Every generated screen module SHALL compile against dala 0.13.0 without unknown
component, unknown prop, undefined `@ref`, or invalid handler diagnostics.
Widget-based and DSL-based screens SHALL use only props and event shapes
supported by the dala 0.13.0 component catalog.

#### Scenario: Generated project compiles cleanly

- **WHEN** a newly generated native project is compiled with local dala 0.13.0 and dala_dev 0.6.0 path dependencies
- **THEN** `mix compile` succeeds and generated screen modules emit no DSL verification errors

#### Scenario: Generated screens pass verification

- **WHEN** `mix dala.verify --dsl` runs against a generated non-simple native project
- **THEN** verification succeeds for all generated screens included by the selected template variant

### Requirement: Generated screens use current runtime APIs

Generated app and screen modules SHALL use dala 0.13.0 public runtime entry
points (application start, screen start, websocket/WebView messaging, theme and
state APIs, list renderer registration) without referencing modules or
functions removed or renamed in dala 0.9 through 0.13.

#### Scenario: Default starter screens use supported runtime calls

- **WHEN** the generated native starter app and its generated screens are inspected and compiled
- **THEN** all referenced Dala modules and call shapes exist in dala 0.13.0 and no removed module names remain

### Requirement: Default ML screen demonstrates a Burn flow

When machine-learning starter content is enabled, the generated native template SHALL include an ML demo screen that demonstrates a Burn-based flow through Dala's public ML APIs. The screen SHALL present a visible result or status from that flow so the generated project demonstrates ML usage without requiring external services.

#### Scenario: ML screen shows Burn demo output

- **WHEN** a user generates a non-simple native project with ML enabled and opens the ML demo screen
- **THEN** the screen runs or displays the result of a Burn-based ML demo flow and shows its status or output in the UI

#### Scenario: ML screen uses supported Dala ML APIs

- **WHEN** the generated ML demo screen is inspected and compiled
- **THEN** it uses public `Dala.ML`/`Dala.ML.Burn` APIs available in dala 0.13.0 and does not reference removed or internal ML module names

### Requirement: Default starter Home screen presents a clear entry layout

When `--simple-app` is not selected, the generated native Home screen SHALL present the app name, a short descriptive subtitle, and navigation actions for each starter screen included by the selected variant. The layout SHALL separate the header/description area from navigation actions with clear spacing so the screen reads as a starter entry point.

#### Scenario: Default starter shows polished Home entry content

- **WHEN** a user generates a non-simple native project with default options
- **THEN** the Home screen shows the app name, a short descriptive subtitle, and an action to open the Info screen

#### Scenario: ML-enabled starter includes ML navigation action

- **WHEN** a user generates a non-simple native project with ML enabled
- **THEN** the Home screen includes an action to open the ML demo screen alongside the other starter navigation actions
