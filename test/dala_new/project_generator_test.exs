# SPDX-FileCopyrightText: 2024 Dala contributors <https://github.com/manhvu/dala/graphs/contributors>
#
# SPDX-License-Identifier: MIT

defmodule DalaNew.ProjectGeneratorTest do
  # async: false because some tests mutate the process-global DALA_BUNDLE_PREFIX
  # env var. Running them in parallel would race.
  use ExUnit.Case, async: false

  alias DalaNew.ProjectGenerator

  # ── assigns/1 ────────────────────────────────────────────────────────────────

  describe "assigns/1" do
    test "module_name is CamelCase of app_name" do
      assert ProjectGenerator.assigns("my_cool_app").module_name == "MyCoolApp"
    end

    test "single word app_name" do
      assert ProjectGenerator.assigns("myapp").module_name == "Myapp"
    end

    test "bundle_id uses com.example prefix by default" do
      System.delete_env("DALA_BUNDLE_PREFIX")
      assert ProjectGenerator.assigns("my_app").bundle_id == "com.example.my_app"
    end

    test "bundle_id honors DALA_BUNDLE_PREFIX env var" do
      System.put_env("DALA_BUNDLE_PREFIX", "net.acme")

      try do
        assigns = ProjectGenerator.assigns("my_app")
        assert assigns.bundle_id == "net.acme.my_app"
        assert assigns.java_package == "net.acme.my_app"
        assert assigns.java_path == "net/acme/my_app"
      after
        System.delete_env("DALA_BUNDLE_PREFIX")
      end
    end

    test "empty DALA_BUNDLE_PREFIX falls back to com.example" do
      System.put_env("DALA_BUNDLE_PREFIX", "")

      try do
        assert ProjectGenerator.assigns("my_app").bundle_id == "com.example.my_app"
      after
        System.delete_env("DALA_BUNDLE_PREFIX")
      end
    end

    test "java_package matches bundle_id" do
      a = ProjectGenerator.assigns("cool_app")
      assert a.java_package == a.bundle_id
    end

    test "lib_name strips underscores" do
      assert ProjectGenerator.assigns("my_cool_app").lib_name == "mycoolapp"
    end

    test "lib_name with no underscores is unchanged" do
      assert ProjectGenerator.assigns("myapp").lib_name == "myapp"
    end

    test "java_path replaces dots with slashes" do
      assert ProjectGenerator.assigns("my_app").java_path == "com/example/my_app"
    end

    test "display_name equals module_name" do
      a = ProjectGenerator.assigns("cool_app")
      assert a.display_name == a.module_name
    end

    test "app_name is preserved as-is" do
      assert ProjectGenerator.assigns("my_app").app_name == "my_app"
    end

    test "exposes the target dala and dala_dev versions" do
      a = ProjectGenerator.assigns("my_app")
      assert a.dala_version == "0.20.0"
      assert a.dala_dev_version == "0.14.1"
    end

    test "defaults to ml enabled and not simple_app" do
      a = ProjectGenerator.assigns("my_app")
      assert a.ml_enabled == true
      assert a.simple_app == false
    end

    test "supports --no-ml by disabling ml" do
      a = ProjectGenerator.assigns("my_app", ml: false)
      assert a.ml_enabled == false
      assert a.simple_app == false
    end

    test "simple_app disables ml even when ml is true" do
      a = ProjectGenerator.assigns("my_app", simple_app: true, ml: true)
      assert a.simple_app == true
      assert a.ml_enabled == false
    end
  end

  # ── liveview_phoenix_owned?/3 ────────────────────────────────────────────────
  #
  # Pure predicate: decides which native-template files must be skipped during
  # liveview_generate/3 so the freshly-generated Phoenix app's own files
  # (mix.exs with gettext/telemetry_metrics/etc., config/, lib/<app>/) survive
  # untouched. Regression target: any new template path that ends up
  # clobbering a Phoenix-owned file leaves the project unable to compile.

  describe "liveview_phoenix_owned?/3" do
    @root "/tmp/templates_root"

    defp owned?(rel, opts \\ [liveview: true]) do
      ProjectGenerator.liveview_phoenix_owned?(Path.join(@root, rel), @root, opts)
    end

    test "returns false when :liveview is not set (native path is unaffected)" do
      refute owned?("mix.exs.eex", [])
      refute owned?("config/config.exs.eex", [])
      refute owned?("lib/app_name/screen.ex.eex", [])
    end

    test "returns false when :liveview is explicitly false" do
      refute owned?("mix.exs.eex", liveview: false)
    end

    test "blocks mix.exs.eex (Phoenix's mix.exs has gettext/telemetry_metrics)" do
      assert owned?("mix.exs.eex")
    end

    test "blocks .gitignore.eex (Phoenix has its own)" do
      assert owned?(".gitignore.eex")
    end

    test "blocks .tool-versions.eex (Phoenix has its own)" do
      assert owned?(".tool-versions.eex")
    end

    test "blocks anything under config/" do
      assert owned?("config/config.exs.eex")
      assert owned?("config/dev.exs.eex")
      assert owned?("config/runtime.exs.eex")
    end

    test "blocks anything under lib/app_name/ (native screens collide with Phoenix lib)" do
      assert owned?("lib/app_name/screen.ex.eex")
      assert owned?("lib/app_name/audio.ex.eex")
      assert owned?("lib/app_name/webview.ex.eex")
    end

    test "blocks anything under priv/ (LiveView projects do not copy native priv assets)" do
      assert owned?("priv/static/something.txt")
      assert owned?("priv/repo/migrations/foo.exs")
    end

    test "does NOT block native-only paths (android/, ios/, src/, dala.exs)" do
      refute owned?("android/app/src/main/AndroidManifest.xml.eex")
      refute owned?("android/build.gradle.eex")
      refute owned?("ios/beam_main.m")
      refute owned?("ios/Info.plist.eex")
      refute owned?("src/app_name.erl.eex")
      refute owned?("dala.exs.eex")
    end

    test "does NOT block lib/app_name_web (Dala doesn't ship a _web tree)" do
      # Defensive: even though there's no native template at this path today,
      # if one ever lands it should be skipped explicitly via the lib/app_name/
      # rule, not implicitly by sharing prefix. This test pins the negative case.
      refute owned?("lib/app_name_web/router.ex.eex")
    end
  end

  # ── generate/2 ───────────────────────────────────────────────────────────────

  describe "generate/2" do
    setup do
      tmp = Path.join(System.tmp_dir!(), "dala_new_test_#{System.unique_integer([:positive])}")
      File.mkdir_p!(tmp)
      on_exit(fn -> File.rm_rf!(tmp) end)
      {:ok, tmp: tmp}
    end

    test "returns {:ok, project_dir}", %{tmp: tmp} do
      assert {:ok, dir} = ProjectGenerator.generate("test_app", tmp)
      assert String.ends_with?(dir, "test_app")
    end

    test "creates project directory", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.generate("test_app", tmp)
      assert File.dir?(dir)
    end

    test "returns error if directory already exists", %{tmp: tmp} do
      File.mkdir_p!(Path.join(tmp, "test_app"))
      assert {:error, msg} = ProjectGenerator.generate("test_app", tmp)
      assert msg =~ "already exists"
    end

    test "generates mix.exs", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.generate("test_app", tmp)
      assert File.exists?(Path.join(dir, "mix.exs"))
    end

    test "mix.exs contains correct app name", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.generate("test_app", tmp)
      content = File.read!(Path.join(dir, "mix.exs"))
      assert content =~ "app: :test_app"
    end

    test "mix.exs contains correct module name", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.generate("test_app", tmp)
      content = File.read!(Path.join(dir, "mix.exs"))
      assert content =~ "defmodule TestApp.MixProject"
    end

    test "mix.exs pins dala 0.20.0 and dala_dev 0.14.1", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.generate("test_app", tmp)
      content = File.read!(Path.join(dir, "mix.exs"))
      assert content =~ ~r/\{:dala,\s+"~> 0\.20\.0"\}/
      assert content =~ ~r/\{:dala_dev,\s+"~> 0\.14\.1", only: :dev, runtime: false\}/
    end

    test ".tool-versions pins dala 0.20.0", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.generate("test_app", tmp)
      content = File.read!(Path.join(dir, ".tool-versions"))
      assert content =~ "dala 0.20.0"
      refute content =~ "dala 0.7.2"
    end

    test "generates app.ex", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.generate("test_app", tmp)
      assert File.exists?(Path.join(dir, "lib/test_app/app.ex"))
    end

    test "app.ex references correct module and node name", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.generate("test_app", tmp)
      content = File.read!(Path.join(dir, "lib/test_app/app.ex"))
      assert content =~ "TestApp.App"
      assert content =~ "test_app_android@127.0.0.1"
    end

    test "generates home_screen.ex", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.generate("test_app", tmp)
      assert File.exists?(Path.join(dir, "lib/test_app/home_screen.ex"))
    end

    test "home_screen.ex references correct module", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.generate("test_app", tmp)
      content = File.read!(Path.join(dir, "lib/test_app/home_screen.ex"))
      assert content =~ "TestApp.HomeScreen"
    end

    test "generates AndroidManifest.xml", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.generate("test_app", tmp)
      manifest = Path.join(dir, "android/app/src/main/AndroidManifest.xml")
      assert File.exists?(manifest)
    end

    test "AndroidManifest.xml has correct bundle_id", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.generate("test_app", tmp)
      manifest = File.read!(Path.join(dir, "android/app/src/main/AndroidManifest.xml"))
      assert manifest =~ ~s(package="com.example.test_app")
    end

    test "generates MainActivity.kt in correct package path", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.generate("test_app", tmp)
      kt = Path.join(dir, "android/app/src/main/java/com/example/test_app/MainActivity.kt")
      assert File.exists?(kt)
    end

    test "MainActivity.kt has correct package declaration", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.generate("test_app", tmp)

      kt =
        File.read!(
          Path.join(dir, "android/app/src/main/java/com/example/test_app/MainActivity.kt")
        )

      assert kt =~ "package com.example.test_app"
    end

    test "MainActivity.kt has correct loadLibrary name", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.generate("test_app", tmp)

      kt =
        File.read!(
          Path.join(dir, "android/app/src/main/java/com/example/test_app/MainActivity.kt")
        )

      assert kt =~ ~s[System.loadLibrary("testapp")]
    end

    test "generates ios/beam_main.m", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.generate("test_app", tmp)
      assert File.exists?(Path.join(dir, "ios/beam_main.m"))
    end

    test "beam_main.m has correct APP_MODULE", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.generate("test_app", tmp)
      content = File.read!(Path.join(dir, "ios/beam_main.m"))
      assert content =~ ~s(#define APP_MODULE "test_app")
    end

    test "generates ios/Info.plist", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.generate("test_app", tmp)
      assert File.exists?(Path.join(dir, "ios/Info.plist"))
    end

    test "Info.plist has correct bundle_id and display_name", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.generate("test_app", tmp)
      content = File.read!(Path.join(dir, "ios/Info.plist"))
      assert content =~ "com.example.test_app"
      assert content =~ "TestApp"
    end

    test "generates android/local.properties", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.generate("test_app", tmp)
      assert File.exists?(Path.join(dir, "android/local.properties"))
    end

    test "generates android JNI CMakeLists.txt", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.generate("test_app", tmp)
      assert File.exists?(Path.join(dir, "android/app/src/main/jni/CMakeLists.txt"))
    end

    test "CMakeLists.txt uses lib_name for project and library", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.generate("test_app", tmp)
      content = File.read!(Path.join(dir, "android/app/src/main/jni/CMakeLists.txt"))
      assert content =~ "project(testapp)"
      assert content =~ "add_library(testapp SHARED"
    end

    test "CMakeLists.txt uses CMake variables not hardcoded paths", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.generate("test_app", tmp)
      content = File.read!(Path.join(dir, "android/app/src/main/jni/CMakeLists.txt"))
      assert content =~ "${OTP_RELEASE}"
      assert content =~ "${DALA_DIR}"
      refute content =~ "${OTP_BUILD}"
      refute content =~ "/Users/"
    end

    test "CMakeLists.txt configures 16 KB ELF alignment for Android native libs", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.generate("test_app", tmp)
      content = File.read!(Path.join(dir, "android/app/src/main/jni/CMakeLists.txt"))

      # Final app shared library link must emit 16 KB-aligned LOAD segments.
      assert content =~ "target_link_options(testapp PRIVATE"
      assert content =~ "\"-Wl,-z,max-page-size=16384\""
      assert content =~ "\"-Wl,-z,common-page-size=16384\""

      # Rust Android builds must also use 16 KB page-size linker settings.
      assert content =~
               "set(DALA_RUSTFLAGS \"-C link-arg=-Wl,-z,max-page-size=16384 -C link-arg=-Wl,-z,common-page-size=16384\")"

      assert content =~ "\"RUSTFLAGS=${DALA_RUSTFLAGS}\""
    end

    test "CMakeLists.txt supports 4 Android ABIs with explicit mapping and errors", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.generate("test_app", tmp)
      content = File.read!(Path.join(dir, "android/app/src/main/jni/CMakeLists.txt"))

      for abi <- ["arm64-v8a", "armeabi-v7a", "x86_64", "x86"] do
        assert content =~ abi
      end

      assert content =~ "OTP_RELEASE_X86_64"
      assert content =~ "OTP_RELEASE_X86"
      assert content =~ "x86_64-linux-android"
      assert content =~ "i686-linux-android"
      assert content =~ "x86_64-linux-android28-clang"
      assert content =~ "i686-linux-android28-clang"
      assert content =~ "unsupported ABI"
      assert content =~ "missing OTP runtime path for ABI"
      assert content =~ "could not find NDK clang linker for ABI"
      assert content =~ "DALA_ANDROID_ABIS / dala.android_abis"
    end

    test "generates android JNI beam_jni.c", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.generate("test_app", tmp)
      assert File.exists?(Path.join(dir, "android/app/src/main/jni/beam_jni.c"))
    end

    test "beam_jni.c has correct APP_MODULE and JNI method names", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.generate("test_app", tmp)
      content = File.read!(Path.join(dir, "android/app/src/main/jni/beam_jni.c"))
      assert content =~ ~s(#define APP_MODULE    "test_app")
      assert content =~ "Java_com_example_test_1app_MainActivity_nativeSetActivity"
      assert content =~ "Java_com_example_test_1app_MainActivity_nativeStartBeam"
    end

    test "beam_jni.c has correct BRIDGE_CLASS", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.generate("test_app", tmp)
      content = File.read!(Path.join(dir, "android/app/src/main/jni/beam_jni.c"))
      assert content =~ ~s("com/example/test_app/DalaBridge")
    end

    test "generates DalaBridge.kt in correct package path", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.generate("test_app", tmp)
      path = Path.join(dir, "android/app/src/main/java/com/example/test_app/DalaBridge.kt")
      assert File.exists?(path)
    end

    test "DalaBridge.kt has correct package declaration", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.generate("test_app", tmp)

      content =
        File.read!(Path.join(dir, "android/app/src/main/java/com/example/test_app/DalaBridge.kt"))

      assert content =~ "package com.example.test_app"
    end

    test "DalaBridge.kt exposes background execution lease contract", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.generate("test_app", tmp)

      bridge =
        File.read!(Path.join(dir, "android/app/src/main/java/com/example/test_app/DalaBridge.kt"))

      service =
        File.read!(
          Path.join(
            dir,
            "android/app/src/main/java/com/example/test_app/BeamForegroundService.kt"
          )
        )

      assert bridge =~ "fun backgroundAcquire(name: String, title: String, body: String): String"
      assert bridge =~ "fun backgroundRelease(): String"
      refute bridge =~ "background_keep_alive"
      refute bridge =~ "background_stop()"

      assert service =~ "EXTRA_TITLE"
      assert service =~ "EXTRA_BODY"
      assert service =~ "START_NOT_STICKY"
      refute service =~ "START_STICKY"
    end

    test "DalaBridge.kt decodes v4 full-tree frames with canonical validation", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.generate("test_app", tmp)

      content =
        File.read!(Path.join(dir, "android/app/src/main/java/com/example/test_app/DalaBridge.kt"))

      for token <- [
            "DalaProtocolException",
            "truncated binary payload",
            "invalid magic header",
            "unsupported protocol version",
            "unsupported protocol flags",
            "unexpected message type",
            "limit exceeded: count",
            "limit exceeded: prop_count",
            "limit exceeded: children_per_node",
            "limit exceeded: tree_depth",
            "duplicate node id",
            "duplicate property tag",
            "child id mismatch",
            "node count mismatch",
            "truncated child ids",
            "invalid UTF-8 payload",
            "unknown interned string id",
            "StandardCharsets.UTF_8",
            "layout_hash",
            "DalaNode(\"column\")",
            "c.remaining() != 0"
          ] do
        assert content =~ token, "missing v4 decoder check: #{token}"
      end
    end

    test "DalaBridge.kt kind table matches dala 0.12.0 v4 node kinds", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.generate("test_app", tmp)

      content =
        File.read!(Path.join(dir, "android/app/src/main/java/com/example/test_app/DalaBridge.kt"))

      [body] =
        Regex.run(~r/private val DALA_KIND_NAMES = arrayOf\(([\s\S]*?)\)/, content,
          capture: :all_but_first
        )

      names =
        Regex.scan(~r/"([^"]+)"/, body, capture: :all_but_first) |> List.flatten()

      assert length(names) == 58

      v4_path = Path.expand("../dala/priv/protocol/v4.json")

      if File.exists?(v4_path) do
        schema = Jason.decode!(File.read!(v4_path))

        expected =
          schema["node_kinds"]
          |> Enum.sort_by(& &1["id"])
          |> Enum.map(& &1["name"])

        assert names == expected
      else
        assert "list" in names
        assert "progress_bar" in names
        assert "webview" in names
        refute "lazy_list" in names
        refute "progress" in names
        refute "web_view" in names
      end
    end

    test "DalaBridge.kt exposes boolean JNI contract, patch fallback, and non-mutating failure",
         %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.generate("test_app", tmp)

      content =
        File.read!(Path.join(dir, "android/app/src/main/java/com/example/test_app/DalaBridge.kt"))

      assert content =~ "fun setRootFromBinary(data: ByteArray, transition: String): Boolean"
      assert content =~ "fun applyPatches(data: ByteArray): Boolean"

      [_, after_apply] =
        String.split(content, "fun applyPatches(data: ByteArray): Boolean", parts: 2)

      apply_block = String.slice(after_apply, 0, 240)
      assert apply_block =~ "Log.w(TAG"
      assert apply_block =~ "return false"

      {decode_idx, _} = :binary.match(content, "val node = decodeDalaBinary(data)")
      assert content =~ "_rootState.value = RootState(newKey, transition, node)"

      {assign_idx, _} =
        :binary.match(content, "_rootState.value = RootState(newKey, transition, node)")

      assert assign_idx > decode_idx
    end

    test "DalaBridge.kt renderer handles canonical component names and legacy aliases",
         %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.generate("test_app", tmp)

      content =
        File.read!(Path.join(dir, "android/app/src/main/java/com/example/test_app/DalaBridge.kt"))

      assert content =~ ~s("progress", "progress_bar" -> DalaProgress)
      assert content =~ ~s("lazy_list", "list" -> DalaLazyList)
      assert content =~ ~s("web_view", "webview" -> DalaWebView)

      for {name, fun} <- [
            {"dropdown_select", "DalaDropdownSelect"},
            {"link", "DalaLink"},
            {"pager", "DalaPager"},
            {"rich_text", "DalaRichText"},
            {"swipe_actions", "DalaSwipeActions"}
          ] do
        assert content =~ ~r/"#{name}"\s*->\s*#{fun}\(node, m\)/
      end
    end

    test "app/build.gradle reads local.properties for CMake paths", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.generate("test_app", tmp)
      content = File.read!(Path.join(dir, "android/app/build.gradle"))
      assert content =~ "local.properties"
      assert content =~ "dala.otp_release"
      refute content =~ "dala.otp_build"
      refute content =~ "DALA_OTP_SRC"
      assert content =~ "CMakeLists.txt"
    end

    test "app/build.gradle supports ABI selection and ABI-specific OTP inputs", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.generate("test_app", tmp)
      content = File.read!(Path.join(dir, "android/app/build.gradle"))

      assert content =~ "dala.android_abis"
      assert content =~ "DALA_ANDROID_ABIS"
      assert content =~ "arm64-v8a,armeabi-v7a"
      assert content =~ "abiFilters(*dalaAndroidAbis)"
      assert content =~ "-DOTP_RELEASE_X86_64=${dalaOtpReleaseX86_64}"
      assert content =~ "-DOTP_RELEASE_X86=${dalaOtpReleaseX86}"
      assert content =~ "DALA_ANDROID_OTP_RELEASE_X86_64"
      assert content =~ "DALA_ANDROID_OTP_RELEASE_X86"
    end

    test "CMakeLists.txt has no deleted C sources and builds/link Rust libs", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.generate("test_app", tmp)
      content = File.read!(Path.join(dir, "android/app/src/main/jni/CMakeLists.txt"))

      refute content =~ "dala_nif.c"
      refute content =~ "dala_beam.c"
      refute content =~ "driver_tab_android.c"
      assert content =~ "native/dala_nif/Cargo.toml"
      assert content =~ "android/jni/rust/Cargo.toml"
      assert content =~ "beam_jni.c"
      assert content =~ "target_link_libraries(testapp\n    PRIVATE"
      # deterministic target dir so Hex dep (no workspace root) builds to the linked path
      assert content =~ ~s|set(DALA_CARGO_TARGET_DIR "${DALA_DIR}/target")|
      assert content =~ "CARGO_TARGET_DIR=${DALA_CARGO_TARGET_DIR}"
    end

    test "assigns jni_package escapes underscores correctly" do
      a = ProjectGenerator.assigns("test_app")
      assert a.jni_package == "com_example_test_1app"
    end

    test "assigns jni_package with no underscores is unchanged" do
      a = ProjectGenerator.assigns("myapp")
      assert a.jni_package == "com_example_myapp"
    end

    test "generates ios/AppDelegate.m", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.generate("test_app", tmp)
      assert File.exists?(Path.join(dir, "ios/AppDelegate.m"))
    end

    test "AppDelegate.m imports DalaApp-Swift.h (standardized header name)", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.generate("test_app", tmp)
      content = File.read!(Path.join(dir, "ios/AppDelegate.m"))
      assert content =~ ~s(#import "DalaApp-Swift.h")
    end

    test "generates ios/build.sh", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.generate("test_app", tmp)
      assert File.exists?(Path.join(dir, "ios/build.sh"))
    end

    test "build.sh is executable", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.generate("test_app", tmp)
      {:ok, %{mode: mode}} = File.stat(Path.join(dir, "ios/build.sh"))
      assert Bitwise.band(mode, 0o100) != 0
    end

    test "build.sh references correct app name", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.generate("test_app", tmp)
      content = File.read!(Path.join(dir, "ios/build.sh"))
      assert content =~ "test_app/ebin"
    end

    test "build.sh uses env vars for paths", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.generate("test_app", tmp)
      content = File.read!(Path.join(dir, "ios/build.sh"))
      assert content =~ "DALA_DIR"
      assert content =~ "DALA_ELIXIR_LIB"
      assert content =~ "DALA_IOS_OTP_ROOT"
      refute content =~ "DALA_OTP_SRC"
    end

    test "build.sh compiles and links DalaBinaryProtocol.m for protocol v4", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.generate("test_app", tmp)
      content = File.read!(Path.join(dir, "ios/build.sh"))

      assert content =~
               ~s(-c "$DALA_DIR/ios/DalaBinaryProtocol.m" -o "$BUILD_DIR/DalaBinaryProtocol.o")

      assert content =~ ~s("$BUILD_DIR/DalaBinaryProtocol.o" \\)
      assert content =~ "libdala_beam_ios.a"
      assert content =~ "libdala_nif.a"
      assert content =~ "NIF_FORCE_LOAD_ARGS=\"-Xlinker -force_load -Xlinker $RUST_NIF_LIB\""
      assert content =~ "arm64-apple-ios17.0-simulator"
      assert content =~ "x86_64-apple-ios17.0-simulator"
      assert content =~ "DALA_BUILD_ENV"
      assert content =~ "DALA_IOS_SIM_ARCH"
      assert content =~ DalaNew.IosBuildSteps.native_compile_and_link("TestApp")
    end

    test "build.sh builds and force-loads required Rust iOS staticlibs", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.generate("test_app", tmp)
      content = File.read!(Path.join(dir, "ios/build.sh"))

      # Beam launcher staticlib (target-aware)
      assert content =~ "ios/rust/target/$RUST_IOS_TARGET/release/libdala_beam_ios.a"
      assert content =~ "$RUST_IOS_LIB"

      # Dala NIF staticlib must resolve crate-local cargo target path (standalone crate)
      assert content =~ "native/dala_nif/target/$RUST_IOS_TARGET/release/libdala_nif.a"
      assert content =~ "native/dala_nif/target/release/libdala_nif.a"

      refute content =~
               ~s{RUST_NIF_LIB=$(ls "$DALA_DIR/target/aarch64-apple-ios-sim/release/libdala_nif.a" 2>/dev/null | head -1 || true)}

      # Both required libs are force-linked / linked and missing libs fail loudly
      assert content =~ "NIF_FORCE_LOAD_ARGS=\"-Xlinker -force_load -Xlinker $RUST_NIF_LIB\""
      assert content =~ "$NIF_FORCE_LOAD_ARGS"
      assert content =~ "ERROR: Missing required Rust staticlib libdala_beam_ios.a"
      assert content =~ "ERROR: Missing required Rust staticlib libdala_nif.a"
      assert content =~ "ios/rust/build_ios.sh"
      assert content =~ "--env \"$RUST_IOS_ENV\" --arch \"$RUST_IOS_ARCH\""

      refute content =~
               "cargo build --manifest-path native/dala_nif/Cargo.toml --target aarch64-apple-ios-sim --release --lib 2>/dev/null || true"
    end

    test "build.sh has no removed C/ObjC sources or duplicate Rust symbol stubs", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.generate("test_app", tmp)
      content = File.read!(Path.join(dir, "ios/build.sh"))

      refute content =~ "ios/dala_nif.m"
      refute content =~ "ios/dala_beam.m"
      refute content =~ "ios/driver_tab_ios.c"
      refute content =~ "void dala_start_beam"
      assert content =~ "DalaCompat.m"
    end

    test "build.sh only references iOS sources that exist in dala 0.12.0", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.generate("test_app", tmp)
      content = File.read!(Path.join(dir, "ios/build.sh"))

      sources =
        Regex.scan(~r/\$DALA_DIR\/ios\/([\w.\-]+)/, content, capture: :all_but_first)
        |> List.flatten()
        |> Enum.uniq()

      expected =
        ~w(DalaNode.m DalaBinaryProtocol.m DalaCompat.m DalaViewModel.swift DalaRootView.swift DalaDemo-Bridging-Header.h rust)

      assert "DalaBinaryProtocol.m" in sources

      assert Enum.all?(sources, &(&1 in expected)),
             "unexpected iOS sources: #{inspect(sources -- expected)}"

      dala_dir = System.get_env("DALA_DIR") || Path.expand("../dala")

      if File.dir?(Path.join(dala_dir, "ios")) do
        for source <- sources do
          assert File.exists?(Path.join([dala_dir, "ios", source])),
                 "referenced dala iOS source missing in checkout: ios/#{source}"
        end
      end
    end

    test "generates dala.exs config template", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.generate("test_app", tmp)
      assert File.exists?(Path.join(dir, "dala.exs"))
    end

    test "dala.exs mentions dala_dir and elixir_lib but not otp_src", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.generate("test_app", tmp)
      content = File.read!(Path.join(dir, "dala.exs"))
      assert content =~ "dala_dir"
      assert content =~ "elixir_lib"
      assert content =~ "bundle_id"
      refute content =~ "otp_src"
    end

    test "dala.exs parses for dala_dev 0.14.1 and documents optional elixir_lib", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.generate("test_app", tmp)
      path = Path.join(dir, "dala.exs")
      config = Config.Reader.read!(path)
      dev = config[:dala_dev]
      assert is_binary(dev[:dala_dir])
      assert is_binary(dev[:elixir_lib])
      assert dev[:bundle_id] == "com.example.test_app"

      content = File.read!(path)
      assert content =~ "Optional"
      assert content =~ "auto-detects"
    end

    test "dala.exs sets default bundle_id from app name and honors DALA_BUNDLE_PREFIX", %{
      tmp: tmp
    } do
      System.delete_env("DALA_BUNDLE_PREFIX")
      {:ok, dir} = ProjectGenerator.generate("test_app", tmp)
      config = Config.Reader.read!(Path.join(dir, "dala.exs"))
      assert config[:dala_dev][:bundle_id] == "com.example.test_app"

      System.put_env("DALA_BUNDLE_PREFIX", "net.acme")

      try do
        {:ok, dir2} = ProjectGenerator.generate("prefixed_app", tmp)
        config2 = Config.Reader.read!(Path.join(dir2, "dala.exs"))
        assert config2[:dala_dev][:bundle_id] == "net.acme.prefixed_app"
      after
        System.delete_env("DALA_BUNDLE_PREFIX")
      end
    end

    test "generates .gitignore", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.generate("test_app", tmp)
      assert File.exists?(Path.join(dir, ".gitignore"))
    end

    test ".gitignore excludes dala.exs", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.generate("test_app", tmp)
      content = File.read!(Path.join(dir, ".gitignore"))
      assert content =~ "dala.exs"
    end

    test "generates android/gradlew", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.generate("test_app", tmp)
      assert File.exists?(Path.join(dir, "android/gradlew"))
    end

    test "android/gradlew is executable", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.generate("test_app", tmp)
      {:ok, %{mode: mode}} = File.stat(Path.join(dir, "android/gradlew"))
      assert Bitwise.band(mode, 0o100) != 0
    end

    test "generates android/gradle/wrapper/gradle-wrapper.jar", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.generate("test_app", tmp)
      jar = Path.join(dir, "android/gradle/wrapper/gradle-wrapper.jar")
      assert File.exists?(jar)
      assert File.stat!(jar).size > 0
    end

    test "generates android/gradle/wrapper/gradle-wrapper.properties", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.generate("test_app", tmp)
      props = Path.join(dir, "android/gradle/wrapper/gradle-wrapper.properties")
      assert File.exists?(props)
      assert File.read!(props) =~ "distributionUrl"
    end

    # ── Erlang bootstrap ───────────────────────────────────────────────────────

    test "generates src/test_app.erl bootstrap", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.generate("test_app", tmp)
      assert File.exists?(Path.join(dir, "src/test_app.erl"))
    end

    test "src/test_app.erl has correct module, export, and Elixir App call", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.generate("test_app", tmp)
      content = File.read!(Path.join(dir, "src/test_app.erl"))
      assert content =~ "-module(test_app)."
      assert content =~ "-export([start/0])."
      assert content =~ "'Elixir.TestApp.App':start()"
    end

    test "mix.exs has erlc_paths: [\"src\"]", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.generate("test_app", tmp)
      content = File.read!(Path.join(dir, "mix.exs"))
      assert content =~ ~s(erlc_paths: ["src"])
    end

    test "mix.exs does not include avatarex or image deps", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.generate("test_app", tmp)
      content = File.read!(Path.join(dir, "mix.exs"))
      refute content =~ "avatarex"
      refute content =~ ~s({:image,)
    end

    # ── Android icon ───────────────────────────────────────────────────────────

    test "AndroidManifest.xml has android:icon attribute", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.generate("test_app", tmp)
      content = File.read!(Path.join(dir, "android/app/src/main/AndroidManifest.xml"))
      assert content =~ ~s(android:icon="@mipmap/ic_launcher")
    end

    # ── iOS icon ───────────────────────────────────────────────────────────────

    test "Info.plist has CFBundleIconName set to AppIcon", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.generate("test_app", tmp)
      content = File.read!(Path.join(dir, "ios/Info.plist"))
      assert content =~ "CFBundleIconName"
      assert content =~ "AppIcon"
    end

    test "Info.plist does not declare silent-audio background mode by default", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.generate("test_app", tmp)
      content = File.read!(Path.join(dir, "ios/Info.plist"))
      refute content =~ "UIBackgroundModes"
      refute content =~ "<string>audio</string>"
    end

    test "build.sh does not use xcrun simctl launch --console", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.generate("test_app", tmp)
      content = File.read!(Path.join(dir, "ios/build.sh"))
      refute content =~ "--console"
    end

    test "build.sh merges actool partial plist into Info.plist", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.generate("test_app", tmp)
      content = File.read!(Path.join(dir, "ios/build.sh"))
      assert content =~ "PlistBuddy"
      assert content =~ "Merge"
      assert content =~ "output-partial-info-plist"
    end

    test "build.sh BEAMS_DIR uses app_name not a hardcoded value", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.generate("test_app", tmp)
      content = File.read!(Path.join(dir, "ios/build.sh"))
      assert content =~ ~s(BEAMS_DIR="$OTP_ROOT/otp/test_app")
      refute content =~ "beamhello"
    end

    test "build.sh spot-check references Elixir module beam not app_name.beam", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.generate("test_app", tmp)
      content = File.read!(Path.join(dir, "ios/build.sh"))
      assert content =~ "Elixir.TestApp.App.beam"
    end

    test "build.sh supports simulator arm64/x86_64 and device target resolution", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.generate("test_app", tmp)
      content = File.read!(Path.join(dir, "ios/build.sh"))

      # env/arch resolution
      assert content =~ "DALA_BUILD_ENV_RESOLVED=\"${DALA_BUILD_ENV:-ios-simulator}\""
      assert content =~ "DALA_IOS_SIM_ARCH_RESOLVED=\"${DALA_IOS_SIM_ARCH:-auto}\""
      assert content =~ "x86_64-apple-ios17.0-simulator"
      assert content =~ "aarch64-apple-iossimulator"
      assert content =~ "x86_64-apple-iossimulator"
      assert content =~ "ios-device"
      assert content =~ "arm64-apple-ios17.0"
      assert content =~ "aarch64-apple-ios"

      # target-aware rust build
      assert content =~
               "bash ios/rust/build_ios.sh --env \"$RUST_IOS_ENV\" --arch \"$RUST_IOS_ARCH\""

      assert content =~ "RUST_IOS_TARGET=\"x86_64-apple-ios\""
      assert content =~ "RUST_IOS_TARGET=\"aarch64-apple-ios-sim\""

      # missing OTP include fails actionably
      assert content =~
               "Missing OTP include dir for $DALA_BUILD_ENV_RESOLVED arch $DALA_IOS_SIM_ARCH_RESOLVED"

      # no hardcoded single-arch compile flags
      refute content =~ "cc -arch arm64 -mios-simulator-version-min=17.0"
      refute content =~ "-I$OTP_ROOT/$ERTS_VSN/include/aarch64-apple-iossimulator \\"
    end

    test "generated ios/build.sh passes bash -n", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.generate("test_app", tmp)
      path = Path.join(dir, "ios/build.sh")
      {out, status} = System.cmd("bash", ["-n", path], stderr_to_stdout: true)
      assert status == 0, "bash -n failed:\n#{out}"
    end

    # ── Default multi-screen starter (no legacy demo screen set) ──────────────

    test "default native generation emits multi-screen starter without legacy demo files", %{
      tmp: tmp
    } do
      {:ok, dir} = ProjectGenerator.generate("test_app", tmp)

      assert File.exists?(Path.join(dir, "lib/test_app/home_screen.ex"))
      assert File.exists?(Path.join(dir, "lib/test_app/components_screen.ex"))
      assert File.exists?(Path.join(dir, "lib/test_app/profile_screen.ex"))
      assert File.exists?(Path.join(dir, "lib/test_app/ml_screen.ex"))
      refute File.exists?(Path.join(dir, "lib/test_app/info_screen.ex"))

      for legacy <-
            ~w(audio_screen camera_screen dice_screen list_screen storage_screen text_screen webview_screen db round rounds info_screen) do
        refute File.exists?(Path.join(dir, "lib/test_app/#{legacy}.ex")),
               "legacy #{legacy}.ex should not be generated"
      end
    end

    test "default app.ex wires multi-screen starter and ML setup", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.generate("test_app", tmp)
      content = File.read!(Path.join(dir, "lib/test_app/app.ex"))

      assert content =~ "TestApp.HomeScreen"
      assert content =~ "TestApp.ComponentsScreen"
      assert content =~ "TestApp.ProfileScreen"
      assert content =~ "TestApp.MlScreen"
      assert content =~ "Dala.ML.setup()"
      refute content =~ "TestApp.InfoScreen"
      refute content =~ "TestApp.DB.start_link()"
    end

    test "default home screen navigates to starter screens", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.generate("test_app", tmp)
      content = File.read!(Path.join(dir, "lib/test_app/home_screen.ex"))

      assert content =~ "Your modern Dala starter"
      assert content =~ "Explore screens"
      assert content =~ "open_components"
      assert content =~ "open_profile"
      assert content =~ "open_ml"
      assert content =~ "Dala.Socket.push_screen(socket, TestApp.ComponentsScreen)"
      assert content =~ "Dala.Socket.push_screen(socket, TestApp.ProfileScreen)"
      assert content =~ "Dala.Socket.push_screen(socket, TestApp.MlScreen)"
      refute content =~ "open_info"
      refute content =~ "InfoScreen"
    end

    test "ml screen demonstrates a Burn flow via public Dala.ML APIs", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.generate("test_app", tmp)
      content = File.read!(Path.join(dir, "lib/test_app/ml_screen.ex"))

      assert content =~ "defmodule TestApp.MlScreen"
      assert content =~ "Dala.ML.setup()"
      assert content =~ "Dala.ML.Burn.available?()"
      assert content =~ "Dala.ML.Burn.device_info()"
      assert content =~ "Dala.ML.Burn.smoke_test()"
      refute content =~ "Dala.ML.Burn.configure!("
    end

    test "components and profile screens provide back navigation and real use-case UI", %{
      tmp: tmp
    } do
      {:ok, dir} = ProjectGenerator.generate("test_app", tmp)

      components = File.read!(Path.join(dir, "lib/test_app/components_screen.ex"))
      profile = File.read!(Path.join(dir, "lib/test_app/profile_screen.ex"))

      assert components =~ "defmodule TestApp.ComponentsScreen"
      assert components =~ "Dala.Socket.pop_screen(socket)"
      assert components =~ "search_bar"
      assert components =~ "text_field"
      assert components =~ "switch"

      assert profile =~ "defmodule TestApp.ProfileScreen"
      assert profile =~ "Dala.Socket.pop_screen(socket)"
      assert profile =~ "avatar"
      assert profile =~ "switch"
    end

    test "--no-ml keeps multi-screen starter without ML screen or setup", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.generate("test_app", tmp, ml: false)

      assert File.exists?(Path.join(dir, "lib/test_app/home_screen.ex"))
      assert File.exists?(Path.join(dir, "lib/test_app/components_screen.ex"))
      assert File.exists?(Path.join(dir, "lib/test_app/profile_screen.ex"))
      refute File.exists?(Path.join(dir, "lib/test_app/ml_screen.ex"))

      app = File.read!(Path.join(dir, "lib/test_app/app.ex"))
      home = File.read!(Path.join(dir, "lib/test_app/home_screen.ex"))
      refute app =~ "MlScreen"
      refute app =~ "Dala.ML.setup()"
      refute home =~ "open_ml"
      refute home =~ "MlScreen"
      assert app =~ "ComponentsScreen"
      assert app =~ "ProfileScreen"
      assert home =~ "open_components"
      assert home =~ "open_profile"
      refute home =~ "open_info"
    end

    test "--simple-app generates only minimal app and home screen with Đà Lạt", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.generate("test_app", tmp, simple_app: true)

      assert File.exists?(Path.join(dir, "lib/test_app/app.ex"))
      assert File.exists?(Path.join(dir, "lib/test_app/home_screen.ex"))
      refute File.exists?(Path.join(dir, "lib/test_app/info_screen.ex"))
      refute File.exists?(Path.join(dir, "lib/test_app/components_screen.ex"))
      refute File.exists?(Path.join(dir, "lib/test_app/profile_screen.ex"))
      refute File.exists?(Path.join(dir, "lib/test_app/ml_screen.ex"))
      refute File.exists?(Path.join(dir, "lib/test_app/db.ex"))

      home = File.read!(Path.join(dir, "lib/test_app/home_screen.ex"))
      app = File.read!(Path.join(dir, "lib/test_app/app.ex"))
      assert home =~ "Đà Lạt"
      assert home =~ "Dala starter"
      refute home =~ "open_info"
      refute home =~ "open_ml"
      refute home =~ "open_components"
      refute home =~ "open_profile"
      refute home =~ "push_screen"
      refute app =~ "Dala.ML.setup()"
      refute app =~ "InfoScreen"
      refute app =~ "ComponentsScreen"
      refute app =~ "ProfileScreen"
      refute app =~ "MlScreen"
    end

    test "does not generate migrations", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.generate("test_app", tmp)
      refute File.exists?(Path.join(dir, "priv/repo/migrations"))
    end

    test "generates config/config.exs without Ecto config", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.generate("test_app", tmp)
      path = Path.join(dir, "config/config.exs")
      assert File.exists?(path)
      refute File.read!(path) =~ "ecto_repos"
    end

    test "does not generate repo.ex or migrations", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.generate("test_app", tmp)
      refute File.exists?(Path.join(dir, "lib/test_app/repo.ex"))
      refute File.exists?(Path.join(dir, "priv/repo/migrations"))
    end

    test "CMakeLists.txt omits sqlite3_nif target", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.generate("test_app", tmp)
      content = File.read!(Path.join(dir, "android/app/src/main/jni/CMakeLists.txt"))
      refute content =~ "sqlite3_nif"
      refute content =~ "exqlite"
      refute content =~ "DALA_DEPS_DIR"
    end

    # ── CMake PRIVATE keyword — ERTS atom table isolation ────────────────────────
    #
    # target_link_libraries without the PRIVATE keyword defaults to PUBLIC in
    # CMake 3.x, propagating --whole-archive libbeam.a transitively to every
    # consumer of the main library. PRIVATE confines --whole-archive to the main
    # app library only.

    test "CMakeLists.txt target_link_libraries uses PRIVATE", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.generate("test_app", tmp)
      content = File.read!(Path.join(dir, "android/app/src/main/jni/CMakeLists.txt"))
      assert content =~ "target_link_libraries(testapp\n    PRIVATE"
    end

    test "build.sh copies cubdb and omits SQLite NIF steps", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.generate("test_app", tmp)
      content = File.read!(Path.join(dir, "ios/build.sh"))
      assert content =~ "cubdb/ebin"
      refute content =~ "exqlite"
      refute content =~ "sqlite3_nif"
      refute content =~ "ecto_sqlite3"
      refute content =~ "priv/repo/migrations"
    end

    test ".gitignore excludes priv/data", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.generate("test_app", tmp)
      assert File.read!(Path.join(dir, ".gitignore")) =~ "priv/data/"
    end

    # ── Keyboard dismissal fix ─────────────────────────────────────────────────
    #
    # AnimatedContent used to key on the entire RootState (node + transition),
    # which meant every BEAM re-render (transition == "none") swapped composable
    # content, dropped focus, and dismissed the keyboard. The fix is:
    #   1. RootState carries a navKey integer that only increments on actual
    #      navigation transitions (push/pop/reset).
    #   2. AnimatedContent uses contentKey = { it.navKey } so same-screen renders
    #      recompose in place — no content swap, no focus loss, no keyboard dismissal.

    test "DalaBridge.kt RootState has navKey as first field", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.generate("test_app", tmp)

      content =
        File.read!(Path.join(dir, "android/app/src/main/java/com/example/test_app/DalaBridge.kt"))

      assert content =~ "data class RootState(val navKey: Int,"
    end

    test "DalaBridge.kt setRootJson increments navKey only on navigation transitions", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.generate("test_app", tmp)

      content =
        File.read!(Path.join(dir, "android/app/src/main/java/com/example/test_app/DalaBridge.kt"))

      assert content =~ "navKey + 1"
      assert content =~ ~s(transition != "none")
    end

    test "MainActivity.kt AnimatedContent uses contentKey on navKey", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.generate("test_app", tmp)

      content =
        File.read!(
          Path.join(dir, "android/app/src/main/java/com/example/test_app/MainActivity.kt")
        )

      assert content =~ "contentKey"
      assert content =~ "it.navKey"
    end
  end

  # ── liveview_generate/3 ──────────────────────────────────────────────────────
  #
  # These tests call `mix phx.new` as a subprocess — tagged :integration so they
  # are excluded from the fast unit-test run. Run explicitly with:
  #
  #   mix test --only integration
  #
  # They require the phx_new archive to be installed:
  #   mix archive.install hex phx_new --force

  describe "liveview_generate/3" do
    setup do
      tmp = Path.join(System.tmp_dir!(), "dala_new_lv_test_#{System.unique_integer([:positive])}")
      File.mkdir_p!(tmp)
      on_exit(fn -> File.rm_rf!(tmp) end)
      {:ok, tmp: tmp}
    end

    @tag :integration
    test "returns {:ok, project_dir}", %{tmp: tmp} do
      assert {:ok, dir} = ProjectGenerator.liveview_generate("lv_test", tmp)
      assert String.ends_with?(dir, "lv_test")
    end

    @tag :integration
    test "creates project directory", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.liveview_generate("lv_test", tmp)
      assert File.dir?(dir)
    end

    @tag :integration
    test "returns error if directory already exists", %{tmp: tmp} do
      File.mkdir_p!(Path.join(tmp, "lv_test"))
      assert {:error, msg} = ProjectGenerator.liveview_generate("lv_test", tmp)
      assert msg =~ "already exists"
    end

    @tag :integration
    test "generates mix.exs with dala dep", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.generate("test_app", tmp)
      content = File.read!(Path.join(dir, "mix.exs"))
      assert content =~ ":dala"
      assert content =~ ":dala_dev"
    end

    @tag :integration
    test "mix.exs preserves Phoenix-owned deps (regression: native mix.exs.eex must not clobber Phoenix's)",
         %{tmp: tmp} do
      # The native template ships its own mix.exs.eex which has *only* :dala/:dala_dev.
      # If `liveview_phoenix_owned?/3` ever stops blocking it, the freshly-generated
      # Phoenix mix.exs gets overwritten and the project can no longer compile —
      # `Gettext` / `Telemetry.Metrics` come back as "module not loaded".
      # Pin every dep that phx.new --no-ecto puts in the file.
      {:ok, dir} = ProjectGenerator.liveview_generate("lv_test", tmp)
      content = File.read!(Path.join(dir, "mix.exs"))

      assert content =~ ":phoenix,",
             "phx.new's mix.exs got clobbered — :phoenix dep is missing"

      assert content =~ ":phoenix_html",
             "phx.new's mix.exs got clobbered — :phoenix_html dep is missing"

      assert content =~ ":phoenix_live_view",
             "phx.new's mix.exs got clobbered — :phoenix_live_view dep is missing"

      assert content =~ ":gettext",
             "phx.new's mix.exs got clobbered — :gettext dep is missing"

      assert content =~ ":telemetry_metrics",
             "phx.new's mix.exs got clobbered — :telemetry_metrics dep is missing"

      assert content =~ ":telemetry_poller",
             "phx.new's mix.exs got clobbered — :telemetry_poller dep is missing"

      assert content =~ ":bandit",
             "phx.new's mix.exs got clobbered — :bandit dep is missing"

      assert content =~ ":jason",
             "phx.new's mix.exs got clobbered — :jason dep is missing"
    end

    @tag :integration
    test "config/config.exs is Phoenix's (regression: native config must not clobber Phoenix's)",
         %{tmp: tmp} do
      # Phoenix's config has Endpoint config, esbuild, tailwind, etc. The native
      # template's config has only logger + dala settings. If the blocklist
      # regresses on `config/`, none of the Phoenix wiring survives.
      {:ok, dir} = ProjectGenerator.liveview_generate("lv_test", tmp)
      content = File.read!(Path.join(dir, "config/config.exs"))
      # Endpoint config is a marker only Phoenix's config has.
      assert content =~ "LvTestWeb.Endpoint",
             "phx.new's config/config.exs got clobbered — Endpoint config missing"
    end

    @tag :integration
    test ".gitignore is Phoenix's plus dala.exs patch", %{tmp: tmp} do
      # Phoenix's .gitignore ignores _build, deps, *.beam, etc. The native template
      # has its own slimmer version. The blocklist keeps Phoenix's; apply_liveview_patches
      # appends dala.exs to it. Both should be present — regression: clobbering Phoenix's
      # .gitignore would lose the standard Elixir/Phoenix exclusions.
      {:ok, dir} = ProjectGenerator.liveview_generate("lv_test", tmp)
      content = File.read!(Path.join(dir, ".gitignore"))
      # _build is in every Phoenix-generated .gitignore, not in the bare-Dala one.
      assert content =~ "_build",
             "phx.new's .gitignore got clobbered — _build exclusion missing"

      # And the patch step still ran:
      assert content =~ "dala.exs"
    end

    @tag :integration
    test "generates dala_screen.ex", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.liveview_generate("lv_test", tmp)
      assert File.exists?(Path.join(dir, "lib/lv_test/dala_screen.ex"))
    end

    @tag :integration
    test "dala_screen.ex uses correct module name and Dala.Spark.Dsl", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.liveview_generate("lv_test", tmp)
      content = File.read!(Path.join(dir, "lib/lv_test/dala_screen.ex"))
      assert content =~ "defmodule LvTest.DalaScreen"
      assert content =~ "use Dala.Spark.Dsl"

      # Port is derived from the bundle id ("com.example.lv_test" → 4269) and
      # must match the port patched into config/dev.exs.
      port = ProjectGenerator.liveview_port("com.example.lv_test")
      assert content =~ "http://127.0.0.1:#{port}/"
    end

    @tag :integration
    test "generates dala.exs with liveview_port", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.liveview_generate("lv_test", tmp)
      content = File.read!(Path.join(dir, "dala.exs"))
      assert content =~ "liveview_port:"
      assert content =~ "dala_dev"
      assert content =~ "bundle_id"
    end

    @tag :integration
    test "dala.exs contains dala_dir and elixir_lib", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.liveview_generate("lv_test", tmp)
      content = File.read!(Path.join(dir, "dala.exs"))
      assert content =~ "dala_dir"
      assert content =~ "elixir_lib"
      assert content =~ ~s(bundle_id: "com.example.lv_test")
    end

    @tag :integration
    test "LiveView dala.exs parses with default bundle id and existing keys", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.liveview_generate("lv_test", tmp)
      config = Config.Reader.read!(Path.join(dir, "dala.exs"))

      dev = config[:dala_dev]
      assert is_binary(dev[:dala_dir])
      assert is_binary(dev[:elixir_lib])
      assert dev[:bundle_id] == "com.example.lv_test"

      dala = config[:dala]
      assert is_integer(dala[:liveview_port])
      assert is_binary(dala[:secret_key_base])
      assert is_binary(dala[:signing_salt])
    end

    @tag :integration
    test "patches assets/js/app.js with DalaHook", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.liveview_generate("lv_test", tmp)
      content = File.read!(Path.join(dir, "assets/js/app.js"))
      assert content =~ "const DalaHook ="
      assert content =~ "hooks: {DalaHook"
      assert content =~ "pushEvent(\"dala_message\", data)"
    end

    @tag :integration
    test "patches root.html.heex with dala-bridge element", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.liveview_generate("lv_test", tmp)

      root_html =
        Path.join(dir, "lib/lv_test_web/components/layouts/root.html.heex")

      assert File.exists?(root_html)
      content = File.read!(root_html)
      assert content =~ ~s(id="dala-bridge")
      assert content =~ ~s(phx-hook="DalaHook")
    end

    @tag :integration
    test "generates lib/<app>/dala_app.ex BEAM entry point", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.liveview_generate("lv_test", tmp)
      assert File.exists?(Path.join(dir, "lib/lv_test/dala_app.ex"))
    end

    @tag :integration
    test "dala_app.ex starts Phoenix app and DalaScreen", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.liveview_generate("lv_test", tmp)
      content = File.read!(Path.join(dir, "lib/lv_test/dala_app.ex"))
      assert content =~ "defmodule LvTest.DalaApp"
      assert content =~ "ensure_all_started(:lv_test)"
      assert content =~ "Dala.Screen.start_root(LvTest.DalaScreen)"
    end

    @tag :integration
    test "generates src/<app>.erl Erlang bootstrap", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.liveview_generate("lv_test", tmp)
      assert File.exists?(Path.join(dir, "src/lv_test.erl"))
    end

    @tag :integration
    test "src/lv_test.erl calls DalaApp not App", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.liveview_generate("lv_test", tmp)
      content = File.read!(Path.join(dir, "src/lv_test.erl"))
      assert content =~ "'Elixir.LvTest.DalaApp':start()"
      refute content =~ "'Elixir.LvTest.App':start()"
    end

    @tag :integration
    test "mix.exs has erlc_paths: [\"src\"]", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.liveview_generate("lv_test", tmp)
      content = File.read!(Path.join(dir, "mix.exs"))
      assert content =~ ~s(erlc_paths: ["src"])
    end

    @tag :integration
    test "application.ex is NOT patched (Phoenix owns supervision tree)", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.liveview_generate("lv_test", tmp)
      content = File.read!(Path.join(dir, "lib/lv_test/application.ex"))
      # Dala.App should NOT be added to the Phoenix supervision tree
      refute content =~ "Dala.App"
    end

    @tag :integration
    test "generates Android boilerplate", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.liveview_generate("lv_test", tmp)
      assert File.exists?(Path.join(dir, "android/app/src/main/AndroidManifest.xml"))

      assert File.exists?(
               Path.join(dir, "android/app/src/main/java/com/example/lv_test/MainActivity.kt")
             )
    end

    @tag :integration
    test "generates iOS boilerplate", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.liveview_generate("lv_test", tmp)
      assert File.exists?(Path.join(dir, "ios/beam_main.m"))
      assert File.exists?(Path.join(dir, "ios/Info.plist"))
    end

    @tag :integration
    test ".gitignore excludes dala.exs", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.liveview_generate("lv_test", tmp)
      content = File.read!(Path.join(dir, ".gitignore"))
      assert content =~ "dala.exs"
    end

    @tag :integration
    test "generates android/gradlew as executable", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.liveview_generate("lv_test", tmp)
      {:ok, %{mode: mode}} = File.stat(Path.join(dir, "android/gradlew"))
      assert Bitwise.band(mode, 0o100) != 0
    end

    @tag :integration
    test "generates local dep paths when --local flag set", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.liveview_generate("lv_test", tmp, local: true)
      content = File.read!(Path.join(dir, "mix.exs"))
      assert content =~ ~s(path:)
    end

    # ── Notes starter app ─────────────────────────────────────────────────────

    @tag :integration
    test "default liveview starter is multi-screen and includes ML demo route", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.liveview_generate("lv_test", tmp)
      live = fn f -> Path.join(dir, "lib/lv_test_web/live/#{f}") end

      assert File.exists?(live.("home_live.ex"))
      assert File.exists?(live.("about_live.ex"))
      assert File.exists?(live.("ml_live.ex"))
      refute File.exists?(live.("notes_list_live.ex"))
      refute File.exists?(live.("note_editor_live.ex"))
      refute File.exists?(Path.join(dir, "lib/lv_test/note.ex"))
      refute File.exists?(Path.join(dir, "lib/lv_test/notes.ex"))
      refute File.exists?(Path.join(dir, "lib/lv_test/db.ex"))

      router = File.read!(Path.join(dir, "lib/lv_test_web/router.ex"))
      assert router =~ ~s(live "/", HomeLive)
      assert router =~ ~s(live "/about", AboutLive)
      assert router =~ ~s(live "/ml", MlLive)

      ml = File.read!(live.("ml_live.ex"))
      assert ml =~ "Dala.ML.Burn"
      assert ml =~ "smoke_test"
    end

    @tag :integration
    test "liveview --no-ml keeps multi-screen starter without ML route", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.liveview_generate("lv_test", tmp, ml: false)
      live = fn f -> Path.join(dir, "lib/lv_test_web/live/#{f}") end

      assert File.exists?(live.("home_live.ex"))
      assert File.exists?(live.("about_live.ex"))
      refute File.exists?(live.("ml_live.ex"))

      router = File.read!(Path.join(dir, "lib/lv_test_web/router.ex"))
      assert router =~ ~s(live "/", HomeLive)
      assert router =~ ~s(live "/about", AboutLive)
      refute router =~ "MlLive"

      dala_app = File.read!(Path.join(dir, "lib/lv_test/dala_app.ex"))
      refute dala_app =~ "Dala.ML.setup()"
    end

    @tag :integration
    test "liveview --simple-app generates only Đà Lạt home page", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.liveview_generate("lv_test", tmp, simple_app: true)
      live = fn f -> Path.join(dir, "lib/lv_test_web/live/#{f}") end

      assert File.exists?(live.("home_live.ex"))
      refute File.exists?(live.("about_live.ex"))
      refute File.exists?(live.("ml_live.ex"))
      refute File.exists?(live.("notes_list_live.ex"))
      refute File.exists?(Path.join(dir, "lib/lv_test/db.ex"))

      home = File.read!(live.("home_live.ex"))
      assert home =~ "Đà Lạt"

      router = File.read!(Path.join(dir, "lib/lv_test_web/router.ex"))
      assert router =~ ~s(live "/", HomeLive)
      refute router =~ "AboutLive"
      refute router =~ "MlLive"
      refute router =~ "NotesListLive"
    end

    @tag :integration
    test "config.exs has no ecto_repos", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.liveview_generate("lv_test", tmp)
      content = File.read!(Path.join(dir, "config/config.exs"))
      refute content =~ "ecto_repos"
      refute content =~ "LvTest.Repo"
    end

    @tag :integration
    test "dev.exs has no Repo database config", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.liveview_generate("lv_test", tmp)
      content = File.read!(Path.join(dir, "config/dev.exs"))
      refute content =~ "LvTest.Repo"
      refute content =~ "database:"
    end

    @tag :integration
    test "config ports use the bundle-id-derived liveview_port (host endpoint must match on-device dala_app.ex)",
         %{tmp: tmp} do
      # phx.new defaults dev=4000, test=4002, runtime PORT=4000 — but Dala's
      # dala_app.ex pins the on-device endpoint to the bundle-id-derived port
      # (see liveview_port/1), and two installed apps must not collide.
      # Pin all three files so the ports stay aligned.
      {:ok, dir} = ProjectGenerator.liveview_generate("lv_test", tmp)
      port = ProjectGenerator.liveview_port("com.example.lv_test")

      dev = File.read!(Path.join(dir, "config/dev.exs"))
      assert dev =~ "port: #{port}"

      refute dev =~ "port: 4000,",
             "config/dev.exs still has Phoenix's default 4000 — patch_config_ports regressed"

      test_cfg = File.read!(Path.join(dir, "config/test.exs"))
      assert test_cfg =~ "port: #{port + 2}"

      refute test_cfg =~ "port: 4002",
             "config/test.exs still has Phoenix's default 4002"

      runtime = File.read!(Path.join(dir, "config/runtime.exs"))

      assert runtime =~ ~s|System.get_env("PORT", "#{port}")| or
               runtime =~ "System.get_env(\"PORT\") || \"#{port}\""

      refute runtime =~ ~s("4000"), "config/runtime.exs PORT env-var fallback still 4000"
    end

    @tag :integration
    test "dala_app.ex starts the app without Ecto or migrations", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.liveview_generate("lv_test", tmp)
      content = File.read!(Path.join(dir, "lib/lv_test/dala_app.ex"))
      assert content =~ "ensure_all_started(:lv_test)"
      refute content =~ "ecto_sqlite3"
      refute content =~ "Ecto.Migrator"
      refute content =~ "DALA_BEAMS_DIR"
    end

    @tag :integration
    test "generated ios/build.sh omits SQLite NIF steps", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.liveview_generate("lv_test", tmp)
      content = File.read!(Path.join(dir, "ios/build.sh"))
      refute content =~ "exqlite"
      refute content =~ "sqlite3_nif"
      refute content =~ "ecto_sqlite3"
    end
  end

  describe "generate/3 with platform exclusion" do
    setup do
      tmp =
        Path.join(
          System.tmp_dir!(),
          "dala_new_platform_test_#{System.unique_integer([:positive])}"
        )

      File.mkdir_p!(tmp)
      on_exit(fn -> File.rm_rf!(tmp) end)
      {:ok, tmp: tmp}
    end

    test "default emits both android/ and ios/", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.generate("test_both", tmp)
      assert File.dir?(Path.join(dir, "android"))
      assert File.dir?(Path.join(dir, "ios"))
    end

    test "no_ios: true skips ios/ but keeps android/", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.generate("test_android", tmp, no_ios: true)
      assert File.dir?(Path.join(dir, "android"))
      refute File.dir?(Path.join(dir, "ios"))
    end

    test "no_android: true skips android/ but keeps ios/", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.generate("test_ios", tmp, no_android: true)
      refute File.dir?(Path.join(dir, "android"))
      assert File.dir?(Path.join(dir, "ios"))
    end

    test "common files (mix.exs, lib/) emit regardless of platform exclusion", %{tmp: tmp} do
      {:ok, dir} = ProjectGenerator.generate("test_ios2", tmp, no_android: true)
      assert File.exists?(Path.join(dir, "mix.exs"))
      assert File.exists?(Path.join(dir, "lib/test_ios2/app.ex"))
      assert File.exists?(Path.join(dir, "lib/test_ios2/home_screen.ex"))
    end
  end

  # ── failure paths ────────────────────────────────────────────────────────────

  describe "generate/3 failure paths" do
    setup do
      tmp = Path.join(System.tmp_dir!(), "dala_new_fail_#{System.unique_integer([:positive])}")
      File.mkdir_p!(tmp)
      on_exit(fn -> File.rm_rf!(tmp) end)
      {:ok, tmp: tmp}
    end

    test "cleans up the partial directory when template rendering raises", %{tmp: tmp} do
      import Mimic
      copy(EEx)

      expect(EEx, :eval_file, 1, fn _path, _assigns -> raise "simulated template boom" end)

      assert {:error, msg} = ProjectGenerator.generate("poison_app", tmp)
      assert msg =~ "simulated template boom"

      # The partial directory must have been removed so a retry works.
      refute File.dir?(Path.join(tmp, "poison_app"))
    end

    test "--local returns an error when the dala repo cannot be located", %{tmp: tmp} do
      prev = System.get_env("DALA_DIR")
      System.delete_env("DALA_DIR")

      try do
        # Run from a cwd with no ./dala or ../dala sibling. The Mix.raise from
        # resolve_local_path is caught by generate/3's rescue and converted to
        # an error tuple (with the directory cleaned up).
        deep = Path.join(tmp, "deep/nested/cwd")
        File.mkdir_p!(deep)
        prev_cwd = File.cwd!()
        File.cd!(deep)

        try do
          assert {:error, msg} = ProjectGenerator.generate("local_app", ".", local: true)
          assert msg =~ "Could not find local dala"
          refute File.dir?(Path.join(deep, "local_app"))
        after
          File.cd!(prev_cwd)
        end
      after
        if prev, do: System.put_env("DALA_DIR", prev), else: System.delete_env("DALA_DIR")
      end
    end

    test "--local resolves DALA_DIR env var into path deps", %{tmp: tmp} do
      fake_dala = Path.join(tmp, "my_dala")
      File.mkdir_p!(fake_dala)

      prev = System.get_env("DALA_DIR")
      System.put_env("DALA_DIR", fake_dala)

      try do
        {:ok, dir} = ProjectGenerator.generate("local_env_app", tmp, local: true)
        content = File.read!(Path.join(dir, "mix.exs"))
        assert content =~ "path:"
        assert content =~ fake_dala
        refute content =~ ~s("~> 0.20.0")
        refute content =~ ~s("~> 0.14.1")
      after
        if prev, do: System.put_env("DALA_DIR", prev), else: System.delete_env("DALA_DIR")
      end
    end

    test "--local falls back to a ./dala sibling when DALA_DIR is unset", %{tmp: tmp} do
      prev = System.get_env("DALA_DIR")
      System.delete_env("DALA_DIR")

      try do
        cwd = Path.join(tmp, "proj")
        File.mkdir_p!(Path.join(cwd, "dala"))
        File.mkdir_p!(Path.join(cwd, "dala_dev"))
        prev_cwd = File.cwd!()
        File.cd!(cwd)

        try do
          {:ok, dir} = ProjectGenerator.generate("sibling_app", ".", local: true)
          content = File.read!(Path.join(dir, "mix.exs"))
          # The ./dala sibling was resolved into an absolute path: dep.
          assert content =~ ~s(path: "#{Path.expand("./dala")}")
        after
          File.cd!(prev_cwd)
        end
      after
        if prev, do: System.put_env("DALA_DIR", prev), else: System.delete_env("DALA_DIR")
      end
    end
  end
end
