-- Apply a Black Atom theme from the palette, instead of `livery apply`'s own
-- picker in a popup. The server's PATH lacks the login shell's directories, so
-- `livery` and the `nvim` it calls to reload running instances use the login PATH.
local env = { PATH = rex.exec.login_path() }

local config = os.getenv("HOME") .. "/.config/black-atom/livery/config.json"

local function livery(...)
	local r, err = rex.exec({ "livery", ... }, { env = env })
	if r == nil then
		error("livery: " .. err, 0)
	end
	if not r.ok then
		error("livery: " .. r.stderr:gsub("\n$", ""), 0)
	end
	return r.stdout
end

-- `livery list` prints each collection as an upper-case line, then its themes
-- indented by two spaces, each ending in the theme's tonal.
local function themes()
	local items, collection = {}, ""
	for line in livery("list"):gmatch("[^\n]+") do
		local key, tonal = line:match("^%s%s(%S+)%s+%((%a+)%)$")
		if key then
			items[#items + 1] = { id = key, title = key, subtitle = collection .. " · " .. tonal }
		elseif line ~= "" then
			collection = line
		end
	end
	return items
end

-- Livery keeps the theme it applied last in its config, so the picker can mark it.
local function active_theme()
	local file = io.open(config)
	if not file then
		return nil
	end
	local settings = rex.json.decode(file:read("*a"))
	file:close()
	return settings and settings.active_theme
end

rex.action({
	name = "open_livery_picker",
	title = "Livery: Open Picker",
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

rex.action({
	name = "livery_apply",
	title = "Livery: Apply Theme…",
	keywords = "theme colour color appearance black atom",
	run = function()
		local active = active_theme()
		local items = themes()
		for _, item in ipairs(items) do
			if item.id == active then
				item.detail = "active"
			end
		end

		local theme, reason, detail = rex.ui.pick({
			title = "Apply theme",
			placeholder = "Filter themes",
			items = items,
		})
		if theme == nil then
			if reason == "cancelled" or reason == "timeout" then
				return
			end
			error("livery_apply: " .. reason .. " " .. (detail or ""), 0)
		end

		livery("apply", theme)
	end,
})
