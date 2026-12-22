-- Every Rex key binding lives in this file. The server reads it, so the
-- bindings hold in every client, the Mac app included.
--
-- Changing a binding:
--   1. Find the action name: `rex actions` lists the server's actions (the
--      popup_*, agent_* and other rex.action names from the modules here); the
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
local terminal = require("panes").terminal

-- App
rex.bind("cmd+;", "client.palette.toggle")
rex.bind("alt+space", "pane.view_activity")
rex.bind("shift+cmd+r", "client.config.reload")
rex.bind("ctrl+shift+space", "client.quick_terminal.toggle")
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
rex.bind("alt+k", "client.tab.previous")
rex.bind("alt+j", "client.tab.next")
rex.bind("alt+shift+h", "client.tab.move.backward")
rex.bind("alt+shift+l", "client.tab.move.forward")

-- Panes
rex.bind("alt+=", "pane.balance")
rex.bind("alt+z", "pane.zoom")
rex.bind("alt+esc", "pane.copy_mode.enter")
rex.bind("cmd+space", "pane.go_to")
rex.bind("ctrl+shift+h", "pane.move.left")
rex.bind("ctrl+shift+l", "pane.move.right")
rex.unbind("cmd+p", "pane.go_to")
rex.unbind("alt+shift+cmd+left", "pane.move.left")

-- Popups and panes (popups.lua, browser.lua, livery.lua)
rex.bind("cmd+alt+i", "browse_files")
rex.bind("cmd+i", "popup_file_picker")
rex.bind("cmd+g", "popup_lazygit")
rex.bind("cmd+j", "popup_lazyjira")
rex.bind("cmd+l", "popup_lager")
rex.bind("alt+cmd+g", "popup_glab_tui")
rex.bind("alt+cmd+r", "popup_plannotator")
rex.bind("cmd+t", "open_livery_picker")

-- Review in iter.nvim (iter/review.lua, written by `:Iter rex install`), aimed at this pane.
require("iter.review").setup({ placement = "popup", toggle = true, width = 1, height = 1 })
rex.bind("cmd+r", "iter_review")

-- Annotate (plannotator/annotate.lua). A key's options choose where its review opens; with toggle, the key also hides a popup it opened and brings it back.
rex.bind("cmd+alt+r", "annotate_review", { placement = "popup", toggle = true })
-- rex.bind("shift+cmd+o", "annotate_last", { placement = "popup", toggle = true })
-- rex.bind("alt+shift+cmd+o", "annotate_newest", { placement = "popup", toggle = true })
-- rex.bind("ctrl+cmd+o", "annotate_open", { placement = "split" })
-- rex.bind("ctrl+cmd+p", "annotate_review_pick")

-- Agents (agents.lua)
rex.bind("ctrl+alt+j", "agent_next")
rex.bind("ctrl+alt+k", "agent_previous")
rex.bind("cmd+b", "bob_toggle")

-- Function bindings. Returning false hands the key to the focused program.
-- They don't fire while a popup has focus, so a key that has to work there
-- binds an action instead.

-- Rex reports lazygit as the foreground process while Neovim edits a file
-- inside it, since both share lazygit's process group.
local function runs_nvim(block_id)
	local process = block_id and rex.block.call(terminal, "process", { block_id = block_id })
	local foreground = process and process.foreground
	if not foreground then
		return false
	end
	if foreground.name == "lazygit" then
		local found = rex.exec({ "/usr/bin/pgrep", "-g", tostring(foreground.pid), "-x", "nvim" }, { timeout = 2 })
		return found ~= nil and found.ok
	end
	return foreground.name == "nvim"
end

-- Ctrl+hjkl moves between panes, except in Neovim, which gets the key and
-- crosses back into Rex at its split edges (see nvim's navigator.lua).
for key, direction in pairs({ h = "left", j = "down", k = "up", l = "right" }) do
	rex.bind("ctrl+" .. key, function(ctx)
		if runs_nvim(ctx.block_id) then
			return false
		end
		rex.session.focus_direction({ session_id = ctx.session_id, direction = direction })
		return true
	end)
end

-- Clears screen and scrollback in a shell; a TUI keeps the key, since a reset
-- would wipe its screen.
rex.bind("alt+c", function(ctx)
	local process = ctx.block_id and rex.block.call(terminal, "process", { block_id = ctx.block_id })
	local name = process and process.foreground and process.foreground.name
	if name ~= "zsh" and name ~= "bash" and name ~= "fish" then
		return false
	end
	rex.block.call(terminal, "reset", { block_id = ctx.block_id })
	rex.block.call(terminal, "write", { block_id = ctx.block_id, data = "\f" })
	return true
end)
