local panes = require("lib.panes")
local agents = require("lib.agents")
local pickers = require("lib.pickers")

if rex.block_type then
	local gap = "  "

	local function move(self, delta)
		local count = #(self.state.rows or {})
		if count < 2 then
			return
		end
		self.state.selected = math.max(2, math.min(count, (self.state.selected or 2) + delta))
		self:redraw()
	end

	local function shorten(home, cwd)
		if home ~= "" and cwd == home then
			return "~"
		elseif home ~= "" and cwd:sub(1, #home + 1) == home .. "/" then
			return "~" .. cwd:sub(#home + 1)
		end
		return cwd
	end

	local function refresh(self, keep_block)
		local home = os.getenv("HOME") or ""
		local query = (self.state.filter or ""):lower()
		local rows = {
			{ "Agent" .. gap, "Session" .. gap, "App" .. gap, "State" .. gap, "Directory" },
		}
		local visible, selected = {}, nil
		for _, agent in ipairs(self.state.agents or {}) do
			local row = {
				(agent.label or agent.block_id:sub(-6)) .. gap,
				(agent.session_label or agent.session_id:sub(-6)) .. gap,
				(agent.app or "") .. gap,
				(agent.state or "") .. gap,
				shorten(home, agent.cwd or ""),
			}
			if query == "" or pickers.matches(row, query) then
				visible[#visible + 1] = agent
				rows[#rows + 1] = row
				if agent.block_id == keep_block then
					selected = #rows
				end
			end
		end
		self.state.rows = rows
		self.state.visible = visible
		self.state.selected = selected or (#visible > 0 and 2 or 1)
	end

	rex.block_type({
		name = "nik.agents.picker",
		title = "Agents",
		options = { client_id = "string", agents = "string" },
		create = function(self)
			local ok, decoded = pcall(rex.json.decode, self.options.agents or "")
			local list = ok and type(decoded) == "table" and decoded or agents.list()
			self.state.agents = list
			self.state.filter = ""
			refresh(self, nil)
		end,
		draw = function(self, frame)
			local filter = self.state.filter or ""
			frame:row(frame.height):hints({
				{ key = "j", label = "down" },
				{ key = "k", label = "up" },
				{ key = "/", label = filter ~= "" and ("filter: " .. filter) or "filter" },
				{ key = "enter", label = "jump" },
				{ key = "q", label = "close" },
			})
			local body = frame:cut_bottom(1)
			if self.state.error then
				body:print(1, 1, "agents: " .. tostring(self.state.error))
				return
			end
			local rows = self.state.rows or {}
			if #(self.state.agents or {}) == 0 then
				body:print(1, 1, "No agents found")
				return
			end
			if #(self.state.visible or {}) == 0 then
				body:print(1, 1, "No agents match")
				return
			end
			body:list({
				items = rows,
				columns = { "auto", "auto", "auto", "auto", "auto" },
				selected = self.state.selected,
			})
		end,
		keys = {
			j = function(self)
				move(self, 1)
			end,
			k = function(self)
				move(self, -1)
			end,
			down = function(self)
				move(self, 1)
			end,
			up = function(self)
				move(self, -1)
			end,
			["/"] = function(self)
				local query = self:input({ title = "Filter agents" })
				if query == nil then
					return
				end
				local current = self.state.visible and self.state.visible[self.state.selected - 1]
				self.state.filter = query
				refresh(self, current and current.block_id)
				self:redraw()
			end,
			enter = function(self)
				local agent = self.state.visible and self.state.visible[self.state.selected - 1]
				if not agent then
					return
				end
				rex.call("session.focus_block", {
					session_id = agent.session_id,
					block_id = agent.block_id,
				})
				local client_id = self.options and self.options.client_id
				if client_id and client_id ~= "" then
					rex.call("client.perform", {
						client_id = client_id,
						action = "session.select",
						args = { session_id = agent.session_id, window_id = agent.window_id },
					})
				end
				self:close()
			end,
			q = function(self)
				self:close()
			end,
			escape = function(self)
				self:close()
			end,
		},
	})
else
	rex.plugin({
		name = "agents",
		module = "blocks.agents",
	})
	rex.action({
		name = "pick_agent",
		title = "Pick Agent",
		keywords = "agents switch jump claude codex pi",
		run = function(ctx)
			rex.session.new_layer({
				session_id = ctx.session_id,
				bounds = { 0.25, 0.25, 0.5, 0.4 },
				focus = true,
				layout = rex.layout.block({
					flavor = "nik.agents.picker",
					label = "agents",
					options = { client_id = ctx.client_id or "", agents = rex.json.encode(agents.list()) },
				}),
			})
		end,
	})

	-- agent_next and agent_previous walk the agents across all sessions and wrap;
	-- from any other pane they go to the nearest agent in that order.
	for _, step in ipairs({ 1, -1 }) do
		rex.action({
			name = step > 0 and "agent_next" or "agent_previous",
			title = step > 0 and "Next Agent" or "Previous Agent",
			run = function(ctx)
				local found, before, on = {}, 0, false
				for _, pane in ipairs(panes.all()) do
					local here = pane.block_id == ctx.block_id
					if here then
						before = #found
					end
					if agents.is_agent(pane) then
						found[#found + 1] = pane
						on = on or here
					end
				end
				if #found == 0 then
					return
				end
				panes.jump(found[(step > 0 and before + (on and 1 or 0) or before - 1) % #found + 1])
			end,
		})
	end

	-- Bob, the notes session's Claude: bob_toggle jumps to its pane, and from there
	-- back to the session it came from. A popup can't hold another session's block.
	-- An action, since rex.client.queue only works inside one.
	local bob_return
	rex.action({
		name = "bob_toggle",
		title = "Jump to Bob and back",
		run = function(ctx)
			local bob
			for _, pane in ipairs(panes.all()) do
				if (pane.label or ""):lower() == "bob" then
					bob = pane
					break
				end
			end
			if not bob then
				return
			end
			if ctx.block_id == bob.block_id then
				if bob_return and rex.session.view({ session_id = bob_return }) then
					rex.client.queue("session.select", { session_id = bob_return })
				end
				return
			end
			bob_return = ctx.session_id
			panes.jump(bob)
		end,
	})
end
