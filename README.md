<!--
SPDX-FileCopyrightText: 2024 Dala contributors <https://github.com/manhvu/dala/graphs/contributors>

SPDX-License-Identifier: MIT OR Apache-2.0
-->

# DalaNew

[![CI](https://github.com/manhvu/dala/actions/workflows/elixir.yml/badge.svg)](https://github.com/manhvu/dala/actions/workflows/elixir.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![License: Apache 2.0](https://img.shields.io/badge/License-Apache%202.0-blue.svg)](https://opensource.org/licenses/Apache-2.0)
[![Hex version badge](https://img.shields.io/hexpm/v/dala_new.svg)](https://hex.pm/packages/dala_new)
[![Hexdocs badge](https://img.shields.io/badge/docs-hexdocs-purple)](https://hexdocs.pm/dala_new)
[![Ask DeepWiki](https://deepwiki.com/badge.svg)](https://deepwiki.com/manhvu/dala)

Project generator for the [Dala](https://hexdocs.pm/dala) mobile framework. Installs `mix dala.new` to generate native SwiftUI/Compose apps or LiveView-wrapped mobile projects.

## Install

```bash
mix archive.install hex dala_new
```

## Usage

```bash
mix dala.new my_app
cd my_app
mix dala.install      # first-run setup (OTP runtime, icons, dala.exs)
mix dala.deploy --native
```

Generated projects target **dala 0.20.0** and **dala_dev 0.14.1** (or local
checkouts with `--local`). After upgrading Dala, rebuild native + BEAMs together:

```bash
mix dala.deploy --native
```

### Options

| Option | Description |
|---|---|
| `--ios` / `--android` | Generate one platform only (`--no-ios` / `--no-android` also work) |
| `--liveview` | Wrap a Phoenix LiveView app in a Dala WebView |
| `--no-install` | Skip `mix deps.get` |
| `--dest DIR` | Create project in `DIR` (default: `.`) |
| `--local` | Use local `path:` deps for `dala`/`dala_dev` (contributors only) |

`mix dala.install`, `mix dala.deploy`, and `mix dala.doctor` detect the
platforms present on disk and skip the rest.

### Local mode (`--local`)

For Dala framework contributors testing unpublished changes (not for app users).

```bash
# auto-detect ./dala and ./dala_dev (or ../dala ../dala_dev)
mix dala.new my_app --local

# or set paths explicitly
DALA_DIR=~/code/dala DALA_DEV_DIR=~/code/dala_dev mix dala.new my_app --local
```

`--local` emits `path:` deps and pre-fills `dala.exs` so `mix dala.install` can
skip path prompts.

## Generated layout

```text
my_app/
├── mix.exs
├── lib/my_app/{app.ex,home_screen.ex}
├── android/   (Gradle project, JNI bridge, Kotlin MainActivity)
└── ios/       (AppDelegate, beam_main.m, build.sh, Info.plist)
```

## Day-to-day

```bash
mix dala.deploy   # push changed BEAMs + restart
mix dala.watch    # auto-push on save
mix dala.connect  # IEx to running device node
```

## Contributing

```bash
mix archive.build
mix archive.install dala_new-*.ez --force   # install local archive
mix test
mix test --include integration              # runs real `mix phx.new` (~minute)
```

Templates live in `priv/templates/dala.new/` and are rendered by
`DalaNew.ProjectGenerator`. LiveView projects are scaffolded via `mix phx.new`
and patched by `DalaNew.LiveViewPatcher`.

## Docs & license

- Docs: [hexdocs.pm/dala](https://hexdocs.pm/dala) ([Getting Started](https://hexdocs.pm/dala/getting_started.html))
- License: MIT and Apache-2.0 (see [LICENSE](LICENSE), [LICENSE-APACHE](LICENSE-APACHE), [NOTICE](NOTICE))
