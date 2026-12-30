# Design

## Context

See `proposal.md` for motivation. The shared iOS compile/link shell fragment is emitted by `DalaNew.IosBuildSteps.native_compile_and_link/1` and embedded into both the native `ios/build.sh.eex` template and the LiveView build script generator (`DalaNew.LiveViewPatcher`). The fragment already builds and links `libdala_beam_ios.a` (ios/rust) and attempts to build/link `libdala_nif.a` (native/dala_nif), but the NIF lookup is wrong for standalone-crate Cargo output and failures are silenced.

Constraints:
- `native/dala_nif` is a standalone crate (no workspace Cargo.toml at `deps/dala/`), so Cargo writes artifacts under `native/dala_nif/target/<triple>/release/` (crate-local), not `$DALA_DIR/target/<triple>/release/`.
- The beam launcher crate lookup already handles crate-local and fallback paths (`ios/rust/target/...` then `ios/rust/target/release/...`); the NIF lookup must be consistent.
- Generated scripts run on contributor/user machines where paths and Cargo behavior vary; errors must be actionable.

## Goals / Non-Goals

**Goals:**
- Make generated iOS builds link `libdala_nif.a` reliably by resolving the crate-local target path.
- Prevent silent omission of required Rust staticlibs from the iOS link command.
- Keep native and LiveView outputs in sync via the shared helper.

**Non-Goals:**
- Changing Android linking/build behavior (separate path; Android already has its own CMake wiring/constraints).
- Refactoring unrelated iOS build script structure or simulator deployment flow.
- Changing Dala runtime/NIF source code.

## Decisions

### 1. Resolve NIF staticlib with the same crate-local lookup pattern as the beam staticlib
- **Decision:** Look up `libdala_nif.a` under `$DALA_DIR/native/dala_nif/target/aarch64-apple-ios-sim/release/` (primary, matches crate-local output) and keep a fallback to `$DALA_DIR/native/dala_nif/target/release/` for non-cross-target builds, mirroring the beam-lib lookup shape. Also keep `$DALA_DIR/target/...` only as a secondary fallback if desired for workspace-style layouts, but crate-local must be checked.
- **Rationale:** Matches actual Cargo output for a standalone crate and matches the existing beam-lib pattern already in the same script.
- **Alternative considered:** Force `--target-dir $DALA_DIR/target` in the cargo command. Rejected as the primary fix because it changes build layout side effects and is less consistent with the existing ios/rust handling; path lookup is sufficient and low-risk.

### 2. Fail loudly when a required Rust staticlib is missing
- **Decision:** After building/resolving `libdala_beam_ios.a` and `libdala_nif.a`, emit a clear error and exit non-zero if either required archive is missing. Do not keep `2>/dev/null || true` as the only handling for required artifacts.
- **Rationale:** The current silent omission produces a much harder-to-diagnose linker failure (undefined symbols) far from the cause. An explicit missing-library error is actionable and satisfies the "do not silently leave unresolved bridge symbols" intent.
- **Alternative considered:** Warn but continue. Rejected because the resulting binary is known-broken for Dala NIF functionality and currently fails anyway with opaque undefined symbols.

### 3. Keep the fix in the shared `IosBuildSteps` fragment
- **Decision:** Implement the fix only in `DalaNew.IosBuildSteps.native_compile_and_link/1`.
- **Rationale:** Single source of truth used by native template and LiveView generator; avoids drift.
- **Alternative considered:** Patch generated templates/scripts separately. Rejected due to duplication and drift risk.

## Risks / Trade-offs

- [Stricter failure breaks previously "lucky" partial builds] → Acceptable: those builds were already broken at link/runtime; fail with a clear message naming the missing archive and build dir to inspect.
- [Cargo target triple/path differs across environments] → Mitigation: check crate-local simulator target path first, then crate-local release fallback (same as beam lib), preserving existing tolerant lookup shape.
- [Existing tests don't cover NIF link] → Mitigation: add generator/patcher tests asserting `libdala_nif.a` lookup includes crate-local path and force-load arg is wired.

## Migration Plan

- Regenerate projects or re-run `mix dala.new`-generated build script updates by regenerating; for existing generated projects, users can re-generate `ios/build.sh` via template update or manually apply the same path fix. (Documented by changelog/release note as usual.)
- Rollback: revert the generator change; no data/runtime migration.

## Open Questions

<!-- None. -->
