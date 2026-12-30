# Proposal

## Why

Generated iOS `build.sh` scripts (native and LiveView, both emitted via `DalaNew.IosBuildSteps.native_compile_and_link/1`) build the Dala NIF crate but never link `libdala_nif.a`. The script looks up the archive only at `$DALA_DIR/target/aarch64-apple-ios-sim/release/libdala_nif.a`, while the standalone `native/dala_nif` crate produces it under `$DALA_DIR/native/dala_nif/target/...`. Because the lookup misses and the build is silenced (`2>/dev/null || true`), `NIF_FORCE_LOAD_ARGS` stays empty and the link step omits the NIF archive, causing undefined-symbol failures at `mix dala.deploy --native` for iOS (e.g. `_dala_nif_nif_init`, `_dala_ui_event_*`, `_dala_handle_back`, `_dala_notify_color_scheme`, `_dala_set_startup_*`, `_dala_deliver_webview_*`).

## What Changes

- Fix the iOS Rust NIF staticlib lookup in `DalaNew.IosBuildSteps` to resolve `libdala_nif.a` from the crate-local target path (consistent with the existing `libdala_beam_ios.a` lookup), so the archive is force-loaded into the generated app binary.
- Make missing/failed required iOS Rust staticlib builds visible (do not silently produce a link command that omits a required archive), so a broken build fails at the build step instead of surfacing as undefined symbols at link/runtime.
- Add/adjust generator tests to pin the NIF build/link contract in generated native and LiveView iOS build scripts.
- Keep the native template and LiveView generator in sync (both use the shared iOS build step).

## Capabilities

### New Capabilities

<!-- None. This change tightens existing generated iOS build behavior. -->

### Modified Capabilities

- `native-bridge-parity`: Generated iOS build scripts must build and link the Dala NIF Rust staticlib (`libdala_nif.a`) as well as the iOS beam launcher staticlib, resolving crate-local Cargo target paths; required Rust staticlibs must not be silently omitted from the link.
- `liveview-generation`: LiveView-generated iOS build script must include the same Dala NIF staticlib build/link behavior as the native template (shared build step parity).

## Impact

- Affected code: `lib/dala_new/ios_build_steps.ex` (shared iOS compile/link shell section), and indirectly `priv/templates/dala.new/ios/build.sh.eex` / `lib/dala_new/live_view_patcher.ex` outputs that embed it.
- Affected tests: `test/dala_new/project_generator_test.exs`, `test/dala_new/live_view_patcher_test.exs` (assert generated build scripts include NIF build/link/lookup).
- Affected generated artifacts: `ios/build.sh` in native and `--liveview` projects.
- No runtime Elixir API changes; no dependency changes.
