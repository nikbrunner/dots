-- https://www.superlogical.com/rex/docs/reference/lua
-- What each module holds: README.md. Every key binding is in keys.lua.

-- package.path = os.getenv("HOME") .. "/repos/black-atom-industries/helm/lua/?.lua;" .. package.path

-- require("helm").setup({
-- 	popup = false,
-- 	-- side = "cmd+shift+s",
-- 	bin = os.getenv("HOME") .. "/.local/bin/helm-rex",
-- 	bounds = { 0.25, 0.175, 0.6, 0.55 },
-- 	detail_bounds = { 0.15, 0.055, 0.9, 0.55 },
-- })

require("keys")
require("popups")
require("browser")
require("agents")
require("bob_ask")
require("fonts")
require("livery")
require("plannotator.annotate").setup({ keys = false })

rex.plugin({
	name = "livery",
	module = "livery_picker",
})
