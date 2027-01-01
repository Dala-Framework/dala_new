# Proposal

## Why

Google Play and Android 15+ 16 KB page-size devices require native libraries to
be 16 KB ELF-aligned. A generated Dala Android app was reported as not 16 KB
compatible, with the template-built app JNI library (`lib<app>.so`, e.g.
`libhello2.so`) flagged by the compatibility checker. The Android templates must
make the template-owned native build produce 16 KB-aligned artifacts by default,
and make the remaining non-template-owned blockers explicit.

## What Changes

- Audit and harden the Android project templates so the generated app's own JNI
  shared library and the Rust static libraries linked into it are built with
  16 KB max/common page-size alignment for supported ABIs.
- Ensure the generated Android Gradle/CMake configuration keeps 16 KB alignment
  flags in the final shared-library link and does not regress them in future
  template edits.
- Record scope boundaries in design/tasks: Erlang/OTP runtime prebuilts bundled
  from `DALA_ANDROID_OTP_RELEASE` (e.g. `liberl_child_setup.so`, `libepmd.so`,
  `libinet_gethost.so`) and third-party AAR native libraries are not produced by
  this repo; their 16 KB compatibility must be fixed by the OTP Android build or
  dependency upgrades outside these templates.

## Capabilities

### New Capabilities
- `android-16kb-compatibility`: Generated Android projects configure
  template-owned native builds so produced app JNI libraries are 16 KB
  ELF-aligned and compatible with Android 16 KB page-size checks.

### Modified Capabilities
<!-- None. Existing specs do not define 16 KB ELF alignment requirements. -->

## Impact

- Affected code: `priv/templates/dala.new/android/app/src/main/jni/CMakeLists.txt.eex`,
  `priv/templates/dala.new/android/app/build.gradle.eex`, and possibly
  `priv/templates/dala.new/android/build.gradle.eex` /
  `priv/templates/dala.new/android/gradle.properties.eex` if packaging/toolchain
  settings need to be made explicit for 16 KB compatibility.
- Affected systems: generated Android native builds (`mix dala.build android`,
  Gradle/CMake) and Android 16 KB compatibility checks for generated apps.
- Out of scope for this repo: rebuilding Erlang/OTP Android prebuilts to 16 KB
  alignment and fixing third-party binary-only `.so` files shipped by external
  AARs; those require upstream/runtime/dependency work outside `dala_new`.
