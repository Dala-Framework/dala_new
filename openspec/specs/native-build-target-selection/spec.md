# Native Build Target Selection Specification

## Purpose

TBD - created by archiving change improve-native-build-scripts. Update Purpose after archive.

## Requirements

### Requirement: Generated iOS build scripts resolve simulator or device environment and architecture
Generated iOS build scripts (native and LiveView) SHALL resolve canonical build environment (`ios-simulator` or `ios-device`) and simulator architecture (`arm64`/`x86_64`, host-default when unset) from `DALA_BUILD_ENV`/`DALA_IOS_SIM_ARCH` (or equivalent explicit input). They MUST NOT hardcode a single simulator architecture. Simulator builds SHALL use matching clang arch, Swift target triple, OTP simulator include dir, and build Rust artifacts via the target-aware Dala iOS Rust build script. Device builds SHALL target arm64 device SDK/OTP inputs.

#### Scenario: Apple Silicon simulator build uses arm64
- **WHEN** a generated iOS build script runs for `ios-simulator` on arm64 with no explicit arch override
- **THEN** it uses arm64 simulator compile/link flags, arm64 simulator OTP include paths, and invokes the Dala Rust iOS build for arm64 simulator artifacts

#### Scenario: Intel simulator build uses x86_64
- **WHEN** a generated iOS build script runs for `ios-simulator` with `DALA_IOS_SIM_ARCH=x86_64`
- **THEN** it uses x86_64 simulator compile/link flags, x86_64 simulator OTP include paths, and does not require arm64 simulator artifacts

#### Scenario: Missing matching OTP include fails actionably
- **WHEN** the selected simulator architecture's OTP include directory is missing
- **THEN** the generated script fails before compiling with an error naming the architecture and expected OTP include path

### Requirement: Generated Android templates support selectable ABIs including emulator x86_64
Generated Android Gradle/CMake templates SHALL accept a selected ABI list from `dala.android_abis` / `DALA_ANDROID_ABIS` (defaulting to device ABIs `arm64-v8a,armeabi-v7a`), emit `abiFilters` for only selected ABIs, and map each selected ABI to its OTP runtime input, Rust target, and NDK clang linker. Templates MUST support `arm64-v8a`, `armeabi-v7a`, `x86_64`, and `x86`; unknown ABIs MUST fail with a clear CMake/Gradle error. 16 KB ELF alignment link arguments MUST remain present for all supported ABIs.

#### Scenario: Emulator x86_64 build selects only x86_64
- **WHEN** a generated Android project is built with `DALA_ANDROID_ABIS=x86_64`
- **THEN** Gradle ABI filters include only `x86_64`, CMake uses x86_64 OTP/Rust target/NDK linker inputs, and arm64/arm32 OTP vars are not required

#### Scenario: Unknown ABI fails clearly
- **WHEN** a generated Android project is configured with an unsupported ABI
- **THEN** configuration/build fails with an error naming the unsupported ABI and supported ABI values
