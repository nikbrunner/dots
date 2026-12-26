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

return M
