if rex.block_type then
	local config_path = os.getenv("HOME") .. "/.config/black-atom/livery/config.json"
	local env = { PATH = rex.exec.login_path() }

	local function livery(...)
		local r, err = rex.exec({ "livery", ... }, { env = env })
		if r == nil then
			return nil, err
		end
		if not r.ok then
			return nil, r.stderr:gsub("\n$", "")
		end
		return r.stdout
	end

	-- `livery list` prints each collection as an upper-case line, then its themes
	-- indented by two spaces, each ending in the theme's tonal.
	local function themes()
		local out, err = livery("list")
		if not out then
			return nil, err
		end
		local items, collection = {}, ""
		for line in out:gmatch("[^\n]+") do
			local key, tonal = line:match("^%s%s(%S+)%s+%((%a+)%)$")
			if key then
				items[#items + 1] = {
					id = key,
					subtitle = collection .. " · " .. tonal,
				}
			elseif line ~= "" then
				collection = line
			end
		end
		return items
	end

	local function active_theme()
		local file = io.open(config_path)
		if not file then
			return nil
		end
		local data = file:read("*a")
		file:close()
		local ok, settings = pcall(rex.json.decode, data)
		if ok and settings then
			return settings.active_theme
		end
	end

	local function move(self, delta)
		local count = #(self.state.rows or {})
		if count == 0 then
			return
		end
		self.state.selected = math.max(1, math.min(count, (self.state.selected or 1) + delta))
		self:redraw()
	end

	rex.block_type({
		name = "nik.livery.picker",
		title = "Livery",
		create = function(self)
			local items, err = themes()
			if not items then
				self.state.error = tostring(err)
				return
			end
			local active = active_theme()
			local rows, selected = {}, 1
			for i, item in ipairs(items) do
				local subtitle = item.subtitle
				if item.id == active then
					selected = i
					subtitle = subtitle .. "  · active"
				end
				rows[#rows + 1] = { item.id, subtitle }
			end
			self.state.themes = items
			self.state.rows = rows
			self.state.selected = selected
		end,
		draw = function(self, frame)
			frame:row(frame.height):hints({
				{ key = "j", label = "down" },
				{ key = "k", label = "up" },
				{ key = "enter", label = "apply" },
				{ key = "q", label = "close" },
			})
			local body = frame:cut_bottom(1)
			if self.state.error then
				body:print(1, 1, "livery: " .. tostring(self.state.error))
				return
			end
			local rows = self.state.rows or {}
			if #rows == 0 then
				body:print(1, 1, "No themes found")
				return
			end
			body:list({
				items = rows,
				columns = { "auto", "auto" },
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
			enter = function(self)
				local theme = self.state.themes and self.state.themes[self.state.selected]
				if not theme then
					return
				end
				local out, err = livery("apply", theme.id)
				if not out then
					self.state.error = tostring(err)
					self:redraw()
					return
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
		name = "livery",
		module = "blocks.livery",
	})
	rex.action({
		name = "pick_livery",
		title = "Pick Livery",
		keywords = "theme colour color appearance black atom",
		run = function(ctx)
			rex.session.new_layer({
				session_id = ctx.session_id,
				bounds = { 0.3, 0.2, 0.4, 0.6 },
				focus = true,
				layout = rex.layout.block({
					flavor = "nik.livery.picker",
					label = "livery",
				}),
			})
		end,
	})
end
