local pickers = require("lib.pickers")

if rex.block_type then
	local pick_font = os.getenv("HOME") .. "/repos/nikbrunner/fonts/pick-font"
	local rex_bin = os.getenv("REX_BIN_DIR") or (os.getenv("HOME") .. "/Library/Application Support/com.superlogical.rex/RexServer/Versions/Current/Rex Server.app/Contents/MacOS")
	local env = { PATH = rex_bin .. ":" .. rex.exec.login_path() }

	local function pick(...)
		local r, err = rex.exec({ pick_font, ... }, { env = env })
		if r == nil then
			return nil, err
		end
		if not r.ok then
			return nil, ((r.stdout .. r.stderr):gsub("\n$", ""))
		end
		return ((r.stdout .. r.stderr):gsub("\n$", ""))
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
		for _, font in ipairs(self.state.fonts or {}) do
			local row = { font.title or font.id, font.detail or "" }
			if query == "" or pickers.matches(row, query) then
				rows[#rows + 1] = row
				visible[#visible + 1] = font
				if font.id == keep_id then
					selected = #visible
				end
			end
		end
		self.state.rows = rows
		self.state.visible = visible
		self.state.selected = selected
	end

	rex.block_type({
		name = "nik.fonts.picker",
		title = "Fonts",
		create = function(self)
			local out, err = pick("--items")
			if not out then
				self.state.error = tostring(err)
				return
			end
			local ok, items = pcall(rex.json.decode, out)
			if not ok or not items then
				self.state.error = "could not read the font list"
				return
			end
			local current_id
			for _, item in ipairs(items) do
				if item.detail == "current" then
					current_id = item.id
				end
			end
			self.state.fonts = items
			self.state.filter = ""
			refresh(self, current_id)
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
				body:print(1, 1, "fonts: " .. tostring(self.state.error))
				return
			end
			local rows = self.state.rows or {}
			if #rows == 0 then
				body:print(1, 1, filter ~= "" and "No fonts match" or "No fonts found")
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
				title = "Filter Fonts",
				keys = "/",
				palette = false,
				run = function(self)
					local query = self:input({ title = "Filter fonts" })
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
				title = "Apply Font",
				keys = "enter",
				palette = false,
				run = function(self)
					local font = self.state.visible and self.state.visible[self.state.selected]
					if not font then
						return
					end
					local out, err = pick(font.id)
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
		name = "fonts",
		module = "blocks.fonts",
	})
	rex.action({
		name = "pick_font",
		title = "Pick Font",
		keywords = "font typeface ghostty zed block",
		run = function(ctx)
			rex.session.new_layer({
				session_id = ctx.session_id,
				bounds = { 0.35, 0.25, 0.3, 0.5 },
				focus = true,
				layout = rex.layout.block({
					flavor = "nik.fonts.picker",
					label = "fonts",
				}),
			})
		end,
	})
end
