# Design

## Context

`dala_new` is a self-contained Mix archive that renders EEx templates from
`priv/templates/dala.new/` and patches generated Phoenix projects through
`DalaNew.LiveViewPatcher` / `DalaNew.LiveViewGenerator`. It deliberately has no
runtime dependency on `dala` or `dala_dev`.

Observed gaps against the current releases:

- `DalaNew.ProjectGenerator.resolve_deps/1` hardcodes `dala "~> 0.8.0"` and
  `dala_dev "~> 0.8.0"`; dala 0.12.0 is current and dala_dev is at 0.5.0.
- `.tool-versions.eex` still pins `dala 0.7.2`.
- The native iOS template and the LiveView `ios/build.sh` heredoc are separate
  copies. Both now mention `DalaBinaryProtocol.m` (partial local edits), but the
  LiveView copy still compiles deleted `ios/dala_nif.m`, `ios/dala_beam.m`, and
  `ios/driver_tab_ios.c` sources, and the native copy still emits legacy C
  stubs that can conflict with Rust-exported symbols. dala 0.12.0 ships
  protocol v4 (`priv/protocol/v4.json`, iOS `DalaBinaryProtocol.{h,m}`, Java
  `DalaBinaryProtocol.java`).
- The Android `DalaBridge.kt.eex` has partial local protocol-v4 edits: v4 header
  parsing, TLV props, boolean `setRootFromBinary`, and an unsupported
  `applyPatches`. Its kind-name table still reflects legacy renderer names, and
  its decoder is looser than the canonical Java decoder. Compose renderer
  dispatch still checks legacy `lazy_list`/`progress`/`web_view` only.
- `storage_screen.ex.eex` uses internal `Dala.Storage.Storage` and raising
  `dir/1`, while dala 0.12.0 exposes the public `Dala.Storage` facade with
  `{location, relative_path}` inputs and structured errors.
- dala_dev 0.5.0 added `DalaBinaryProtocol.m` to its build/release scripts,
  resolves `elixir_lib` automatically when missing/stale, and only requires
  `dala_dir` for `mix dala.install`.

## Goals / Non-Goals

**Goals:**

- Generated projects resolve and compile against dala 0.12.0 and dala_dev 0.5.0
  (Hex or `--local`).
- Native and LiveView generated iOS scripts compile/link the v4 protocol
  implementation and avoid deleted dala sources.
- Generated Android bridge decodes v4 full-tree frames with canonical semantics
  and renders all current component types.
- Generated screens use public dala 0.12.0 APIs and pass strict UI validation.
- Keep the generator self-contained and covered by fast unit tests.

**Non-Goals:**

- Changing dala's runtime/native code or dala_dev's tooling (outside this repo).
- Solving general Rust cross-compilation or full device verification in the
  generator; dala's Rust NIF/beam library wiring for devices remains owned by
  dala/dala_dev (tracked by the device verification change).
- Adding new UI components or new generator flags.

## Decisions

### Centralize framework/tooling versions in generator assigns

Add module attributes/functions in `DalaNew.ProjectGenerator` for the Hex
versions (`0.12.0` for dala, `0.5.0` for dala_dev) and expose them as assigns.
`resolve_deps/1` builds the dependency tuple strings from these, and
`.tool-versions.eex` renders the dala version from an assign instead of a
literal. This keeps `mix.exs` and `.tool-versions` from drifting and lets tests
assert both outputs from one source.

- Alternative: keep version literals in each template. Rejected because the
  current `.tool-versions`/`mix.exs` drift already happened.

### Android v4 decoder: complete the embedded Kotlin port, normalize renderer aliases

