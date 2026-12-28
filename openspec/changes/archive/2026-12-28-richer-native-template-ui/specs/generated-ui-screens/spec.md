# Spec Delta

## MODIFIED Requirements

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

## ADDED Requirements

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
