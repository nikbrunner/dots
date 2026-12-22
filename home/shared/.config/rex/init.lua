-- https://www.superlogical.com/rex/docs/reference/lua
-- What each module holds: README.md.
--
-- Every Rex key binding lives in this file. The server reads it, so the
-- bindings hold in every client, the Mac app included.
--
-- Changing a binding:
--   1. Find the action name: `rex actions` lists the server's actions (the
--      pick_*, popup_* and other rex.action names from the modules here); the
--      app's own actions (client.*, pane.*, session.*) come from its client:
--        rex -C "$(rex client ls --json | jq -r '.clients[] | select(.info.kind == "app") | .client_id' | head -1)" actions
--   2. Bind it below: `rex.bind("cmd+x", "action.name")`, with an args table
--      as a third argument when the action takes one. A key that has to decide
--      at press time whether Rex or the focused program gets it is a Lua
--      function binding instead, at the end of this file.
--   3. To take a key away from the app's defaults: `rex.unbind("cmd+x", "action.name")`.
--   4. Run `rex config check`, then `rex config reload` (or Reload Config in the
--      palette), then `rex keymap` shows what the server loaded. Its warnings
--      on an unbind are expected: the CLI doesn't see the app's defaults.
--
-- Leave the app's Settings → Shortcuts empty: a shortcut set there wins over
-- this file for the same key.

local panes = require("lib.panes")
local popups = require("lib.popups")

require("blocks")
require("bob_ask")
require("plannotator.annotate").setup({ keys = false })
require("iter.review").setup({ placement = "popup", toggle = true, width = 1, height = 1 })

-- App
rex.bind("cmd+;", "client.palette.toggle")
rex.bind("cmd+space", "pane.go_to")
rex.bind("alt+space", "pane.view_activity")
rex.bind("shift+cmd+r", "client.config.reload")
rex.bind("alt+o", "client.navigate.back")

-- Sessions
rex.bind("alt+shift+k", "session.previous")
rex.bind("alt+shift+j", "session.next")
rex.bind("alt+shift+t", "session.new")
rex.bind("alt+shift+n", "session.rename")
rex.bind("alt+shift+q", "session.close")

-- Tabs
rex.bind("alt+t", "client.tab.new")
rex.bind("alt+n", "client.tab.rename")
rex.bind("alt+q", "client.tab.close")
rex.bind("alt+h", "client.tab.previous")
rex.bind("alt+l", "client.tab.next")
rex.bind("alt+shift+h", "client.tab.move.backward")
rex.bind("alt+shift+l", "client.tab.move.forward")

-- Panes
rex.bind("alt+=", "pane.balance")
rex.bind("alt+z", "pane.zoom")
rex.bind("alt+esc", "pane.copy_mode.enter")
rex.bind("alt+ctrl+h", "pane.move.left")
rex.bind("alt+ctrl+l", "pane.move.right")
rex.bind("cmd+alt+i", "file_browser")

-- Popups
popups.define("lazygit", { "lazygit" }, 1, 1, true)
rex.bind("cmd+g", "popup_lazygit")

popups.define("lazyjira", { "lazyjira" }, 1, 1, true)
rex.bind("cmd+j", "popup_lazyjira")

popups.define("lager", { "lager", "tui" }, 0.5, 0.5)
rex.bind("cmd+l", "popup_lager")

popups.define("glab-tui", { "glab-tui" }, 0.95, 0.8, true)
rex.bind("alt+cmd+g", "popup_glab_tui")

popups.define("plannotator", { "plannotator-tui", "review" }, 1, 1, true)
rex.bind("alt+cmd+r", "popup_plannotator")

popups.define("file-picker", function(ctx)
	return { "env", "REX_TARGET_BLOCK=" .. ctx.block_id, "file-picker", "-g" }
end, 0.95, 0.8)

rex.bind("cmd+i", "popup_file_picker")

-- Pickers
rex.bind("cmd+t", "pick_livery")

-- Review in iter.nvim (iter/review.lua, written by `:Iter rex install`), aimed at this pane.
rex.bind("cmd+r", "iter_review")

-- Annotate (plannotator/annotate.lua). A key's options choose where its review opens; with toggle, the key also hides a popup it opened and brings it back.
rex.bind("cmd+alt+r", "annotate_review", { placement = "popup", toggle = true })

-- Agents
rex.bind("ctrl+alt+j", "agent_next")
rex.bind("ctrl+alt+k", "agent_previous")
rex.bind("cmd+b", "bob_toggle")

-- Ctrl+hjkl moves between panes, except in Neovim, which gets the key and
-- crosses back into Rex at its split edges (see nvim's navigator.lua).
for key, direction in pairs({ h = "left", j = "down", k = "up", l = "right" }) do
	rex.bind("ctrl+" .. key, function(ctx)
		if panes.runs_nvim(ctx.block_id) then
			return false
		end
		rex.session.focus_direction({ session_id = ctx.session_id, direction = direction })
		return true
	end)
end