Keep the Kotlin decoder embedded in `DalaBridge.kt.eex` (no new template files
or dependency on dala's generated Java sources) and align its full-tree decoding
and validation with the canonical v4 decoder semantics in
`dala/android/src/main/java/com/example/dala/DalaBinaryProtocol.java`:

- 12-byte header validation (magic, version 4, flags 0, full-tree type 1,
  reserved byte, u32 count with limits; zero count yields an empty column).
- Per-node u64 id, kind byte, u64 layout hash, TLV properties, child count,
  child id list validated against recursive child ids, duplicate-id detection,
  tree depth/child/prop limits, UTF-8 validation, and width/range validation for
  known property tags (f32, u64, i32, bool, enum, JSON, interned tags rejected
  when no string table exists in a full-tree frame). Unknown tags are skipped
  using their TLV length.
- Map canonical kind ids to canonical component type names (58 kinds from
  `v4.json`), and make `RenderNode` dispatch accept both canonical names
  (`list`, `progress_bar`, `webview`) and legacy aliases
  (`lazy_list`, `progress`, `web_view`) so JSON and binary-decoded trees both
  render.
- Keep `setRootFromBinary(...): Boolean`, `applyPatches(...): Boolean`
  returning `false`, and error logging; root state only updates on success.

Alternative considered: ship dala's `DalaBinaryProtocol.java` + `DalaProtocol.java`
into the generated app. Rejected for now: package names differ per app and it
couples the generator to dala's Java file layout; the Kotlin port already
exists and needs completion.

### iOS build steps: single shared native section

Extract the native compile/link shell steps (DalaNode/DalaBinaryProtocol/Swift,
Rust static library, generated AppDelegate/beam_main, link) into one shared
generator helper used by both the native `ios/build.sh.eex` render and
`LiveViewPatcher.liveview_build_sh_content/2`, leaving only LiveView-specific
asset/crypto/SSL/library-copy steps in the LV script. Remove references to
deleted dala C/ObjC files and align the LV simulator deployment target with the
native template (iOS 17). Keep the existing Rust static-library build only as
the simulator build integration point (no new cross-compilation logic).

Alternative considered: keep two copies and add a parity test. Rejected because
the two copies already diverged; a shared helper removes the class of bug.

### Screen template storage API

Update `storage_screen.ex.eex` to call `Dala.Storage.write({:documents, path}, ...)`,
`Dala.Storage.list(:documents)`, and `Dala.Storage.delete({:documents, path})`
and format `{:error, reason}` results into the status text without raising.
Verify all widget/DSL screens stay within the dala 0.12.0 component catalog
(no removed props/refs); no new screen features are added.

### dala_dev 0.5.0 config and docs alignment

`dala.exs.eex` and `LiveViewPatcher.dala_exs_content/3` keep `dala_dir` and
`elixir_lib`, update comments to state `elixir_lib` is optional/auto-detected
by dala_dev 0.5.0, and keep derived port + secrets for LiveView. Update
generator next-step text/README to note the protocol v4 native rebuild
requirement (`mix dala.deploy --native`) and bump the archive version/CHANGELOG.

## Risks / Trade-offs

- [Kotlin decoder edits aren't compiled by dala_new's mix test] → Keep the port
  close to canonical Java decoder semantics, add static template tests, and
  verify compilation/golden-vector behavior manually during the apply phase when
  an Android/Kotlin toolchain is available.
- [Shared iOS build-step helper changes template assigns] → Update
  `ProjectGenerator.assigns/2` tests and both native/LiveView generation tests;
  render generated scripts and assert identical protocol/link steps.
- [Existing uncommitted partial v4 edits could be overwritten] → Treat them as
  baseline: complete/validate them instead of reverting, and preserve unrelated
  changes.
- [dala 0.12.0's Rust native linking for devices is still evolving] → Template
  change only ensures existing Rust staticlib hook and v4 protocol files are
  referenced; full device link/run validation remains with the framework's
  device verification work.

## Migration Plan

1. Update generator version pins/assigns, templates, shared iOS build helper,
   Android bridge/decoder/renderer, storage screen, and LiveView outputs.
2. Update unit tests and add assertions for new pins, v4 protocol references,
   storage facade usage, and shared build-step parity; update README/CHANGELOG
   and archive version.
3. Run `mix test`, `mix format`, `mix credo --strict`; generate smoke projects
   (`--local`, and `--liveview` if `phx_new` is available) and compile them
   against local dala 0.12.0 / dala_dev 0.5.0 to catch strict-validation errors.
4. Rollback is a normal revert of the change; generated projects have no data
   migration.
