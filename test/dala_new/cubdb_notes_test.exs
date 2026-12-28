defmodule DalaNew.CubdbNotesTest do
  use ExUnit.Case, async: false

  alias DalaNew.LiveViewPatcher

  setup do
    suffix = System.unique_integer([:positive, :monotonic])
    namespace = "LvCubdbNotes#{suffix}"

    Code.compile_string(LiveViewPatcher.db_content(namespace, "lv_cubdb_notes"))
    Code.compile_string(LiveViewPatcher.note_content(namespace))
    Code.compile_string(LiveViewPatcher.notes_content(namespace, "lv_cubdb_notes"))

    db = Module.concat([namespace, DB])
    note = Module.concat([namespace, Note])
    notes = Module.concat([namespace, Notes])

    dir =
      Path.join(System.tmp_dir!(), "dala_new_cubdb_notes_#{suffix}")

    File.rm_rf!(dir)
    on_exit(fn -> File.rm_rf!(dir) end)

    {:ok, db: db, note: note, notes: notes, dir: dir}
  end

  test "seeds once, supports CRUD, and persists across DB restart", ctx do
    %{db: db, notes: notes, dir: dir} = ctx

    {:ok, pid} = db.start_link(data_dir: dir)
    on_exit(fn -> if Process.alive?(pid), do: GenServer.stop(pid) end)

    assert [%{title: "Welcome to Dala"}, %{title: "How it works"}, %{title: "Things to try"}] =
             notes.list()

    created = notes.create()
    assert created.id == 4

    updated = notes.update(created.id, %{title: "My note", body: "Hello CubDB"})
    assert updated.title == "My note"
    assert updated.body == "Hello CubDB"

    assert %{title: "My note"} = notes.get(Integer.to_string(created.id))
    assert notes.get("not-an-id") == nil

    assert [%{title: "My note"} | _] = notes.list()

    GenServer.stop(pid)
    assert {:ok, restarted} = db.start_link(data_dir: dir)
    on_exit(fn -> if Process.alive?(restarted), do: GenServer.stop(restarted) end)

    assert [%{title: "My note"} | _] = notes.list()

    for note <- notes.list() do
      assert :ok = notes.delete(note.id)
    end

    assert notes.list() == []

    GenServer.stop(restarted)
    assert {:ok, again} = db.start_link(data_dir: dir)
    on_exit(fn -> if Process.alive?(again), do: GenServer.stop(again) end)

    assert notes.list() == []
    assert notes.delete("999") == :ok
  end
end
