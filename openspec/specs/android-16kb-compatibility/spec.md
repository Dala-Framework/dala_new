# android-16kb-compatibility Specification

## Purpose

Ensure Android projects generated from Dala templates build template-owned
native libraries with 16 KB ELF page alignment so they can pass Android 16 KB
page-size compatibility checks.

## Requirements

### Requirement: Generated Android JNI build emits 16 KB-aligned app libraries
The generated Android native build configuration SHALL link the app's JNI shared
library with 16 KB ELF max-page-size and common-page-size alignment for every
supported Android ABI.

#### Scenario: Generated CMake config aligns the app shared library
- **WHEN** a developer generates an Android-capable Dala project
- **THEN** the generated JNI CMake configuration links the app shared library with 16 KB max-page-size alignment
- **AND** the same generated link configuration applies 16 KB common-page-size alignment

#### Scenario: Generated Rust native build uses 16 KB page-size linker settings
- **WHEN** the generated Android CMake build invokes the Rust native bridge build for a supported ABI
- **THEN** the Rust build is configured with 16 KB page-size linker settings for the produced Android native artifacts

### Requirement: 16 KB alignment coverage is explicit about template-owned scope
The change SHALL limit 16 KB alignment guarantees to native artifacts produced by
the generated project's own build configuration and SHALL document non-template
blockers separately.

#### Scenario: Template-owned app binary is in scope
- **WHEN** an Android 16 KB compatibility check reports the generated app JNI library as misaligned
- **THEN** the template build configuration provides the place to apply the 16 KB alignment fix for that library

#### Scenario: External prebuilts are reported as out-of-scope blockers
- **WHEN** an Android 16 KB compatibility check reports misaligned Erlang/OTP runtime prebuilts or third-party AAR libraries
- **THEN** the project documentation for the change identifies those libraries as outside the template-owned build outputs
- **AND** the change does not claim those external binaries are fixed by template edits alone
