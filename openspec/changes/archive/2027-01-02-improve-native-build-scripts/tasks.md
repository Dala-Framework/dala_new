# Tasks

## 1. iOS template generation

- [x] 1.1 Update `lib/dala_new/ios_build_steps.ex` and `priv/templates/dala.new/ios/build.sh.eex` to resolve `ios-simulator`/`ios-device`, host-compatible simulator arch (or explicit `DALA_IOS_SIM_ARCH`), matching OTP include/Swift triple/clang arch, and invoke target-aware `dala/ios/rust/build_ios.sh`. Verify with template/render tests for arm64 and x86_64 simulator and device flow, missing OTP arch include failure, and `bash -n` on rendered script.
- [x] 1.2 Update `lib/dala_new/live_view_patcher.ex` to reuse shared iOS target-resolution/build steps (no duplicated hardcoded arm64 simulator logic). Verify with generator tests asserting LiveView script matches resolved arch/target behavior and contains no arm64-only simulator hardcoding, plus `bash -n`.

## 2. Android template generation

- [x] 2.1 Update `priv/templates/dala.new/android/app/build.gradle.eex` to accept ABI list from `dala.android_abis`/`DALA_ANDROID_ABIS` (default device ABIs), emit selected `abiFilters` only, and pass ABI-specific OTP vars including x86_64/x86. Verify with rendered-template tests for device default, emulator x86_64, single-ABI arm64.
- [x] 2.2 Update `priv/templates/dala.new/android/app/src/main/jni/CMakeLists.txt.eex` to add explicit ABI branches for arm64-v8a/armeabi-v7a/x86_64/x86 with matching OTP var, Rust target, NDK clang linker, host prebuilt discovery, unknown-ABI fatal error, and preserved 16 KB link args. Verify with rendered/static checks and CMake/config assertions where available.

## 3. Docs/help and verification

- [x] 3.1 Update generated template comments/docs and generator help text for `DALA_ANDROID_ABIS` and ABI-specific OTP inputs. Verify docs match rendered templates.
- [x] 3.2 Run focused/full `dala_new` tests, `mix format`, and `mix credo --strict`; render a sample project and verify iOS/Android scripts/config for all four canonical environments with `bash -n`/static checks. Record evidence.
