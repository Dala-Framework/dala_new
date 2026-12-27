# Tasks

## 1. Dependency pins, config, and documentation

- [x] 1.1 Add a single source for target versions in `DalaNew.ProjectGenerator` (`dala 0.12.0`, `dala_dev 0.5.0`), use it in `resolve_deps/1`, expose the dala version as an assign, and render it in `.tool-versions.eex`; verify with unit tests that generated `mix.exs` contains `{:dala, "~> 0.12.0"}` / `{:dala_dev, "~> 0.5.0", only: :dev, runtime: false}`, `--local` still emits path deps, and `.tool-versions` lists `dala 0.12.0`
- [x] 1.2 Update `dala.exs.eex` and `LiveViewPatcher.dala_exs_content/3` comments/keys for dala_dev 0.5.0 (`dala_dir`, optional auto-detected `elixir_lib`, derived port and secrets in LiveView); verify tests read the generated config with `Config.Reader` and assert the expected `:dala_dev` / `:dala` keys and updated guidance
- [x] 1.3 Update `Mix.Tasks.Dala.New` help/next-step text, README, and CHANGELOG to describe dala 0.12.0 / dala_dev 0.5.0 targets and the protocol-v4 native rebuild requirement; verify tests/grep show no generated-project guidance pinning `0.8.0` and CHANGELOG has the compatibility entry

## 2. iOS build script parity (native + LiveView)

- [x] 2.1 Extract the shared native iOS compile/link shell section from `ios/build.sh.eex` into a generator helper (used by both native and LiveView scripts); include `DalaNode.m`, `DalaBinaryProtocol.m`, Swift view/model sources, Rust static library, generated `AppDelegate.m`/`beam_main.m`, remove removed-source references (`dala_nif.m`, `dala_beam.m`, `driver_tab_ios.c`) and legacy stub definitions that collide with Rust-exported symbols; verify unit tests render both scripts and assert `DalaBinaryProtocol.m` compile+link, absence of removed files, no duplicate `dala_start_beam` stub, and iOS 17 target alignment
- [x] 2.2 Update `LiveViewPatcher.liveview_build_sh_content/2` to use the shared native section while keeping LiveView-specific asset, crypto, and SSL steps aligned with dala_dev 0.5.0; verify patcher tests assert shared compile/link parity, retained LiveView asset/crypto behavior, and no deleted C/ObjC references
- [x] 2.3 Check that the set of dala iOS source paths referenced by generated native and LiveView scripts all exist in the sibling dala 0.12.0 checkout (or a fixture list in tests), and fix any remaining stale path; verify the checklist/script reports zero missing references

## 3. Android protocol v4 bridge and renderer parity

- [x] 3.1 Complete the embedded Kotlin v4 decoder in `DalaBridge.kt.eex` to match canonical v4 full-tree semantics: 12-byte header validation, node record (`id`, `kind`, `layout_hash`, TLV props, child ids/children), limits, duplicate id/child id checks, UTF-8 and property width/range validation, canonical 58-kind table, zero-count empty tree, unknown tag skipping, and interned-tag handling; verify with static template tests and, when a Kotlin/JVM toolchain and sibling dala checkout are available, compile/decode against the shared v4 golden vectors
- [x] 3.2 Ensure the Android bridge exposes `setRootFromBinary(ByteArray, String): Boolean`, `applyPatches(ByteArray): Boolean` returning `false` with logging, and leaves prior root state unchanged on decode failure; verify tests assert signatures/non-mutating failure path and patch-fallback behavior
- [x] 3.3 Normalize Compose renderer dispatch to handle both canonical component names (`list`, `progress_bar`, `webview`) and legacy aliases (`lazy_list`, `progress`, `web_view`), keeping the five 0.10 components (`dropdown_select`, `link`, `pager`, `rich_text`, `swipe_actions`) selectable for JSON and binary-decoded trees; verify tests compare the kind table against dala's `priv/protocol/v4.json` names and cover both name forms
- [x] 3.4 Audit generated Android build config (`CMakeLists.txt.eex`, `build.gradle.eex`) for deleted dala source references and make native bridge library expectations explicit (wire available Rust/jniLibs inputs or emit clear build guidance instead of silent unresolved symbols); verify rendered build files contain no removed paths and the native linkage expectation is documented/tested

## 4. Generated screen template API updates

- [x] 4.1 Rewrite `storage_screen.ex.eex` to use the public `Dala.Storage` facade with `{location, relative_path}` inputs and structured `{:ok, _}` / `{:error, reason}` handling that updates status text without raising; verify generated content tests assert facade calls, documents location inputs, error-message handling, and no `Dala.Storage.Storage` references
- [x] 4.2 Audit the remaining generated screens/app modules against dala 0.12.0 public APIs and strict widget/DSL validation (props, refs, handlers, runtime calls) and fix any mismatches found; verify static assertions on generated screens and record the compile/DSL-verify outcome from the integration smoke task (smoke `--local` project compiled against sibling dala 0.12.0/dala_dev 0.5.0; `mix compile` exit 0; handler-diagnostic warnings observed from dala 0.12.0 for widget/DSL handler detection, no compile errors)

## 5. Integration verification and release metadata

- [x] 5.1 Run `mix format --check-formatted`, `mix credo --strict`, and `mix test` in `dala_new`; fix any failures and verify all pass
- [x] 5.2 Generate a native smoke project in a temp dir with `--local` against sibling dala 0.12.0 / dala_dev 0.5.0 checkouts, run `mix deps.get` if needed, then `mix compile` and `mix dala.verify --dsl`; fix any template compile/validation failures and verify the project compiles cleanly (`mix compile` exit 0; dala 0.12 handler-diagnostic warnings observed, no errors)
- [x] 5.3 Generate a `--liveview` smoke project in a temp dir (when `phx_new` is available), verify its `dala.exs` parses with the expected keys, its `ios/build.sh` matches the native v4 build steps, and `mix compile` succeeds; fixed port-patch regex bug (`port: 4215, 4000` duplication), then LiveView smoke compiled cleanly and build.sh contained v4/Rust/iOS17 steps
- [x] 5.4 Bump the `dala_new` archive version in `mix.exs`, finalize the CHANGELOG entry, and verify `mix archive.build` succeeds producing the `.ez` archive

## Workflow follow-up

- Archive the change after review and verification are complete, then confirm all four capability specs are present in `openspec/specs/`.
