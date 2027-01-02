# SPDX-FileCopyrightText: 2024 Dala contributors <https://github.com/manhvu/dala/graphs/contributors>
#
# SPDX-License-Identifier: Apache-2.0

defmodule DalaNew.LiveViewPatcher do
  @moduledoc """
    Pure helpers for applying the Dala LiveView bridge patches to a freshly
    generated Phoenix project.

    These are duplicated from `DalaDev.Enable` (which lives in dala_dev, a separate
    package) to keep dala_new self-contained as a Mix archive with no runtime deps
    on dala_dev.

  ## What gets patched

  1. `assets/js/app.js` — `DalaHook` definition inserted after the last import,
     and `DalaHook` registered in the `LiveSocket` `hooks:` option.
  2. `lib/<app>_web/components/layouts/root.html.heex` — hidden
     `<div id="dala-bridge" phx-hook="DalaHook">` inserted after `<body>`.
  3. `lib/<app>/dala_screen.ex` — generated (the `Dala.Screen` that opens the WebView).
  4. `dala.exs` — `liveview_port: 4000` added.
  5. `mix.exs` — dala / dala_dev deps injected into the `deps/0` function.
  6. `lib/<app>/application.ex` — `Dala.App` child started in the supervision tree.
  """

  @dala_hook_js ~S"""
  // DalaHook — Dala LiveView bridge. Added by `mix dala.new --liveview`.
  //
  // WHY THIS EXISTS: The native WebView injects window.dala pointing at the NIF
  // bridge (postMessage on iOS, JavascriptInterface on Android). In LiveView
  // mode we want window.dala to route through the LiveView WebSocket instead so
  // handle_event/3 in your LiveView receives JS messages and push_event/3
  // delivers server messages back to JS.
  //
  // This hook replaces window.dala on mount. It requires a DOM element with
  // phx-hook="DalaHook" — see root.html.heex. Without that element this hook
  // never runs and messages silently use the native bridge instead.
  const DalaHook = {
    mounted() {
      window.dala = {
        // JS → LiveView: arrives as handle_event("dala_message", data, socket)
        send: (data) => this.pushEvent("dala_message", data),
        // LiveView → JS: push_event(socket, "dala_push", data) calls all handlers
        onMessage: (handler) => this.handleEvent("dala_push", handler),
        // No-op in LiveView mode. The native bridge calls this to deliver
        // webview_post_message results, but in LiveView mode server messages
        // arrive via handleEvent("dala_push") instead.
        _dispatch: () => {}
      }
    }
  }
  """

  @dala_bridge_element ~s(<div id="dala-bridge" phx-hook="DalaHook" style="display:none"></div>)

  # ── Public API ────────────────────────────────────────────────────────────────

  @doc "Returns the hidden bridge element string (for test assertions)."
  def dala_bridge_element, do: @dala_bridge_element

  @doc """
  Injects the DalaHook definition and registration into the given `app.js` content.

  Idempotent: returns unchanged content if DalaHook is already present.
  """
  def inject_dala_hook(content) do
    if String.contains?(content, "DalaHook") do
      content
    else
      content
      |> insert_dala_hook_definition()
      |> register_hook_in_live_socket()
    end
  end

  @doc """
  Injects the hidden bridge `<div>` immediately after the opening `<body>` tag.

  Idempotent: returns unchanged content if dala-bridge is already present.
  """
  def inject_dala_bridge_element(content) do
    if String.contains?(content, "dala-bridge") do
      content
    else
      Regex.replace(
        ~r/<body([^>]*)>/,
        content,
        "<body\\1>\n    #{@dala_bridge_element}",
        global: false
      )
    end
  end

  @doc """
  Injects dala / dala_dev dependencies into the `deps/0` function in `mix.exs` content.

  `dala_dep` and `dala_dev_dep` are the dependency tuple strings (already formatted).
  Idempotent: no-op if `:dala` is already present.
  """
  def inject_deps(content, dala_dep, dala_dev_dep) do
    if String.contains?(content, ":dala,") or String.contains?(content, ":dala ") do
      content
    else
      # Insert before the closing bracket of the deps list
      String.replace(
        content,
        ~r/(defp deps do\s*\[)/,
        "\\1\n      #{dala_dep},\n      #{dala_dev_dep},",
        global: false
      )
    end
  end

  @doc """
  Generates the DalaScreen source file content for the given module name.

  `port` is the app's derived LiveView port (see `DalaNew.ProjectGenerator.liveview_port/1`).
  """
  def dala_screen_content(module_name, port \\ 4200) do
    """
    defmodule #{module_name}.DalaScreen do
      @moduledoc ~S'''
      Dala.Screen that wraps the Phoenix LiveView app in a native WebView.

      This screen is started automatically alongside the Phoenix endpoint.
      You can push events from your LiveViews to JS with:

          push_event(socket, "dala_push", %{type: "my_event", data: ...})

      And receive JS events in your LiveViews with:

          def handle_event("dala_message", data, socket) do
            ...
          end
      '''
      use Dala.Spark.Dsl

      dala do
        screen name: :dala_screen do
          webview "http://127.0.0.1:#{port}/", show_url: false
        end
      end
    end
    """
  end

  @doc """
  Generates dala.exs config content for a LiveView project.

  `port` is the app's derived LiveView port (see `DalaNew.ProjectGenerator.liveview_port/1`).
  `bundle_id` is the generated app bundle identifier used by dala_dev tooling.
  """
  def dala_exs_content(
        dala_exs_dala_dir,
        dala_exs_elixir_lib,
        port \\ 4200,
        bundle_id \\ "com.example.app"
      ) do
    secret_key_base = generate_secret_key_base()
    signing_salt = generate_signing_salt()

    """
    # dala.exs — Dala build environment configuration.
    # Set these paths for your machine. Not committed to version control.
    # (Add dala.exs to .gitignore if you share this project.)
    #
    # OTP runtimes for Android and iOS are downloaded automatically by `mix dala.install`.

    import Config

    config :dala_dev,
      # Path to the dala library repo (native source files for iOS/Android builds).
      dala_dir: #{dala_exs_dala_dir},

      # Optional — dala_dev auto-detects the Elixir lib dir from the running
      # installation when this is absent or stale. Uncomment to pin an explicit
      # path (e.g. ~/.local/share/mise/installs/elixir/1.19.5-otp-28/lib).
      elixir_lib: #{dala_exs_elixir_lib},

      # Bundle identifier used by dala_dev tooling (for example mix dala.battery_bench).
      bundle_id: "#{bundle_id}"

    config :dala,
      # Derived from the bundle id at generation time so installed apps don't collide.
      liveview_port: #{port},

      # Endpoint secrets for the on-device Phoenix endpoint. dala.exs is
      # gitignored — keep it that way so these never reach version control.
      secret_key_base: "#{secret_key_base}",
      signing_salt: "#{signing_salt}"
    """
  end

  defp generate_secret_key_base do
    :crypto.strong_rand_bytes(48) |> Base.encode64(padding: false)
  end

  defp generate_signing_salt do
    :crypto.strong_rand_bytes(8) |> Base.encode64(padding: false)
  end

  @doc """
  Generates the `dala_app.ex` entry point for a LiveView project.

  This module is called from the Erlang bootstrap (`src/app_name.erl`) instead
  of a native `Dala.App` module. It starts the Phoenix OTP application (which
  boots the endpoint) and then starts `DalaScreen` to open the WebView.

  Unlike native Dala apps, this does NOT `use Dala.App` — Phoenix owns the
  supervision tree. Dala is wired in at the BEAM entry level only.

  `secret_key_base` and `signing_salt` are read from `Application.get_env` at
  runtime because Mix config files (`config/*.exs`) are not loaded on-device —
  the generator writes them into `dala.exs` (gitignored) so the secret is never
  committed to the app repo. `port` is the app's derived LiveView port (see
  `DalaNew.ProjectGenerator.liveview_port/1`) so two installed apps don't collide.
  """
  def dala_live_app_content(module_name, app_name, port \\ 4200, ml_enabled \\ false) do
    """
    defmodule #{module_name}.DalaApp do
      @moduledoc ~S'''
      BEAM entry point for the LiveView Dala app.

      Called from `src/#{app_name}.erl` by the iOS/Android native launcher.
      Starts the Phoenix OTP application (which boots the endpoint and all
      supervision trees), then opens the DalaScreen WebView pointing at
      http://127.0.0.1:<liveview_port>/ (port set in dala.exs).

      This module is the LiveView equivalent of `Dala.App`. It does not use
      `use Dala.App` because Phoenix owns the supervision tree. Dala is added
      only as a WebView wrapper around the running Phoenix endpoint.
      '''
      use Dala.App

      def start do
        Dala.Platform.NativeLogger.install()
    #{if ml_enabled, do: "\n        _ = Dala.ML.setup()\n", else: ""}

        # On-device, Mix config files are not loaded — set Phoenix endpoint
        # config explicitly before starting applications so the endpoint knows
        # its port, adapter, and secret key base. Watchers and code reload
        # are omitted (no dev tools on-device).
        #
        # The port is derived from the bundle id at generation time (see
        # dala.exs liveview_port) so installed apps don't collide.
        liveview_port = Application.get_env(:dala, :liveview_port, #{port})
        Application.put_env(:dala, :liveview_port, liveview_port)

        # secret_key_base / signing_salt live in dala.exs (gitignored) so the
        # secret is never committed to the app repo.
        secret_key_base = Application.get_env(:dala, :secret_key_base)
        signing_salt = Application.get_env(:dala, :signing_salt)

        Application.put_env(:#{app_name}, #{module_name}Web.Endpoint,
          adapter: Bandit.PhoenixAdapter,
          http: [ip: {127, 0, 0, 1}, port: liveview_port],
          check_origin: false,
          debug_errors: true,
          server: true,
          secret_key_base: secret_key_base,
          pubsub_server: #{module_name}.PubSub,
          live_view: [signing_salt: signing_salt]
        )

        # Start the Phoenix application and all its children.
        # This boots the CubDB store, endpoint, pubsub, telemetry, etc.
        {:ok, _} = Application.ensure_all_started(:#{app_name})

        # ComponentRegistry is normally started by Dala.App but we bypass that.
        # Start it standalone so Dala.Screen.start_root can render components.
        {:ok, _} = Dala.Ui.NativeView.Registry.start_link()

        # Start the DalaScreen WebView pointing at the local Phoenix endpoint.
        # The WebView loads http://127.0.0.1:<liveview_port>/ (see dala.exs).
        {:ok, _pid} = Dala.Screen.start_root(#{module_name}.DalaScreen)

        # Start Erlang distribution so `mix dala.connect` can attach.
        cookie = Dala.Dist.cookie_from_env("#{app_name}_DIST_COOKIE", "#{app_name}")
        Dala.Dist.ensure_started(node: :"#{app_name}_android@127.0.0.1", cookie: cookie)
      end
    end
    """
  end

  @doc """
  Generates `lib/<app>_web/live/page_live.ex` — a minimal starter LiveView
  that replaces the default PageController route.
  """
  def page_live_content(module_name, app_name) do
    """
    defmodule #{module_name}Web.PageLive do
      use #{module_name}Web, :live_view

      def mount(_params, _session, socket) do
        {:ok, assign(socket, :pong, false)}
      end

      def render(assigns) do
        ~H\"\"\"
        <div class="p-8">
          <h1 class="text-2xl font-bold text-zinc-900">#{module_name} on Dala</h1>
          <p class="mt-4 text-zinc-600">
            LiveView is running on-device! Edit
            <code class="text-sm bg-zinc-100 px-1 rounded">lib/#{app_name}_web/live/page_live.ex</code>
            to get started.
          </p>
          <button
            phx-click="ping"
            class="mt-6 px-4 py-2 bg-indigo-600 text-white rounded-lg text-sm font-medium hover:bg-indigo-700"
          >
            Ping
          </button>
          <p :if={@pong} class="mt-4 text-green-600 font-semibold">Pong!</p>
        </div>
        \"\"\"
      end

      def handle_event("ping", _params, socket) do
        {:noreply, assign(socket, :pong, true)}
      end
    end
    """
  end

  @doc "Generates `lib/<app>/db.ex` — the CubDB store wrapper."
  def db_content(module_name, app_name) do
    """
    defmodule #{module_name}.DB do
      @moduledoc "CubDB-backed persistence for #{app_name}."

      def start_link(opts \\\\ []) do
        data_dir = Keyword.get(opts, :data_dir, default_data_dir())
        File.mkdir_p!(data_dir)
        name = Keyword.get(opts, :name, __MODULE__)

        CubDB.start_link(
          data_dir: data_dir,
          name: name,
          auto_file_sync: true,
          auto_compact: true
        )
      end

      def default_data_dir do
        base =
          System.get_env("DALA_DATA_DIR") ||
            Path.join(File.cwd!(), "priv/data")

        Path.join(base, "cubdb")
      end
    end
    """
  end

  @doc "Generates `lib/<app>/note.ex` — the plain Note struct."
  def note_content(module_name) do
    """
    defmodule #{module_name}.Note do
      @moduledoc "A note persisted in CubDB."

      defstruct [:id, title: "", body: "", inserted_at: nil, updated_at: nil]
    end
    """
  end

  @doc "Generates `lib/<app>/notes.ex` — the Notes context backed by CubDB."
  def notes_content(module_name, _app_name) do
    """
    defmodule #{module_name}.Notes do
      @moduledoc "Notes CRUD backed by CubDB."

      alias #{module_name}.{DB, Note}

      @counter_key :next_note_id
      @seeded_key :notes_seeded

      @seeds [
        %{title: "Welcome to Dala", body: "LiveView is running on-device inside a WKWebView. The full Phoenix stack — Bandit, Plug, LiveView WebSocket — runs entirely on the device.\\n\\nTry editing this note!"},
        %{title: "How it works", body: "The app boots the BEAM, starts the Phoenix endpoint on 127.0.0.1 (port set in dala.exs), then loads it in a native WebView.\\n\\nLiveView handles all UI updates over a WebSocket — no page reloads needed."},
        %{title: "Things to try", body: "• Create a new note with the + button\\n• Edit any note — changes persist in CubDB\\n• Delete notes by tapping the × button\\n• Check out the About tab"},
      ]

      def list do
        notes = load_all()

        if notes == [] and CubDB.get(DB, @seeded_key) != true do
          seed()
        else
          notes
        end
      end

      def get(id) do
        case parse_id(id) do
          nil -> nil
          id -> CubDB.get(DB, {:notes, id})
        end
      end

      def create do
        now = DateTime.utc_now()
        note = %Note{title: "", body: "", inserted_at: now, updated_at: now}
        get(insert_note(note))
      end

      def update(id, attrs) do
        case get(id) do
          nil ->
            nil

          note ->
            now = DateTime.utc_now()
            title = Map.get(attrs, :title, Map.get(attrs, "title", note.title))
            body = Map.get(attrs, :body, Map.get(attrs, "body", note.body))
            updated = %{note | title: title, body: body, updated_at: now}
            :ok = CubDB.put(DB, {:notes, note.id}, updated)
            updated
        end
      end

      def delete(id) do
        case parse_id(id) do
          nil -> :ok
          id -> CubDB.delete(DB, {:notes, id})
        end
      end

      defp load_all do
        DB
        |> CubDB.select(min_key: {:notes, 0}, max_key: {:notes, nil})
        |> Enum.map(fn {_key, note} -> note end)
        |> Enum.sort_by(&DateTime.to_unix(&1.updated_at, :microsecond), :desc)
      end

      defp seed do
        now = DateTime.utc_now()

        @seeds
        |> Enum.with_index()
        |> Enum.each(fn {attrs, i} ->
          ts = DateTime.add(now, -i * 3600, :second)
          note = %Note{title: attrs.title, body: attrs.body, inserted_at: ts, updated_at: ts}
          insert_note(note)
        end)

        :ok = CubDB.put(DB, @seeded_key, true)
        load_all()
      end

      defp insert_note(note) do
        CubDB.transaction(DB, fn tx ->
          id = (CubDB.Tx.get(tx, @counter_key) || 0) + 1

          tx =
            tx
            |> CubDB.Tx.put(@counter_key, id)
            |> CubDB.Tx.put({:notes, id}, %{note | id: id})

          {:commit, tx, id}
        end)
      end

      defp parse_id(id) when is_integer(id) and id > 0, do: id

      defp parse_id(id) when is_binary(id) do
        case Integer.parse(id) do
          {n, ""} when n > 0 -> n
          _ -> nil
        end
      end

      defp parse_id(_), do: nil
    end
    """
  end

  @doc "Generates `lib/<app>_web/live/notes_list_live.ex`."
  def notes_list_live_content(module_name, _app_name) do
    """
    defmodule #{module_name}Web.NotesListLive do
      use #{module_name}Web, :live_view

      alias #{module_name}.Notes

      def mount(_params, _session, socket) do
        {:ok, assign(socket, notes: Notes.list(), page_title: "Notes")}
      end

      def render(assigns) do
        ~H\"\"\"
        <div class="px-4 pt-4">
          <div class="flex items-center justify-between mb-4">
            <h1 class="text-2xl font-bold text-gray-900">Notes</h1>
            <button
              phx-click="new_note"
              class="w-10 h-10 flex items-center justify-center bg-indigo-600 text-white rounded-full shadow-md text-2xl leading-none"
              aria-label="New note"
            >
              +
            </button>
          </div>

          <ul :if={@notes != []} class="space-y-2">
            <li :for={note <- @notes}>
              <div class="flex items-stretch bg-white rounded-xl shadow-sm border border-gray-100 overflow-hidden">
                <button
                  phx-click="open"
                  phx-value-id={note.id}
                  class="flex-1 text-left px-4 py-3 min-h-[72px]"
                >
                  <p class="font-semibold text-gray-900 leading-tight truncate">
                    {if note.title == "", do: "Untitled", else: note.title}
                  </p>
                  <p class="text-sm text-gray-500 mt-0.5 line-clamp-2">
                    {if note.body == "", do: "No content", else: note.body}
                  </p>
                  <p class="text-xs text-gray-400 mt-1">{format_time(note.updated_at)}</p>
                </button>
                <button
                  phx-click="delete"
                  phx-value-id={note.id}
                  data-confirm="Delete this note?"
                  class="px-4 text-gray-300 hover:text-red-400 border-l border-gray-100 text-xl"
                  aria-label="Delete"
                >
                  ×
                </button>
              </div>
            </li>
          </ul>

          <div :if={@notes == []} class="flex flex-col items-center justify-center mt-24 text-center">
            <p class="text-5xl mb-4">📝</p>
            <p class="text-gray-500 text-lg font-medium">No notes yet</p>
            <p class="text-gray-400 text-sm mt-1">Tap + to create your first note</p>
          </div>
        </div>
        \"\"\"
      end

      def handle_event("new_note", _params, socket) do
        note = Notes.create()
        {:noreply, push_navigate(socket, to: "/notes/\#{note.id}")}
      end

      def handle_event("open", %{"id" => id}, socket) do
        {:noreply, push_navigate(socket, to: "/notes/\#{id}")}
      end

      def handle_event("delete", %{"id" => id}, socket) do
        Notes.delete(id)
        {:noreply, assign(socket, notes: Notes.list())}
      end

      defp format_time(dt) do
        now = DateTime.utc_now()
        diff = DateTime.diff(now, dt, :second)

        cond do
          diff < 60 -> "Just now"
          diff < 3600 -> "\#{div(diff, 60)}m ago"
          diff < 86_400 -> "\#{div(diff, 3600)}h ago"
          true -> Calendar.strftime(dt, "%b %-d")
        end
      end
    end
    """
  end

  @doc "Generates `lib/<app>_web/live/note_editor_live.ex`."
  def note_editor_live_content(module_name, _app_name) do
    """
    defmodule #{module_name}Web.NoteEditorLive do
      use #{module_name}Web, :live_view

      alias #{module_name}.Notes

      def mount(%{"id" => id}, _session, socket) do
        case Notes.get(id) do
          nil ->
            {:ok, push_navigate(socket, to: "/")}

          note ->
            {:ok,
             assign(socket,
               note: note,
               word_count: count_words(note.body),
               saved: true,
               page_title: if(note.title == "", do: "New Note", else: note.title)
             )}
        end
      end

      def render(assigns) do
        ~H\"\"\"
        <div class="flex flex-col h-screen bg-white">
          <div class="flex items-center px-4 pt-4 pb-2 border-b border-gray-100">
            <a
              href="/"
              class="flex items-center text-indigo-600 text-sm font-medium mr-4 min-w-[44px] min-h-[44px] -ml-2 px-2 justify-center"
            >
              <svg xmlns="http://www.w3.org/2000/svg" class="h-5 w-5 mr-1" fill="none" viewBox="0 0 24 24" stroke="currentColor" stroke-width="2">
                <path stroke-linecap="round" stroke-linejoin="round" d="M15.75 19.5 8.25 12l7.5-7.5" />
              </svg>
              Notes
            </a>
            <span class="ml-auto text-xs text-gray-400">
              {if @saved, do: "Saved", else: "Saving…"}
            </span>
          </div>

          <form phx-change="update_note" class="flex-1 flex flex-col overflow-hidden">
            <input
              type="text"
              name="title"
              value={@note.title}
              placeholder="Title"
              class="w-full px-4 pt-4 pb-2 text-2xl font-bold text-gray-900 placeholder-gray-300 border-none outline-none bg-white"
            />

            <textarea
              name="body"
              placeholder="Start writing…"
              class="flex-1 w-full px-4 py-2 text-base text-gray-800 placeholder-gray-300 border-none outline-none resize-none bg-white leading-relaxed"
            >{@note.body}</textarea>
          </form>

          <div class="px-4 py-3 border-t border-gray-100 flex items-center justify-between mb-16">
            <span class="text-xs text-gray-400">
              {@word_count} {if @word_count == 1, do: "word", else: "words"}
            </span>
            <span class="text-xs text-gray-400">
              {String.length(@note.body)} chars
            </span>
          </div>
        </div>
        \"\"\"
      end

      def handle_event("update_note", %{"title" => title, "body" => body}, socket) do
        note = Notes.update(socket.assigns.note.id, %{title: title, body: body})
        {:noreply, assign(socket,
          note: note,
          word_count: count_words(body),
          saved: true,
          page_title: if(title == "", do: "New Note", else: title)
        )}
      end

      defp count_words(""), do: 0
      defp count_words(text) do
        text |> String.split(~r/\\s+/, trim: true) |> length()
      end
    end
    """
  end

  @doc "Generates `lib/<app>_web/live/about_live.ex`."
  def about_live_content(module_name, _app_name) do
    """
    defmodule #{module_name}Web.AboutLive do
      use #{module_name}Web, :live_view

      def mount(_params, _session, socket) do
        {:ok,
         assign(socket,
           page_title: "About",
           name: "Anonymous",
           editing_name: false,
           name_draft: "Anonymous",
           blurb: "Write something about yourself here.",
           blurb_word_count: 5
         )}
      end

      def render(assigns) do
        ~H\"\"\"
        <div class="px-4 pt-6 max-w-lg mx-auto">
          <div class="bg-white rounded-2xl shadow-sm border border-gray-100 p-6 mb-4">
            <div class="flex items-center gap-4 mb-4">
              <div class="w-16 h-16 rounded-full bg-indigo-100 flex items-center justify-center text-2xl font-bold text-indigo-600">
                {String.first(@name) |> String.upcase()}
              </div>
              <div class="flex-1 min-w-0">
                <%= if @editing_name do %>
                  <form phx-submit="save_name" class="flex gap-2">
                    <input
                      type="text"
                      name="name"
                      value={@name_draft}
                      phx-change="draft_name"
                      autofocus
                      maxlength="40"
                      class="flex-1 border border-indigo-300 rounded-lg px-3 py-1.5 text-lg font-semibold text-gray-900 outline-none focus:ring-2 focus:ring-indigo-500"
                    />
                    <button
                      type="submit"
                      class="px-3 py-1.5 bg-indigo-600 text-white rounded-lg text-sm font-medium"
                    >
                      Save
                    </button>
                  </form>
                <% else %>
                  <div class="flex items-center gap-2">
                    <p class="text-xl font-bold text-gray-900 truncate">{@name}</p>
                    <button
                      phx-click="edit_name"
                      class="text-gray-400 hover:text-indigo-500 p-1"
                      aria-label="Edit name"
                    >
                      <svg xmlns="http://www.w3.org/2000/svg" class="h-4 w-4" fill="none" viewBox="0 0 24 24" stroke="currentColor" stroke-width="2">
                        <path stroke-linecap="round" stroke-linejoin="round" d="m16.862 4.487 1.687-1.688a1.875 1.875 0 1 1 2.652 2.652L6.832 19.82a4.5 4.5 0 0 1-1.897 1.13l-2.685.8.8-2.685a4.5 4.5 0 0 1 1.13-1.897L16.863 4.487Zm0 0L19.5 7.125" />
                      </svg>
                    </button>
                  </div>
                  <p class="text-sm text-gray-400">Tap the pencil to edit</p>
                <% end %>
              </div>
            </div>
          </div>

          <div class="bg-white rounded-2xl shadow-sm border border-gray-100 p-5 mb-4">
            <div class="flex items-center justify-between mb-3">
              <h2 class="text-sm font-semibold text-gray-500 uppercase tracking-wide">About me</h2>
              <span class="text-xs text-gray-400">
                {@blurb_word_count} {if @blurb_word_count == 1, do: "word", else: "words"}
              </span>
            </div>
            <textarea
              name="blurb"
              phx-change="update_blurb"
              phx-debounce="200"
              placeholder="Write something about yourself…"
              rows="5"
              class="w-full text-base text-gray-700 placeholder-gray-300 border-none outline-none resize-none leading-relaxed"
            >{@blurb}</textarea>
          </div>

          <div class="bg-white rounded-2xl shadow-sm border border-gray-100 p-5">
            <h2 class="text-sm font-semibold text-gray-500 uppercase tracking-wide mb-3">App info</h2>
            <dl class="space-y-2 text-sm">
              <div class="flex justify-between">
                <dt class="text-gray-500">Framework</dt>
                <dd class="font-medium text-gray-800">Phoenix LiveView</dd>
              </div>
              <div class="flex justify-between">
                <dt class="text-gray-500">Runtime</dt>
                <dd class="font-medium text-gray-800">BEAM on device</dd>
              </div>
              <div class="flex justify-between">
                <dt class="text-gray-500">Transport</dt>
                <dd class="font-medium text-gray-800">WebSocket</dd>
              </div>
              <div class="flex justify-between">
                <dt class="text-gray-500">OTP</dt>
                <dd class="font-medium text-gray-800">{:erlang.system_info(:otp_release)}</dd>
              </div>
              <div class="flex justify-between">
                <dt class="text-gray-500">Elixir</dt>
                <dd class="font-medium text-gray-800">{System.version()}</dd>
              </div>
              <div class="flex justify-between">
                <dt class="text-gray-500">Notes stored</dt>
                <dd class="font-medium text-gray-800">{#{module_name}.Notes.list() |> length()}</dd>
              </div>
            </dl>
          </div>
        </div>
        \"\"\"
      end

      def handle_event("edit_name", _params, socket) do
        {:noreply, assign(socket, editing_name: true, name_draft: socket.assigns.name)}
      end

      def handle_event("draft_name", %{"name" => name}, socket) do
        {:noreply, assign(socket, name_draft: name)}
      end

      def handle_event("save_name", %{"name" => name}, socket) do
        name = if String.trim(name) == "", do: "Anonymous", else: String.trim(name)
        {:noreply, assign(socket, name: name, editing_name: false)}
      end

      def handle_event("update_blurb", %{"blurb" => blurb}, socket) do
        count = blurb |> String.split(~r/\\s+/, trim: true) |> length()
        {:noreply, assign(socket, blurb: blurb, blurb_word_count: count)}
      end
    end
    """
  end

  @doc """
  Generates the LiveView-specific `ios/build.sh` content.

  Key differences from the native build.sh:
  - Uses the shared `DalaNew.IosBuildSteps.native_compile_and_link/1` section so
    protocol v4 (`DalaBinaryProtocol.m`), Swift sources, Rust staticlib, and
    iOS 17 simulator target match the native template
  - Copies ALL compiled deps (Phoenix, Plug, Bandit, etc.) with a glob loop
  - Ships crypto and ssl shims aligned with dala_dev 0.14.1 (iOS OTP has no
    OpenSSL); copies runtime_tools/asn1/public_key from the host OTP
  - Builds and deploys JS/CSS assets to BEAMS_DIR/priv/static/ so Plug.Static
    can serve them (code:priv_dir(:app) resolves relative to the flat BEAMS_DIR)
  - No native data-layer NIFs are required (CubDB is pure Elixir)
  """
  def liveview_build_sh_content(module_name, app_name) do
    display_name = module_name

    """
    #!/bin/bash
    # ios/build.sh — Build and deploy #{display_name} to iOS (simulator or device, LiveView mode).
    # Reads paths from environment (set by `mix dala.deploy --native` via dala.exs,
    # or export them manually before running this script directly).
    #
    # Required env vars (set in dala.exs or export manually):
    #   DALA_DIR          — path to dala library repo
    #   DALA_ELIXIR_LIB   — path to Elixir lib dir
    #   DALA_IOS_OTP_ROOT — iOS OTP runtime root (simulator default; device may use DALA_IOS_DEVICE_OTP_ROOT)
    # Optional:
    #   DALA_BUILD_ENV    — ios-simulator (default) or ios-device
    #   DALA_IOS_SIM_ARCH — auto (default), arm64, or x86_64 (simulator only)
    set -e
    cd "$(dirname "$0")/.."     # project root (contains mix.exs)

    # ── Paths ─────────────────────────────────────────────────────────────
    DALA_DIR="${DALA_DIR:?DALA_DIR not set — configure dala.exs}"
    ELIXIR_LIB="${DALA_ELIXIR_LIB:?DALA_ELIXIR_LIB not set — configure dala.exs}"
    OTP_ROOT="${DALA_IOS_OTP_ROOT:-${DALA_IOS_DEVICE_OTP_ROOT:-}}"
    if [ -z "$OTP_ROOT" ]; then
        echo "ERROR: DALA_IOS_OTP_ROOT (or DALA_IOS_DEVICE_OTP_ROOT for device builds) not set — run mix dala.install to download OTP" >&2
        exit 1
    fi

    # Auto-detect ERTS version from the OTP runtime root.
    ERTS_VSN=$(ls "$OTP_ROOT" | grep '^erts-' | sort -V | tail -1)
    if [ -z "$ERTS_VSN" ]; then
        echo "ERROR: No erts-* directory found in $OTP_ROOT"
        echo "       Have you built OTP for iOS?"
        exit 1
    fi

    BEAMS_DIR="$OTP_ROOT/#{app_name}"
    #{DalaNew.IosBuildSteps.target_resolution()}

    LIBS="
      $OTP_ROOT/$ERTS_VSN/lib/libbeam.a
      $OTP_ROOT/$ERTS_VSN/lib/internal/liberts_internal_r.a
      $OTP_ROOT/$ERTS_VSN/lib/internal/libethread.a
      $OTP_ROOT/$ERTS_VSN/lib/libzstd.a
      $OTP_ROOT/$ERTS_VSN/lib/libepcre.a
      $OTP_ROOT/$ERTS_VSN/lib/libryu.a
      $OTP_ROOT/$ERTS_VSN/lib/asn1rt_nif.a
    "

    # ── Find booted simulator (simulator builds only) ──────────────────────────────
    SIM_ID=""
    if [ "$DALA_BUILD_ENV_RESOLVED" = "ios-simulator" ]; then
        if [ -n "${1:-}" ]; then
            SIM_ID="$1"
        else
            SIM_ID=$(xcrun simctl list devices booted -j \\
                | python3 -c "
    import json,sys
    d=json.load(sys.stdin)
    for sims in d['devices'].values():
        for s in sims:
            if s.get('state') == 'Booted':
                print(s['udid'])
                exit()
    " 2>/dev/null || true)
        fi

        if [ -z "$SIM_ID" ]; then
            echo "ERROR: No booted simulator found. Boot one in Simulator.app or pass UDID as argument."
            exit 1
        fi
        echo "=== Target simulator: $SIM_ID ==="
    else
        echo "=== Target iOS device build (arm64) ==="
    fi

    # ── Compile Erlang/Elixir ──────────────────────────────────────────────────────
    echo "=== Compiling Erlang/Elixir ==="
    mix compile

    echo "=== Copying BEAM files to $BEAMS_DIR ==="
    mkdir -p "$BEAMS_DIR"
    # Copy .beam and .app files for ALL compiled deps + the app itself.
    # .app files are required by application:ensure_all_started to resolve OTP metadata.
    # The glob loop handles Phoenix, Plug, Bandit, phoenix_live_view, etc. automatically.
    for lib_dir in _build/dev/lib/*/ebin; do
        cp "$lib_dir"/* "$BEAMS_DIR/" 2>/dev/null || true
    done

    echo "=== Copying Elixir stdlib ==="
    mkdir -p "$OTP_ROOT/lib/elixir/ebin"
    mkdir -p "$OTP_ROOT/lib/logger/ebin"
    cp "$ELIXIR_LIB/elixir/ebin/"*.beam  "$OTP_ROOT/lib/elixir/ebin/"
    cp "$ELIXIR_LIB/elixir/ebin/elixir.app" "$OTP_ROOT/lib/elixir/ebin/"
    cp "$ELIXIR_LIB/logger/ebin/"*.beam  "$OTP_ROOT/lib/logger/ebin/"
    cp "$ELIXIR_LIB/logger/ebin/logger.app" "$OTP_ROOT/lib/logger/ebin/"

    # EEx is used by Phoenix templates — copy into BEAMS_DIR so code:where_is_file("eex.app")
    # resolves correctly alongside other Elixir stdlib beams.
    cp "$ELIXIR_LIB/eex/ebin/"*.beam  "$BEAMS_DIR/"
    cp "$ELIXIR_LIB/eex/ebin/eex.app" "$BEAMS_DIR/"

    # Phoenix and its deps require several OTP standard libraries beyond what
    # the Dala iOS OTP tarball bundles. Copy them from the host OTP installation.
    # - runtime_tools: listed in Phoenix apps' extra_applications
    # - asn1: required by public_key (asn1rt_nif is already statically linked)
    # - public_key: required by Phoenix for cookie/cert infrastructure
    copy_otp_lib() {
        local APP="$1"
        local SRC
        SRC=$(elixir -e "IO.puts(:code.lib_dir(:${APP}))" 2>/dev/null)
        if [ -n "$SRC" ] && [ -d "$SRC/ebin" ]; then
            local VSN
            VSN=$(basename "$SRC")
            mkdir -p "$OTP_ROOT/lib/$VSN/ebin"
            cp "$SRC/ebin/"*.beam "$OTP_ROOT/lib/$VSN/ebin/"
            cp "$SRC/ebin/${APP}.app" "$OTP_ROOT/lib/$VSN/ebin/"
            echo "  + $VSN"
        else
            echo "  ! $APP not found on host — skipping"
        fi
    }
    echo "=== Copying OTP standard libraries (Phoenix deps) ==="
    copy_otp_lib runtime_tools
    copy_otp_lib asn1
    copy_otp_lib public_key

    echo "=== Installing crypto shim (iOS OTP has no OpenSSL) ==="
    # phoenix and plug_crypto list :crypto as a required OTP application.
    # The iOS OTP build does not include crypto (no OpenSSL NIF).
    # This shim satisfies application:ensure_started(:crypto) so the app boots.
    # For HTTP-only Phoenix at loopback, crypto is never actually called for TLS.
    # pbkdf2_hmac/5 is needed by plug_crypto KeyGenerator (session key derivation).
    # exor/2 is needed by Plug.CSRFProtection (token masking).
    # Both are implemented in pure Erlang using erlang:md5/1 (a built-in BIF).
    CRYPTO_TMP=$(mktemp -d)
    cat > "$CRYPTO_TMP/crypto.erl" << 'ERLEOF'
    -module(crypto).
    -behaviour(application).
    -export([start/2, stop/1, strong_rand_bytes/1, rand_bytes/1,
             hash/2, mac/4, mac/3, supports/1, exor/2,
             generate_key/2, compute_key/4, sign/4, verify/5,
             pbkdf2_hmac/5]).
    start(_Type, _Args) -> {ok, self()}.
    stop(_State) -> ok.
    strong_rand_bytes(N) -> rand:bytes(N).
    rand_bytes(N) -> rand:bytes(N).
    hash(_Type, Data) -> erlang:md5(iolist_to_binary(Data)).
    supports(_Type) -> [].
    generate_key(_Alg, _Params) -> {<<>>, <<>>}.
    compute_key(_Alg, _OtherKey, _MyKey, _Params) -> <<>>.
    sign(_Alg, _DigestType, _Msg, _Key) -> <<>>.
    verify(_Alg, _DigestType, _Msg, _Signature, _Key) -> true.
    %% crypto:exor/2 — used by Plug.CSRFProtection to mask tokens.
    exor(A, B) -> xor_bytes(iolist_to_binary(A), iolist_to_binary(B)).
    %% Pure-Erlang HMAC-MD5 shim. DigestType ignored (local dev only).
    mac(hmac, _HashAlg, Key, Data) ->
        hmac_md5(iolist_to_binary(Key), iolist_to_binary(Data));
    mac(_Type, _SubType, _Key, _Data) -> <<>>.
    mac(_Type, _Key, _Data) -> <<>>.
    %% pbkdf2_hmac/5 — used by plug_crypto KeyGenerator for session key derivation.
    pbkdf2_hmac(_DigestType, Password, Salt, Iterations, DerivedKeyLen) ->
        Pwd = iolist_to_binary(Password),
        S   = iolist_to_binary(Salt),
        pbkdf2_blocks(Pwd, S, Iterations, DerivedKeyLen, 1, <<>>).
    pbkdf2_blocks(_Pwd, _Salt, _Iter, Len, _Block, Acc) when byte_size(Acc) >= Len ->
        binary:part(Acc, 0, Len);
    pbkdf2_blocks(Pwd, Salt, Iter, Len, Block, Acc) ->
        U1 = hmac_md5(Pwd, <<Salt/binary, Block:32/unsigned-big-integer>>),
        Ux = pbkdf2_iterate(Pwd, Iter - 1, U1, U1),
        pbkdf2_blocks(Pwd, Salt, Iter, Len, Block + 1, <<Acc/binary, Ux/binary>>).
    pbkdf2_iterate(_Pwd, 0, _Prev, Acc) -> Acc;
    pbkdf2_iterate(Pwd, N, Prev, Acc) ->
        Next = hmac_md5(Pwd, Prev),
        pbkdf2_iterate(Pwd, N - 1, Next, xor_bytes(Acc, Next)).
    hmac_md5(Key0, Data) ->
        BlockSize = 64,
        Key = if byte_size(Key0) > BlockSize -> erlang:md5(Key0); true -> Key0 end,
        PadLen = BlockSize - byte_size(Key),
        K = <<Key/binary, 0:(PadLen * 8)>>,
        IPad = xor_bytes(K, binary:copy(<<16#36>>, BlockSize)),
        OPad = xor_bytes(K, binary:copy(<<16#5C>>, BlockSize)),
        erlang:md5(<<OPad/binary, (erlang:md5(<<IPad/binary, Data/binary>>))/binary>>).
    %% Byte-wise XOR — recursive zip, not cartesian product.
    xor_bytes(A, B) -> xor_bytes(A, B, []).
    xor_bytes(<<X, Ra/binary>>, <<Y, Rb/binary>>, Acc) ->
        xor_bytes(Ra, Rb, [X bxor Y | Acc]);
    xor_bytes(<<>>, <<>>, Acc) ->
        list_to_binary(lists:reverse(Acc)).
    ERLEOF
    erlc -o "$BEAMS_DIR" "$CRYPTO_TMP/crypto.erl"
    cat > "$BEAMS_DIR/crypto.app" << 'APPEOF'
    {application,crypto,[{modules,[crypto]},{applications,[kernel,stdlib]},{description,"Crypto shim for iOS (HTTP-only; no OpenSSL)"},{registered,[]},{vsn,"5.6"},{mod,{crypto,[]}}]}.
    APPEOF
    rm -rf "$CRYPTO_TMP"

    echo "=== Creating ssl shim (HTTP-only; matches dala_dev 0.14.1) ==="
    # thousand_island lists :ssl as a required OTP application.
    # The iOS OTP build does not include OpenSSL, so provide a pure-Erlang stub
    # that satisfies application startup; HTTP loopback never opens TLS sockets.
    SSL_TMP=$(mktemp -d)
    cat > "$SSL_TMP/ssl.erl" << 'SSLEOF'
    -module(ssl).
    -behaviour(application).
    -export([start/2, stop/1, start/0, stop/0,
             connect/3, connect/4, connect/5,
             listen/2, accept/2, accept/3,
             close/1, send/2, recv/2, recv/3,
             controlling_process/2, getopts/2, setopts/2,
             peername/1, sockname/1, peercert/1,
             negotiated_protocol/1, cipher_suites/0,
             cipher_suites/2, cipher_suites/3,
             versions/0, format_error/1,
             clear_pem_cache/0, handshake/1, handshake/2, handshake/3,
             handshake_continue/2, handshake_continue/3,
             handshake_cancel/1, shutdown/2,
             transport_info/1, connection_information/1,
             connection_information/2]).
    start(_Type, _Args) ->
        Pid = spawn(fun() -> receive stop -> ok end end),
        {ok, Pid}.
    stop(_State) -> ok.
    start() -> ok.
    stop() -> ok.
    connect(_, _, _) -> {error, ssl_not_supported}.
    connect(_, _, _, _) -> {error, ssl_not_supported}.
    connect(_, _, _, _, _) -> {error, ssl_not_supported}.
    listen(_, _) -> {error, ssl_not_supported}.
    accept(_, _) -> {error, ssl_not_supported}.
    accept(_, _, _) -> {error, ssl_not_supported}.
    close(_) -> ok.
    send(_, _) -> {error, closed}.
    recv(_, _) -> {error, closed}.
    recv(_, _, _) -> {error, closed}.
    controlling_process(_, _) -> ok.
    getopts(_, _) -> {ok, []}.
    setopts(_, _) -> ok.
    peername(_) -> {error, ssl_not_supported}.
    sockname(_) -> {error, ssl_not_supported}.
    peercert(_) -> {error, ssl_not_supported}.
    negotiated_protocol(_) -> {error, ssl_not_supported}.
    cipher_suites() -> [].
    cipher_suites(_, _) -> [].
    cipher_suites(_, _, _) -> [].
    versions() -> [].
    format_error(_) -> "ssl not available on iOS (HTTP-only)".
    clear_pem_cache() -> ok.
    handshake(_) -> {error, ssl_not_supported}.
    handshake(_, _) -> {error, ssl_not_supported}.
    handshake(_, _, _) -> {error, ssl_not_supported}.
    handshake_continue(_, _) -> {error, ssl_not_supported}.
    handshake_continue(_, _, _) -> {error, ssl_not_supported}.
    handshake_cancel(_) -> ok.
    shutdown(_, _) -> ok.
    transport_info(_) -> {error, ssl_not_supported}.
    connection_information(_) -> {error, ssl_not_supported}.
    connection_information(_, _) -> {error, ssl_not_supported}.
    SSLEOF
    erlc -o "$BEAMS_DIR" "$SSL_TMP/ssl.erl"
    cat > "$BEAMS_DIR/ssl.app" << 'SSLAPPEOF'
    {application,ssl,[{modules,[ssl]},{applications,[kernel,stdlib,crypto,public_key]},{description,"SSL shim for iOS (HTTP-only)"},{registered,[]},{vsn,"11.2"},{mod,{ssl,[]}}]}.
    SSLAPPEOF
    rm -rf "$SSL_TMP"

    # ── Sync OTP runtime to the simulator's runtime dir ──────────────────────────
    # The Rust BEAM launcher reads DALA_SIM_RUNTIME_DIR (passed by `mix dala.deploy` via
    # simctl's SIMCTL_CHILD_* mechanism) to find the OTP runtime at startup.
    # Default lives under ~/.dala/runtime/ios-sim so `mix dala.cache` can list and
    # clean it. Override with DALA_SIM_RUNTIME_DIR in the calling environment.
    #
    # `--no-perms` is essential on Nix systems: ELIXIR_LIB lives in /nix/store
    # where files are mode 444, and macOS BSD `cp` (used above for the stdlib
    # cps) preserves source mode in practice — leaving 444 .beam files all over
    # OTP_ROOT. Without --no-perms, rsync would carry that mode into RUNTIME_DIR
    # and the next `mix dala.deploy` would trip on
    # `cp: cannot create regular file ...: Permission denied` when overwriting.
    RUNTIME_DIR="${DALA_SIM_RUNTIME_DIR:-$HOME/.dala/runtime/ios-sim}"
    echo "=== Syncing OTP runtime to $RUNTIME_DIR ==="
    mkdir -p "$RUNTIME_DIR"
    chmod -R u+w "$RUNTIME_DIR" 2>/dev/null || true
    rsync -a --delete --no-perms "$OTP_ROOT/" "$RUNTIME_DIR/"
    chmod -R u+w "$RUNTIME_DIR" 2>/dev/null || true

    echo "=== Copying Dala logos ==="
    cp "$DALA_DIR/assets/logo/logo_dark.png"  "$BEAMS_DIR/dala_logo_dark.png"
    cp "$DALA_DIR/assets/logo/logo_light.png" "$BEAMS_DIR/dala_logo_light.png"

    echo "=== Building and copying Phoenix static assets ==="
    # Build JS/CSS with esbuild + tailwind, then place them under
    # BEAMS_DIR/priv/static so Plug.Static can serve them.
    # code:lib_dir(:#{app_name}) resolves to BEAMS_DIR (the flat ebin directory),
    # so priv/static must live there. Without this, the LiveView JS never loads
    # and phx-click events cannot reach the server.
    mix assets.build
    mkdir -p "$BEAMS_DIR/priv/static"
    cp -r priv/static/. "$BEAMS_DIR/priv/static/"
    rsync -a "$BEAMS_DIR/priv/" "$RUNTIME_DIR/#{app_name}/priv/"

    echo "=== Spot-check ==="
    ls "$BEAMS_DIR/Elixir.#{module_name}.DalaApp.beam"
    ls "$BEAMS_DIR/Elixir.#{module_name}.DalaScreen.beam"

    #{DalaNew.IosBuildSteps.native_compile_and_link(display_name)}

    # ── Bundle + install ───────────────────────────────────────────────────────────
    echo "=== Building .app bundle ==="
    APP="$BUILD_DIR/#{display_name}.app"
    rm -rf "$APP"
    mkdir -p "$APP"
    cp "$BUILD_DIR/#{display_name}" "$APP/"
    cp ios/Info.plist "$APP/"
    if [ -d "ios/Assets.xcassets/AppIcon.appiconset" ]; then
        ACTOOL_PLIST=$(mktemp /tmp/actool_XXXXXX.plist)
        ACTOOL_PLATFORM="$APPLE_PLATFORM"
        xcrun actool ios/Assets.xcassets \\
            --compile "$APP" \\
            --platform "$ACTOOL_PLATFORM" \\
            --minimum-deployment-target 17.0 \\
            --app-icon AppIcon \\
            --output-partial-info-plist "$ACTOOL_PLIST" \\
            2>/dev/null || true
        /usr/libexec/PlistBuddy -c "Merge $ACTOOL_PLIST" "$APP/Info.plist" 2>/dev/null || true
        rm -f "$ACTOOL_PLIST"
    fi

    if [ "$DALA_BUILD_ENV_RESOLVED" = "ios-simulator" ]; then
        echo "=== Installing on simulator $SIM_ID ==="
        xcrun simctl install "$SIM_ID" "$APP"
        echo "=== Installing complete ==="
    else
        echo "=== iOS device app bundle ready: $APP ==="
        echo "Deploy/sign with your device workflow (mix dala.deploy --native or Xcode signing tooling)."
    fi
    """
  end

  @doc """
  Generates the Erlang bootstrap for a LiveView project.

  Calls `ModuleName.DalaApp.start()` instead of `ModuleName.App.start()`.
  """
  def erlang_entry_content(module_name, app_name) do
    """
    %% #{app_name}.erl — BEAM bootstrap for #{module_name} (LiveView mode).
    %% Called by the iOS/Android native launcher via -eval '#{app_name}:start().'.
    %% Starts the OTP ecosystem, then starts Phoenix + DalaScreen via DalaApp.
    -module(#{app_name}).
    -export([start/0]).

    start() ->
        step(1, fun() -> application:start(compiler) end),
        step(2, fun() -> application:start(elixir)   end),
        step(3, fun() -> application:start(logger)   end),
        step(4, fun() -> 'Elixir.Dala.Platform.Native':platform() end),
        step(5, fun() -> 'Elixir.#{module_name}.DalaApp':start() end),
        timer:sleep(infinity).

    step(N, Fun) ->
        dala_nif:log("step " ++ integer_to_list(N) ++ " starting"),
        Result = (catch Fun()),
        dala_nif:log("step " ++ integer_to_list(N) ++ " => " ++
                    lists:flatten(io_lib:format("~p", [Result]))).
    """
  end

  # ── Private ───────────────────────────────────────────────────────────────────

  # Insert `hooks: {DalaHook}` before the closing `})` of the LiveSocket call.
  # Works by tracking brace depth line by line — avoids regex fights with nested braces.
  defp insert_hooks_before_closing(content) do
    lines = String.split(content, "\n")

    {result_lines, _} =
      Enum.reduce(lines, {[], :before}, fn line, {acc, state} ->
        reduce_line(line, acc, state)
      end)

    Enum.join(result_lines, "\n")
  end

  defp reduce_line(line, acc, :before) do
    if String.contains?(line, "new LiveSocket(") do
      depth = count_brace_depth(line)

      if depth <= 0 do
        patched = Regex.replace(~r/\)\s*$/, line, ", {hooks: {DalaHook}})", global: false)
        {acc ++ [patched], :done}
      else
        {acc ++ [line], {:in_call, depth}}
      end
    else
      {acc ++ [line], :before}
    end
  end

  defp reduce_line(line, acc, {:in_call, depth}) do
    new_depth = depth + count_brace_depth(line)
    trimmed = String.trim(line)

    if new_depth <= 0 and (trimmed == "})" or String.starts_with?(trimmed, "})")) do
      {insert_hooks_line(acc, line), :done}
    else
      {acc ++ [line], {:in_call, new_depth}}
    end
  end

  defp reduce_line(line, acc, :done), do: {acc ++ [line], :done}

  defp insert_hooks_line(acc, closing_line) do
    last_acc = List.last(acc)
    last_trimmed = if last_acc, do: String.trim_trailing(last_acc), else: ""

    acc_with_comma =
      if String.ends_with?(last_trimmed, ",") do
        acc
      else
        List.update_at(acc, -1, fn l -> String.trim_trailing(l) <> "," end)
      end

    acc_with_comma ++ ["  hooks: {DalaHook}", closing_line]
  end

  # Returns the net brace depth change for a line (opens minus closes).
  defp count_brace_depth(line) do
    opens = line |> String.graphemes() |> Enum.count(&(&1 == "{"))
    closes = line |> String.graphemes() |> Enum.count(&(&1 == "}"))
    opens - closes
  end

  defp insert_dala_hook_definition(content) do
    lines = String.split(content, "\n")

    last_import_idx =
      lines
      |> Enum.with_index()
      |> Enum.filter(fn {line, _} -> String.starts_with?(String.trim(line), "import ") end)
      |> Enum.map(fn {_, idx} -> idx end)
      |> List.last()

    insert_at = (last_import_idx || -1) + 1
    hook_lines = String.split(@dala_hook_js, "\n")

    (Enum.take(lines, insert_at) ++ [""] ++ hook_lines ++ Enum.drop(lines, insert_at))
    |> Enum.join("\n")
  end

  def simple_home_live_content(module_name, _app_name) do
    """
    defmodule #{module_name}Web.HomeLive do
      use #{module_name}Web, :live_view

      def mount(_params, _session, socket) do
        {:ok, assign(socket, :page_title, "Home")}
      end

      def render(assigns) do
        ~H\"\"\"
        <div class="min-h-screen flex items-center justify-center bg-white">
          <h1 class="text-4xl font-bold text-gray-900">Đà Lạt</h1>
        </div>
        \"\"\"
      end
    end
    """
  end

  def starter_home_live_content(module_name, _app_name, ml_enabled \\ false) do
    ml_link =
      if ml_enabled do
        "\n            <.link navigate=\\\"/ml\\\" class=\\\"block rounded-xl border border-gray-200 bg-white px-4 py-4 text-gray-900 font-medium shadow-sm\\\">\\n              ML Burn Demo\\n            </.link>\n"
      else
        ""
      end

    """
    defmodule #{module_name}Web.HomeLive do
      use #{module_name}Web, :live_view

      def mount(_params, _session, socket) do
        {:ok, assign(socket, :page_title, "Home")}
      end

      def render(assigns) do
        ~H\"\"\"
        <div class="px-4 pt-6 max-w-lg mx-auto">
          <h1 class="text-2xl font-bold text-gray-900 mb-2">#{module_name}</h1>
          <p class="text-sm text-gray-500 mb-6">Multi-screen Dala LiveView starter</p>

          <div class="space-y-3">
            <.link navigate="/about" class="block rounded-xl border border-gray-200 bg-white px-4 py-4 text-gray-900 font-medium shadow-sm">
              About
            </.link>
    #{ml_link}      </div>
        </div>
        \"\"\"
      end
    end
    """
  end

  def starter_about_live_content(module_name, _app_name) do
    """
    defmodule #{module_name}Web.AboutLive do
      use #{module_name}Web, :live_view

      def mount(_params, _session, socket) do
        {:ok, assign(socket, :page_title, "About")}
      end

      def render(assigns) do
        ~H\"\"\"
        <div class="px-4 pt-6 max-w-lg mx-auto">
          <h1 class="text-2xl font-bold text-gray-900 mb-4">About</h1>
          <p class="text-gray-700 mb-6">This is a multi-screen Dala LiveView starter app.</p>
          <.link navigate="/" class="text-indigo-600 font-medium">Back home</.link>
        </div>
        \"\"\"
      end
    end
    """
  end

  def ml_live_content(module_name, _app_name) do
    """
    defmodule #{module_name}Web.MlLive do
      use #{module_name}Web, :live_view

      def mount(_params, _session, socket) do
        {status, output} = run_burn_demo()
        {:ok, assign(socket, page_title: "ML Burn Demo", ml_status: status, ml_output: output)}
      end

      def handle_event("run_demo", _params, socket) do
        {status, output} = run_burn_demo()
        {:noreply, assign(socket, ml_status: status, ml_output: output)}
      end

      def render(assigns) do
        ~H\"\"\"
        <div class="px-4 pt-6 max-w-lg mx-auto">
          <h1 class="text-2xl font-bold text-gray-900 mb-2">ML Burn Demo</h1>
          <p class="text-sm text-gray-500 mb-4">Burn flow status</p>
          <div class="rounded-xl border border-gray-200 bg-white p-4 mb-4">
            <p class="font-medium text-gray-900 mb-2">{@ml_status}</p>
            <p class="text-sm text-gray-600 break-words">{@ml_output}</p>
          </div>
          <button phx-click="run_demo" class="px-4 py-2 bg-indigo-600 text-white rounded-lg font-medium">Run Burn Demo</button>
          <div class="mt-6">
            <.link navigate="/" class="text-indigo-600 font-medium">Back home</.link>
          </div>
        </div>
        \"\"\"
      end

      defp run_burn_demo do
        _ = Dala.ML.setup()

        if Dala.ML.Burn.available?() do
          info = Dala.ML.Burn.device_info()

          case Dala.ML.Burn.smoke_test() do
            :ok -> {"Burn flow OK", "Device: \#{inspect(info)}"}
            {:error, reason} -> {"Burn unavailable", "Reason: \#{inspect(reason)} | Device: \#{inspect(info)}"}
          end
        else
          {"Burn unavailable", "Dala.ML.Burn is not available on this runtime."}
        end
      rescue
        e -> {"Burn error", Exception.message(e)}
      end
    end
    """
  end

  defp register_hook_in_live_socket(content) do
    cond do
      String.contains?(content, "hooks: {}") ->
        String.replace(content, "hooks: {}", "hooks: {DalaHook}")

      Regex.match?(~r/hooks:\s*\{/, content) ->
        # hooks key already exists — prepend DalaHook to it
        Regex.replace(~r/(hooks:\s*\{)/, content, "\\1DalaHook, ", global: false)

      true ->
        # No hooks key. Insert `hooks: {DalaHook}` into the LiveSocket options.
        #
        # Strategy: process line by line. Once we see `new LiveSocket(`, track
        # nesting depth. When we find the line that closes the options object
        # (depth goes to 0 with `})`), insert `hooks: {DalaHook}` before it.
        #
        # This handles both single-line and multiline LiveSocket calls correctly
        # without fighting nested-brace regex limitations.
        insert_hooks_before_closing(content)
    end
  end
end
