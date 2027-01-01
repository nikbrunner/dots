local pickers = require("lib.pickers")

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

	local function refresh(self, keep_id)
		local query = (self.state.filter or ""):lower()
		local rows, visible, selected = {}, {}, 1
		for _, theme in ipairs(self.state.themes or {}) do
			local subtitle = theme.subtitle
			if theme.id == self.state.active_id then
				subtitle = subtitle .. "  · active"
			end
			local row = { theme.id, subtitle }
			if query == "" or pickers.matches(row, query) then
				rows[#rows + 1] = row
				visible[#visible + 1] = theme
				if theme.id == keep_id then
					selected = #visible
				end
			end
		end
		self.state.rows = rows
		self.state.visible = visible
		self.state.selected = selected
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
			self.state.themes = items
			self.state.active_id = active
			self.state.filter = ""
			refresh(self, active)
		end,
		draw = function(self, frame)
			local filter = self.state.filter or ""
			frame:row(frame.height):hints({
				{ key = "j", label = "down" },
				{ key = "k", label = "up" },
				{ key = "/", label = filter ~= "" and ("filter: " .. filter) or "filter" },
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
				body:print(1, 1, filter ~= "" and "No themes match" or "No themes found")
				return
			end
			body:list({
				items = rows,
				columns = { "auto", "auto" },
				selected = self.state.selected,
			})
		end,
		methods = {
			down = {
				title = "Move Down",
				keys = { "j", "down" },
				palette = false,
				run = function(self)
					move(self, 1)
				end,
			},
			up = {
				title = "Move Up",
				keys = { "k", "up" },
				palette = false,
				run = function(self)
					move(self, -1)
				end,
			},
			filter = {
				title = "Filter Themes",
				keys = "/",
				palette = false,
				run = function(self)
					local query = self:input({ title = "Filter themes" })
					if query == nil then
						return
					end
					local current = self.state.visible and self.state.visible[self.state.selected]
					self.state.filter = query
					refresh(self, current and current.id)
					self:redraw()
				end,
			},
			apply = {
				title = "Apply Theme",
				keys = "enter",
				palette = false,
				run = function(self)
					local theme = self.state.visible and self.state.visible[self.state.selected]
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
			},
			close = {
				title = "Close",
				keys = { "q", "escape" },
				palette = false,
				run = function(self)
					self:close()
				end,
			},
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
