# Tasks

## 1. Confirm template 16 KB alignment coverage

- [x] 1.1 Reproduce/check the reported `libhello2.so` case against the current Android templates (inspect generated CMake/Gradle output and, when Android toolchain is available, verify ELF page alignment with `readelf -l` or `llvm-readelf -l`) and record whether the misalignment is already fixed by current templates or remains a template gap.
- [x] 1.2 Add or update generator/template tests that assert the generated Android JNI CMake config includes 16 KB `max-page-size` and `common-page-size` link options for the app shared library and 16 KB page-size linker settings for the Rust Android builds; verify the new test fails before the fix if a gap exists.

## 2. Harden Android template build configuration

- [x] 2.1 Update `priv/templates/dala.new/android/app/src/main/jni/CMakeLists.txt.eex` so the template-owned app JNI shared library and its Rust-built Android inputs are consistently configured for 16 KB ELF alignment across supported ABIs; verify the template renders the expected flags.
- [x] 2.2 If confirmation shows a packaging/toolchain configuration gap in template-owned Android files, apply the minimal `build.gradle.eex`/`gradle.properties.eex`/`build.gradle.eex` change needed for 16 KB-compatible packaging of template-owned libs and verify generator tests cover the new setting.

## 3. Document scope and verify

- [x] 3.1 Update generator-facing docs/comments as needed to state that template-owned app native libs are 16 KB-aligned but Erlang/OTP prebuilts (`DALA_ANDROID_OTP_RELEASE`) and third-party AAR native libraries are outside `dala_new` control; verify the wording matches the actual fix scope.
- [x] 3.2 Run focused tests for the touched generator/template behavior (at minimum the relevant `mix test` cases) and verify they pass.
