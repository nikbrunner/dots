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

-- A module that fails to load is reported and skipped, so the bindings below still load.
local function load_module(name, options)
	local ok, err = pcall(function()
		local module = require(name)
		if options then
			module.setup(options)
		end
	end)
	if not ok then
		print(name .. " failed to load: " .. tostring(err))
	end
end

load_module("blocks.browser")
load_module("blocks.agents")
load_module("blocks.fonts")
load_module("blocks.livery")
load_module("bob_ask")
load_module("plannotator.annotate", { keys = false })
load_module("iter.review", { placement = "popup", toggle = true, width = 1, height = 1 })

-- App
rex.bind("cmd+;", "client.palette.toggle")
rex.bind("cmd+e", "pane.view_activity")
rex.bind("cmd+space", "pane.go_to")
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
rex.bind("alt+cmd+b", "file_browser")

-- Popups
rex.bind("alt+cmd+r", "iter_review")

popups.define("lazygit", { "lazygit" }, 1, 1, true)
rex.bind("alt+cmd+g", "popup_lazygit")

popups.define("glab-tui", { "glab-tui" }, 1, 1, true)
rex.bind("alt+cmd+shift+g", "popup_glab_tui")

popups.define("lazyjira", { "lazyjira" }, 1, 1, true)
rex.bind("alt+cmd+j", "popup_lazyjira")

popups.define("lager", { "lager", "tui" }, 0.5, 0.5)
rex.bind("alt+cmd+l", "popup_lager")

popups.define("file-picker", function(ctx)
	return { "env", "REX_TARGET_BLOCK=" .. ctx.block_id, "file-picker", "-g" }
end, 0.95, 0.8)

rex.bind("alt+cmd+i", "popup_file_picker")

-- Pickers
rex.bind("alt+cmd+c", "pick_livery")
rex.bind("alt+cmd+f", "pick_font")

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

-- Things comes from the things.rex checkout that the `things` link points to, and a
-- machine without it goes without. It stays last: setup() hands the shortcuts that
-- Rex and Things share to the block while it has focus, and keeps what is bound to
-- them so far for everywhere else.
local found, things = pcall(require, "things")
if found then
	things.setup({
		popup = { size = { width = 100, height = 30 } },
		pane = { size = { width = 20 } },
	})
	rex.bind("cmd+alt+t", "things")
	rex.bind("cmd+alt+shift+t", "things", { type = "pane" })
	rex.bind("ctrl+t", "things", {
		placement = "bottom_right",
		margin = { x = 11, y = 5 },
		size = { width = 45, height = 30 },
	})
elseif not tostring(things):find("module things not found", 1, true) then
	error(things, 0)
end
