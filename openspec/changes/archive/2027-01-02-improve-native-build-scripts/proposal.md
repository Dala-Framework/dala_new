# Proposal

## Why

Generated Dala project build scripts/templates currently hardcode iOS simulator arm64 assumptions and Android device ABI inputs (`arm64-v8a`/`armeabi-v7a` only), which makes Android emulator and Intel iOS simulator builds fail or require unrelated ABIs/runtimes. This blocks the cross-repo native build target-selection work (matching the `dala` raw-script and `dala_dev` orchestration changes).

## What Changes

- Update `DalaNew.IosBuildSteps` and `priv/templates/dala.new/ios/build.sh.eex` to resolve `ios-simulator`/`ios-device` from `DALA_BUILD_ENV` (or explicit simulator/device selection), choose host-compatible simulator arch (or explicit `DALA_IOS_SIM_ARCH`), and emit matching clang/swift target triples, OTP include paths, and Rust build invocations via the target-aware `dala/ios/rust/build_ios.sh`.
- Update `DalaNew.LiveViewPatcher`-generated iOS `build.sh` to use the same shared target-resolution/build-step logic (no duplicated hardcoded arm64 simulator path).
- Update `priv/templates/dala.new/android/app/build.gradle.eex` to accept ABI selection from Gradle property/env (`dala.android_abis` / `DALA_ANDROID_ABIS`, device default preserved), emit `abiFilters` for only selected ABIs, and pass ABI-specific OTP vars including x86_64/x86.
- Update `priv/templates/dala.new/android/app/src/main/jni/CMakeLists.txt.eex` to support explicit ABI branches for `arm64-v8a`, `armeabi-v7a`, `x86_64`, and `x86` with matching OTP var, Rust target, NDK clang linker, host-prebuilt discovery, unknown-ABI fatal error, and preserved 16 KB link arguments.
- Update generated Android template comments/docs/help text for `DALA_ANDROID_ABIS` and ABI-specific OTP inputs.
- Add/extend generator/template tests (rendered output, `bash -n` on rendered iOS scripts, static checks for ABI/16KB/OTP input mapping).

## Capabilities

### New Capabilities
- `native-build-target-selection`: Generated iOS/Android project build scripts and templates accept canonical build environment/ABI selection and resolve matching architecture/toolchain/OTP inputs.

### Modified Capabilities
- `native-bridge-parity`: Generated native build scripts/config must preserve current v4 bridge/source contract while supporting target-aware simulator/device and ABI-selected Android builds (including emulator x86_64) without hardcoded arm64-only simulator assumptions.

## Impact

- `lib/dala_new/ios_build_steps.ex`: parameterized iOS arch/env resolution.
- `priv/templates/dala.new/ios/build.sh.eex`: target-aware iOS script generation.
- `lib/dala_new/live_view_patcher.ex`: reuse shared iOS build steps/target resolution.
- `priv/templates/dala.new/android/app/build.gradle.eex`: ABI selection and ABI-specific OTP inputs.
- `priv/templates/dala.new/android/app/src/main/jni/CMakeLists.txt.eex`: per-ABI branches, NDK host discovery, x86_64/x86 support, 16 KB flags preserved.
- Generator docs/help/tests under `lib/` and `test/`.
- No change to default generated device ABI set; no OTP runtime publishing.
