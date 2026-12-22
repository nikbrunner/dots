local panes = require("lib.panes")

local M = {}

-- An agent is a pane whose program reports a status, or runs under one of these
-- names. Pi and OpenCode report no status while idle, so they need the name.
local agent_programs = { claude = true, codex = true, opencode = true, pi = true }

local function status(pane)
	local result = rex.block.call(panes.terminal, "program_status", {
		session_id = pane.session_id,
		block_id = pane.block_id,
	})
	return result and result.records and result.records[1]
end

function M.is_agent(pane)
	if status(pane) then
		return true
	end
	local process = rex.block.call(panes.terminal, "process", {
		session_id = pane.session_id,
		block_id = pane.block_id,
	})
	local argv0 = process and process.foreground and process.foreground.argv0
	return argv0 and agent_programs[argv0:match("[^/]*$")] or false
end

function M.list()
	local found = {}
	for _, pane in ipairs(panes.all()) do
		local record = status(pane)
		if record or M.is_agent(pane) then
			found[#found + 1] = {
				session_id = pane.session_id,
				window_id = pane.window_id,
				block_id = pane.block_id,
				label = pane.label,
				session_label = pane.session_label,
				cwd = panes.cwd(pane.block_id) or "",
				state = record and record.state or "",
				app = record and record.app or "",
			}
		end
	end
	return found
end

return M
