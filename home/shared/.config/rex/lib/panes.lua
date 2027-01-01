-- Helpers the other modules share.
local M = {}

M.terminal = "com.superlogical.terminal"

-- The foreground process's cwd, which shells and TUIs alike report; `pwd`
-- only holds what a shell announced itself.
function M.cwd(block_id)
	local process = block_id and rex.block.call(M.terminal, "process", { block_id = block_id })
	return process and process.foreground and process.foreground.cwd
end

-- Rex reports lazygit as the foreground process while Neovim edits a file
-- inside it, since both share lazygit's process group.
function M.runs_nvim(block_id)
	local process = block_id and rex.block.call(M.terminal, "process", { block_id = block_id })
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

local function focused_window(ctx)
	local view = rex.session.view({ session_id = ctx.session_id }) or {}
	for _, window in ipairs(view.windows or {}) do
		if window.window_id == view.active_window_id and window.focused_block_id == ctx.block_id then
			return window, view.revision
		end
	end
end

-- Rex lists the tiled layer first, then floats from back to front.
local function other_layer(window)
	local front
	for _, layer in ipairs(window.layers or {}) do
		if layer.kind == "floating" and layer.state ~= "minimized" then
			front = layer
			for _, block in ipairs(layer.blocks or {}) do
				if block.block_id == window.focused_block_id then
					return window.layers[1]
				end
			end
		end
	end
	return front
end

rex.action({
	name = "navigate_pane",
	title = "Navigate Pane",
	args = { direction = "string" },
	run = function(ctx, args)
		local window, revision = focused_window(ctx)
		local result = window
			and rex.session.focus_direction({ session_id = ctx.session_id, direction = args.direction })
		if not result or result.revision ~= revision then
			return
		end
		local layer = other_layer(window)
		if layer then
			-- Rex remembers the last focused block of each layer, including the tiled one.
			rex.session.set_layer_state({
				session_id = ctx.session_id,
				layer_id = layer.layer_id,
				state = "normal",
				focus = true,
			})
		end
	end,
})

-- Every pane of every session, in sidebar and tab order. Rex answers only for
-- sessions the calling client is attached to: the app sees them all, `rex do`
-- from a shell sees its own.
function M.all()
	local found = {}
	local sessions = rex.call("session.list") or {}
	for _, session in ipairs(sessions.sessions or {}) do
		local view = rex.session.view({ session_id = session.session_id }) or {}
		for _, window in ipairs(view.windows or {}) do
			for _, layer in ipairs(window.layers or {}) do
				for _, block in ipairs(layer.blocks or {}) do
					found[#found + 1] = {
						session_id = session.session_id,
						session_label = session.label,
						window_id = window.window_id,
						block_id = block.block_id,
						label = block.label,
					}
				end
			end
		end
	end
	return found
end

-- Works from an action only, like the rex.client.queue it calls.
function M.jump(pane)
	rex.session.focus_block({ session_id = pane.session_id, block_id = pane.block_id })
	rex.client.queue("session.select", { session_id = pane.session_id, window_id = pane.window_id })
end

return M
