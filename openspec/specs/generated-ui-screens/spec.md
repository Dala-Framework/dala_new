# Generated Ui Screens Specification

## Purpose

Defines the behavior of sample screens emitted by `mix dala.new` so they compile
and run against dala 0.12.0 public APIs and pass the framework's strict UI
validation.

## Requirements

### Requirement: Storage demo uses the public Dala.Storage facade

The generated storage screen SHALL perform its file operations through the
public `Dala.Storage` API, using `{location, relative_path}` inputs (or paths
resolved through the facade) and handling `{:ok, value}` / `{:error, reason}`
results. It MUST NOT call the internal `Dala.Storage.Storage` module directly
or rely on raising location resolution (`dir/1`) to report errors.

#### Scenario: Storage actions use facade and structured inputs

- **WHEN** the storage screen writes, lists, or deletes its test file
- **THEN** it calls `Dala.Storage.write/2`, `Dala.Storage.list/1`, or `Dala.Storage.delete/1` with a documents location input and updates the status text from the returned result

#### Scenario: Storage errors are displayed without crashing

- **WHEN** a storage operation returns `{:error, reason}` (for example an unavailable device location or invalid path)
- **THEN** the screen assigns a readable status message and remains running

### Requirement: Generated screens pass strict dala 0.12.0 UI validation

Every generated screen module SHALL compile against dala 0.12.0 without unknown
component, unknown prop, undefined `@ref`, or invalid handler diagnostics.
Widget-based and DSL-based screens SHALL use only props and event shapes
supported by the dala 0.12.0 component catalog.

#### Scenario: Generated project compiles cleanly

- **WHEN** a newly generated native project is compiled with local dala 0.12.0 and dala_dev 0.5.0 path dependencies
- **THEN** `mix compile` succeeds and generated screen modules emit no DSL verification errors

#### Scenario: DSL screens pass verification

- **WHEN** `mix dala.verify --dsl` runs against a generated project containing the audio, dice, and webview DSL screens
- **THEN** verification succeeds for all generated screens

### Requirement: Generated screens use current runtime APIs

Generated app and screen modules SHALL use dala 0.12.0 public runtime entry
points (application start, screen start, websocket/WebView messaging, theme and
state APIs, list renderer registration) without referencing modules or
functions removed or renamed in dala 0.9 through 0.12.

#### Scenario: Home and feature screens use supported runtime calls

- **WHEN** the generated home, list, audio, camera, text, storage, and webview screens are inspected and compiled
- **THEN** all referenced Dala modules and call shapes exist in dala 0.12.0 and no removed module names remain
