# Design

## Context

`dala_new` generates iOS/Android build scripts and native config. Current iOS generation hardcodes arm64 simulator (`aarch64-apple-ios-sim`, `arm64-apple-ios17.0-simulator`, `aarch64-apple-iossimulator` OTP include) in `DalaNew.IosBuildSteps` and duplicates logic in LiveView generation. Android templates hardcode `arm64-v8a`/`armeabi-v7a` filters and only arm64/arm32 OTP CMake vars.

This change aligns templates with the canonical env selectors already implemented in `dala` raw scripts and planned in `dala_dev` orchestration.

## Goals / Non-Goals

**Goals**
- Parameterize iOS build generation by env/arch with host-default simulator arch.
- Reuse one iOS build-step implementation for native and LiveView templates.
- Support Android ABI selection including x86_64/x86 with ABI-specific OTP vars and 16 KB alignment preserved.
- Keep defaults backward compatible.

**Non-Goals**
- New OTP runtime publishing.
- Changing native bridge protocol behavior.
- Changing generated app UI/features.

## Decisions

1. **Shared iOS resolution in `DalaNew.IosBuildSteps`**: compute `BUILD_ENV` (`ios-simulator` default), `DALA_IOS_SIM_ARCH` (host auto), rust target, clang arch, Swift triple, OTP include triple; emit script lines. `build.sh.eex` renders these values/steps; `DalaNew.LiveViewPatcher` reuses the same helper output.

2. **Target-aware Rust build invocation**: generated iOS scripts call `$DALA_DIR/ios/rust/build_ios.sh --env ios-simulator --arch <arch>` (or device equivalent) instead of hardcoded cargo target.

3. **Android template ABI selection**: Gradle reads `dala.android_abis` / `DALA_ANDROID_ABIS` (default `arm64-v8a,armeabi-v7a`), sets `ndk.abiFilters` accordingly, passes per-ABI OTP path properties (`OTP_RELEASE*`, `OTP_RELEASE_X86_64`, `OTP_RELEASE_X86`).

4. **CMake per-ABI branches**: explicit branches for 4 ABIs mapping OTP dir var, Rust target, env suffix, clang triple; unknown ABI `FATAL_ERROR`. NDK host prebuilt discovery scans available hosts (prefer host OS default). Keep 16 KB `RUSTFLAGS` and link options.

## Risks / Trade-offs

- **Template drift** -> shared IosBuildSteps + rendered tests + bash -n.
- **Missing x86_64 OTP runtime** -> template supports selection; build fails actionably when runtime missing.
- **Generator compatibility** -> defaults unchanged.

## Migration Plan

Update shared iOS steps/template/LiveView patcher, then Android templates/docs, then generator tests/render checks. Rollback is revert.
