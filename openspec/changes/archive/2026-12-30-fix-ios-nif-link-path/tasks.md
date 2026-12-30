# Tasks

## 1. Fix iOS NIF staticlib lookup and linking

- [x] 1.1 Update `lib/dala_new/ios_build_steps.ex` so the Dala NIF build resolves `libdala_nif.a` from the crate-local cargo target path (`native/dala_nif/target/aarch64-apple-ios-sim/release/`, with the same fallback shape used for `libdala_beam_ios.a`) and force-loads it into the link command. Verify by generating/inspecting the rendered build script in tests that the crate-local NIF path and `-force_load` argument are present.
- [x] 1.2 Make required Rust iOS staticlib resolution fail loudly when `libdala_beam_ios.a` or `libdala_nif.a` is missing after build, with a clear error naming the missing archive (no silent omission / no `|| true` masking required build failure). Verify by confirming the generated script contains explicit missing-library checks/errors for both required archives.
- [x] 1.3 Add or update native generator tests in `test/dala_new/project_generator_test.exs` to pin the NIF lookup/link contract in generated `ios/build.sh` (crate-local lookup, force-load, missing-lib guard). Verify with `mix test test/dala_new/project_generator_test.exs`.
- [x] 1.4 Add or update LiveView build-script tests in `test/dala_new/live_view_patcher_test.exs` to pin the same NIF lookup/link contract for generated LiveView `ios/build.sh`. Verify with `mix test test/dala_new/live_view_patcher_test.exs`.

## 2. Regression verification

- [x] 2.1 Run `mix test test/dala_new/project_generator_test.exs test/dala_new/live_view_patcher_test.exs` and confirm all tests pass with no regressions to existing iOS build-script assertions (protocol v4 object, Rust beam lib, simulator target).

## Workflow follow-up

- Archive the change after the project's review requirements are satisfied.
- Verify the archived result.
