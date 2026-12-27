# Rex

The Lua in this folder (`init.lua` and the modules it requires) is read by the Rex server, so it
works in every client.

## Where a binding goes

Every key binding is a `rex.bind` in `init.lua`. The top of that file says how to find an action's
name, bind or unbind a key, and load the change.

- A key for an action, with or without arguments: `rex.bind(key, action, args)`.
- A key that decides at press time whether Rex or the focused program gets it: `rex.bind` with a Lua
  function. Returning `false` hands the key to the program.
- New behavior is a `rex.action` in a module, and its key goes in `init.lua`.
- A picker block is one file in `blocks/`: it defines `rex.block_type`, declares its `rex.plugin`,
  and defines its `pick_*` action.
- The Things setup stays at the end of `init.lua`, after every other binding. It hands the shortcuts
  that Rex and Things share to the Things block while it has focus, and keeps what is bound to them
  for everywhere else.

The Mac app's Settings → Shortcuts stays empty. A shortcut set there wins over `init.lua` for the
same key, and neither `rex keymap` nor `rex.bindings()` lists it. The app writes those shortcuts to
`shortcuts.json`, which lives in dots at
`macos/Library/Application Support/com.superlogical.rex/Shortcuts/` and is linked into
`~/Library/Application Support/com.superlogical.rex/`, so one set by accident shows up in
`git diff`.

## Files

| File                       | Holds                                                        |
| -------------------------- | ------------------------------------------------------------ |
| `init.lua`                 | Loads every module and holds every key binding               |
| `lib/panes.lua`            | Shared pane helpers: cwd, nvim check, every pane, jump       |
| `lib/agents.lua`           | Tells whether a pane runs an agent                           |
| `lib/popups.lua`           | The popup wrapper and lookup helpers                         |
| `lib/pickers.lua`          | Row matching for the `/` filter in the pickers               |
| `blocks/browser.lua`       | `file_browser`, the file browser beside the focused pane     |
| `bob_ask.lua`              | `bob_ask`, the palette question Bob asks Nik                 |
| `blocks/livery.lua`        | `pick_livery` and the `nik.livery.picker` block              |
| `blocks/fonts.lua`         | `pick_font` and the `nik.fonts.picker` block                 |
| `blocks/agents.lua`        | `agent_next`, `agent_previous` and `bob_toggle`              |
| `things`                   | `things` and its block, a link into the things.rex checkout  |
| `iter/review.lua`          | `iter_review`, from `:Iter rex install`                      |
| `plannotator/annotate.lua` | The `annotate_*` actions, from `plannotator-tui rex install` |

## Working on it

- Lua changes take effect with `rex config reload` or Reload Config in the palette.
- The app holds `shortcuts.json` in memory and rewrites the whole file on every change in Settings.
  Quit Rex before editing it by hand, and start it again afterwards.
- `things` links to `lua/things` in `~/repos/nikbrunner/things.rex`
  ([nikbrunner/things.rex](https://github.com/nikbrunner/things.rex)). A machine without that
  checkout runs without Things.
- `iter/review.lua` holds this machine's paths, so Git ignores it. Run `:Iter rex install` in Neovim
  on each machine to write it.
- `rex actions` lists the server's action names. The app's actions (palette, tabs, sidebar,
  settings, navigation) come from its client:

  ```sh
  rex -C "$(rex client ls --json | jq -r '.clients[] | select(.info.kind == "app") | .client_id' | head -1)" actions
  ```
