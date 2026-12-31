# Generated Ui Screens Specification

## Purpose

Defines the behavior of sample screens emitted by `mix dala.new` so they compile
and run against dala 0.12.0 public APIs and pass the framework's strict UI
validation.

## Requirements
### Requirement: Generated screens pass strict dala 0.18.0 UI validation

Every generated screen module SHALL compile against dala 0.18.0 without unknown
component, unknown prop, undefined `@ref`, or invalid handler diagnostics.
Widget-based and DSL-based screens SHALL use only props and event shapes
supported by the dala 0.18.0 component catalog.

#### Scenario: Generated project compiles cleanly

- **WHEN** a newly generated native project is compiled with local dala 0.18.0 and dala_dev 0.10.1 path dependencies
- **THEN** `mix compile` succeeds and generated screen modules emit no DSL verification errors

#### Scenario: Generated screens pass verification

- **WHEN** `mix dala.verify --dsl` runs against a generated non-simple native project
- **THEN** verification succeeds for all generated screens included by the selected template variant

### Requirement: Generated screens use current runtime APIs

Generated app and screen modules SHALL use dala 0.18.0 public runtime entry
points (application start, screen start, websocket/WebView messaging, theme and
state APIs, list renderer registration) without referencing modules or
functions removed or renamed in dala 0.9 through 0.18.

#### Scenario: Default starter screens use supported runtime calls

- **WHEN** the generated native starter app and its generated screens are inspected and compiled
- **THEN** all referenced Dala modules and call shapes exist in dala 0.18.0 and no removed module names remain

### Requirement: Default ML screen demonstrates a Burn flow

When machine-learning starter content is enabled, the generated native template SHALL include an ML demo screen that demonstrates a Burn-based flow through Dala's public ML APIs. The screen SHALL present a visible result or status from that flow so the generated project demonstrates ML usage without requiring external services.

#### Scenario: ML screen shows Burn demo output

- **WHEN** a user generates a non-simple native project with ML enabled and opens the ML demo screen
- **THEN** the screen runs or displays the result of a Burn-based ML demo flow and shows its status or output in the UI

#### Scenario: ML screen uses supported Dala ML APIs

- **WHEN** the generated ML demo screen is inspected and compiled
- **THEN** it uses public `Dala.ML`/`Dala.ML.Burn` APIs available in dala 0.18.0 and does not reference removed or internal ML module names

### Requirement: Default starter Home screen presents a clear entry layout

When `--simple-app` is not selected, the generated native Home screen SHALL present the app name, a short descriptive subtitle, and navigation actions for each starter screen included by the selected variant. The layout SHALL separate the header/description area from navigation actions with clear spacing so the screen reads as a starter entry point.

#### Scenario: Default starter shows polished Home entry content

- **WHEN** a user generates a non-simple native project with default options
- **THEN** the Home screen shows the app name, a short descriptive subtitle, and navigation actions to open the Components showcase screen and the Profile screen

#### Scenario: ML-enabled starter includes ML navigation action

- **WHEN** a user generates a non-simple native project with ML enabled
- **THEN** the Home screen includes an action to open the ML demo screen alongside the other starter navigation actions

#### Scenario: No-ML starter omits ML navigation action

- **WHEN** a user generates a non-simple native project with `--no-ml`
- **THEN** the Home screen omits the ML demo navigation action while still showing navigation actions for the other included starter screens

### Requirement: Default starter includes a components showcase screen

When `--simple-app` is not selected, the generated native template SHALL include a Components showcase screen reachable from Home. The screen SHALL present a visually organized set of interactive Dala UI controls and content blocks (including text entry, selection/toggle controls, and status/content presentation) so the generated project demonstrates real component composition.

#### Scenario: Components screen is generated and reachable

- **WHEN** a user generates a non-simple native project
- **THEN** the project contains a Components screen module and the Home screen provides a navigation action that opens it

#### Scenario: Components screen exposes interactive controls

- **WHEN** the generated Components screen is rendered
- **THEN** it displays labeled interactive controls and visible content sections that a user can inspect and interact with without external services

### Requirement: Default starter includes a profile use-case screen

When `--simple-app` is not selected, the generated native template SHALL include a Profile screen reachable from Home. The screen SHALL present a realistic profile/settings-style layout with identity/header content and configurable settings rows so the starter demonstrates a practical use case.

#### Scenario: Profile screen is generated and reachable

- **WHEN** a user generates a non-simple native project
- **THEN** the project contains a Profile screen module and the Home screen provides a navigation action that opens it

#### Scenario: Profile screen shows profile and settings content

- **WHEN** the generated Profile screen is rendered
- **THEN** it displays profile identity content and at least one settings-style control or information row

### Requirement: Generated starter screens support forward and back navigation

Every generated native starter screen that is opened from the Home screen SHALL provide a working back action that returns the user to the previous screen. Navigation actions on the Home screen SHALL open their corresponding destination screens.

#### Scenario: User navigates to a starter screen and back

- **WHEN** a user opens a generated starter screen from Home and activates its back action
- **THEN** the app returns to the previous screen without requiring an app restart

#### Scenario: All Home navigation actions resolve to generated screens

- **WHEN** a non-simple native project is generated
- **THEN** every navigation action shown on Home opens a generated screen module included in the app's screen list
