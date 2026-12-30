# Spec Delta

## MODIFIED Requirements

### Requirement: LiveView iOS build script matches the native dala 0.12.0 build flow

The LiveView-generated `ios/build.sh` SHALL use the same native protocol and
runtime build steps as the native template: compile and link
`DalaBinaryProtocol.m`, compile `DalaNode.m` and the Swift view/model sources,
build and link the required Rust iOS static libraries (`libdala_beam_ios.a` and
`libdala_nif.a`, resolved from each crate's cargo target output), and exclude
removed dala C/ObjC sources. Required Rust staticlibs SHALL NOT be silently
omitted from the link command. Simulator deployment target settings SHALL match
the native template.

#### Scenario: LiveView build script has v4 protocol support

- **WHEN** inspecting `ios/build.sh` in a generated LiveView project
- **THEN** it contains compile and link entries for `DalaBinaryProtocol.m`, builds/links the Rust iOS static libraries including `libdala_nif.a`, and does not reference `dala_nif.m`, `dala_beam.m`, `driver_tab_ios.c`, or other removed sources

#### Scenario: LiveView build script stays in sync with native template

- **WHEN** both native and LiveView templates are rendered for the same app
- **THEN** their native protocol/renderer compile and link steps are equivalent, including Dala NIF staticlib lookup and force-load linking, differing only by LiveView-specific asset, crypto, and ssl handling
