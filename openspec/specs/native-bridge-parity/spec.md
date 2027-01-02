# Native Bridge Parity Specification

## Purpose

Ensures generated iOS and Android native code and build configuration implement
dala 0.12.0's UI binary protocol v4 and reference only native sources that
exist in the current framework and tooling releases.

## Requirements

### Requirement: iOS build includes the v4 protocol implementation

Generated `ios/build.sh` scripts (native and LiveView modes) SHALL compile and
link `DalaBinaryProtocol.m` from the dala source tree alongside `DalaNode.m`,
the Swift view/model sources, and the required Rust iOS static libraries
(`libdala_beam_ios.a` and `libdala_nif.a`). They SHALL resolve each Rust
staticlib from the cargo target path produced by its crate (including
crate-local `target/` directories for standalone crates) and SHALL NOT silently
omit a required Rust staticlib from the link command. They MUST support
target-aware iOS simulator/device selection and host-compatible simulator
architecture without hardcoding arm64-only simulator flags. They MUST NOT
reference `ios/dala_nif.m`, `ios/dala_beam.m`, or `ios/driver_tab_ios.c`, which
no longer exist in dala 0.12.0.

#### Scenario: Native build script compiles protocol v4

- **WHEN** a native project is generated from the template
- **THEN** its `ios/build.sh` compiles `DalaBinaryProtocol.m` into an object file, includes that object at link time, and contains no reference to removed dala C/ObjC sources

#### Scenario: LiveView build script compiles protocol v4

- **WHEN** a LiveView project is generated
- **THEN** its `ios/build.sh` also compiles and links `DalaBinaryProtocol.m` and contains no reference to removed dala C/ObjC sources or Rust-to-C migration leftovers

#### Scenario: No removed source references remain

- **WHEN** the generated `ios/build.sh` and LiveView `ios/build.sh` are searched for dala source filenames
- **THEN** every referenced dala native source file exists in a dala 0.12.0 checkout and `DalaBinaryProtocol.m` is included in the compile/link steps

#### Scenario: Dala NIF staticlib is built and force-loaded

- **WHEN** a generated iOS build script builds the Dala NIF Rust crate for the selected simulator target
- **THEN** it locates `libdala_nif.a` from the crate's cargo target output (including a crate-local `native/dala_nif/target/...` path) and passes it to the link step with force-load so Dala NIF symbols resolve

#### Scenario: Missing required Rust staticlib fails the build

- **WHEN** a required Rust iOS staticlib (`libdala_beam_ios.a` or `libdala_nif.a`) cannot be found after its build step
- **THEN** the build script fails with a clear error naming the missing library instead of producing a binary with unresolved Dala symbols

#### Scenario: Simulator arch is not hardcoded to arm64

- **WHEN** a generated iOS build script is rendered for simulator builds
- **THEN** it resolves simulator arch/target from environment or host and does not hardcode only `aarch64-apple-iossimulator`/`arm64-apple-ios17.0-simulator` for all simulator hosts

### Requirement: Android bridge decodes protocol v4 full-tree frames

The generated Android bridge SHALL decode v4 full-tree frames: a 12-byte
header (`DA A1` magic, version 4, zero flags, full-tree message type 1,
reserved byte, u32 count), then preorder node records containing u64 id, kind
byte, u64 `layout_hash`, TLV properties (`[u8 tag][u16 len][payload]`), child
ids, and children. It SHALL map all 58 canonical kind ids to renderable types
and reject malformed, truncated, wrong-version, or unknown-kind payloads.

#### Scenario: Valid v4 full tree becomes the root state

- **WHEN** `setRootFromBinary` receives a valid v4 full-tree payload
- **THEN** it returns `true`, stores the decoded tree in root state, and renders it

#### Scenario: Invalid v4 payload is rejected without replacing the root

- **WHEN** `setRootFromBinary` receives a v3 payload, a truncated payload, a bad magic/flags/type, an over-limit count, or an unknown kind byte
- **THEN** it returns `false`, logs the failure, and leaves the previous root state unchanged

#### Scenario: TLV property decoding matches v4 tags

- **WHEN** decoded properties contain known v4 tags (strings, f32, u64 handles, enums, bools, i32, JSON payloads)
- **THEN** the corresponding node props reflect their typed values and any unknown tag is skipped using its declared TLV length

### Requirement: Android bridge exposes v4 JNI contract and patch fallback

The generated Android bridge SHALL expose
`setRootFromBinary(ByteArray, String): Boolean` so the native Rust JNI caller
receives success/failure. It SHALL expose `applyPatches(ByteArray): Boolean`
returning `false` because incremental patches are not applied on Android yet,
allowing the Elixir renderer to fall back to a full-tree render.

#### Scenario: Native JNI expects boolean success

- **WHEN** the Rust bridge invokes `setRootFromBinary` via JNI
- **THEN** the generated Kotlin method has the boolean-returning signature `([BLjava/lang/String;)Z`

#### Scenario: Patch frame triggers full-tree fallback

- **WHEN** a v4 patch frame reaches the Android bridge
- **THEN** `applyPatches` returns `false` and the renderer recovers by sending a full-tree payload

### Requirement: Android renderer covers current component type names

The generated Android renderer SHALL render rows for the current Elixir
component node types, including `list`, `progress_bar`, and `webview`, as well
as `dropdown_select`, `link`, `pager`, `rich_text`, and `swipe_actions` added
in dala 0.10, whether the tree arrives as JSON or as a decoded v4 binary tree.

#### Scenario: Current component names select renderers

- **WHEN** a node's type is `list`, `progress_bar`, `webview`, `dropdown_select`, `link`, `pager`, `rich_text`, or `swipe_actions`
- **THEN** the corresponding Compose renderer is selected for both JSON and binary-decoded trees

### Requirement: Android build configuration references only existing dala sources

Generated Android build configuration SHALL compile the project's JNI shim and
SHALL NOT reference deleted dala C source files. Any Rust native libraries
required by dala 0.12.0 MUST be wired through supported configuration or
surfaced as an explicit build-time message rather than silently leaving
unresolved bridge symbols. Generated Android configuration SHALL support
selectable ABIs (`arm64-v8a`, `armeabi-v7a`, `x86_64`, `x86`) with ABI-specific
OTP inputs and 16 KB alignment preserved.

#### Scenario: Generated CMake has no deleted source references

- **WHEN** inspecting `android/app/src/main/jni/CMakeLists.txt` in a generated project
- **THEN** it contains no paths to deleted dala C sources and clearly declares how the native bridge links its dala runtime libraries

#### Scenario: Generated Android config supports emulator x86_64 ABI

- **WHEN** a generated project is configured with `DALA_ANDROID_ABIS=x86_64`
- **THEN** Gradle/CMake select only x86_64 ABI inputs and keep 16 KB alignment flags without requiring arm ABI OTP variables
