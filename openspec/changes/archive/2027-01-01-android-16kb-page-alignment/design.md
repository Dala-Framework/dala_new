# Design

## Context

Generated Android projects use `android/app/src/main/jni/CMakeLists.txt.eex` to
build the app JNI shared library (`lib<app>.so`) and to cross-compile Dala's
Rust static libraries for Android ABIs. The current template already passes
`-Wl,-z,max-page-size=16384` / `-Wl,-z,common-page-size=16384` on the final
shared library link and sets `RUSTFLAGS` with a 16 KB max-page-size linker arg
for Rust cargo builds.

The reported Play/Android compatibility check still flagged a generated app
binary (`libhello2.so`) as not 16 KB compatible. The same report also flagged
Erlang/OTP prebuilts (`liberl_child_setup.so`, `libepmd.so`, `libinet_gethost.so`)
and third-party AAR libraries; those binaries are not produced by this repo's
templates. See `proposal.md` for motivation.

## Goals / Non-Goals

**Goals:**
- Make template-owned Android native build settings sufficient and explicit for
  16 KB ELF alignment of generated app JNI libraries.
- Add generator-level verification so the 16 KB alignment settings do not regress.
- Make out-of-scope blockers (OTP prebuilts, third-party AAR binaries) explicit
  in the change artifacts.

**Non-Goals:**
- Rebuilding or patching Erlang/OTP Android release binaries shipped via
  `DALA_ANDROID_OTP_RELEASE`.
- Upgrading/fixing third-party AAR native libraries that are not built by this
  repo.
- Changing iOS build behavior.

## Decisions

### Decision: Treat the generated JNI CMake config as the source of truth for app-lib alignment
The fix will center on `CMakeLists.txt.eex` because it controls the final
`lib<app>.so` link and the Rust Android builds that feed that link.

- Rationale: the reported misaligned `libhello2.so` is the template-owned app
  JNI shared library produced by this CMake target.
- Alternative considered: only document the issue. Rejected because the template
  must guarantee compatible defaults for newly generated apps.

### Decision: Keep alignment flags on both final link and Rust build commands
The template should keep shared-library `target_link_options` for 16 KB
max/common page size and keep Rust `RUSTFLAGS` page-size linker arguments.

- Rationale: the final shared library link is the critical alignment point; the
  Rust flag keeps the cross-compile path explicit and reduces ABI/toolchain
  drift.
- Alternative considered: only set `target_link_options`. Acceptable as a
  fallback, but less explicit for the Rust build path. If implementation finds
  the staticlib RUSTFLAGS unnecessary, tasks may simplify after confirming no
  behavior change.

### Decision: Verify with template/generator tests, not by claiming external libs fixed
Add/adjust tests that assert generated Android build files contain the required
16 KB alignment settings.

- Rationale: this repo owns templates and generation; tests can prevent
  regressions without requiring external OTP/Android SDK artifacts.
- Alternative considered: rely on manual Play compatibility checks. Rejected as
  the only guard because it is environment-dependent and not repo-local.

## Risks / Trade-offs

- [Template already contains alignment flags] → The reported app may have been
  generated before the flags existed. Mitigation: confirm current template
  coverage, add regression tests, and call out regeneration/rebuild in tasks/docs
  as needed.
- [External prebuilts remain misaligned] → A generated app can still fail 16 KB
  checks even after the app lib is fixed. Mitigation: explicitly separate
  template-owned artifacts from OTP/third-party binaries in proposal/design/tasks.
- [AGP/NDK packaging behavior varies by toolchain] → Link flags may be necessary
  but not sufficient for all reported libraries. Mitigation: keep scope to
  template-owned outputs and avoid claiming full APK compliance when external
  binaries fail.

## Migration Plan

- Update Android templates and tests in this repo.
- For existing generated apps, users regenerate or manually apply the same CMake
  link/Rust flag changes, then rebuild native/Android artifacts.
- Rollback is a normal template revert; no data migration.

## Open Questions

- Does the reported `libhello2.so` come from a project generated before the
  existing 16 KB flags landed, or is there a remaining template/build-path gap?
  The implementation should confirm by checking generated output against the
  current template before changing behavior.
