-- Git status UI (black-atom-industries/iter.nvim), loaded from the local checkout.

-- Sourced at startup so `nvim iter://review` finds iter's BufReadCmd.
local checkout = vim.fn.expand("~/repos/black-atom-industries/iter.nvim/")
local cwd = vim.fn.getcwd()

-- Started from a worktree of iter, run that worktree's code.
local worktree = cwd:match("^(.*/iter%.nvim%.worktrees/[^/]+)")
if worktree then
	checkout = worktree
elseif vim.fs.basename(cwd):match("^iter%.nvim%-") then
	checkout = cwd
end

vim.opt.rtp:prepend(checkout)
-- rtp is extended after startup sourced plugin/, so source iter's command file by hand
vim.cmd.runtime("plugin/iter.lua")

_G.PaddedStatuscolumn = function()
	return require("black-atom.gutter").pad(require("iter").statuscolumn())
end

-- Set during startup: the option only reaches windows created after it, so
-- deferring it leaves the splits of a restored session without it.
vim.o.statuscolumn = "%!v:lua.PaddedStatuscolumn()"

Edit.later(function()
	-- vim.pack.add({ "https://github.com/barrettruth/diffs.nvim" })

	local iter = require("iter")

	iter.setup({ diff = { layout = "auto" }, export = { clear = "always" } })

	local map = vim.keymap.set

	map("n", "<leader>ce", function()
		iter.status()
	end, { desc = "[C]hange [E]xplorer (iter)" })

	map("n", "<leader>wm", function()
		iter.status()
	end, { desc = "[W]orkspace [M]odified (iter)" })

	-- stylua: ignore start
	map({ "n", "x" }, "<leader>ia", function() iter.annotate() end,                     { desc = "[A]nnotate line or selection" })
	map("n",          "<leader>if", function() iter.annotate({ scope = "file" }) end,   { desc = "Annotate [F]ile" })
	map("n",          "<leader>ir", function() iter.annotate({ scope = "review" }) end, { desc = "Annotate [R]eview" })
	map("n",          "<leader>il", iter.sidebar,                                       { desc = "[L]ist annotations" })
	map("n",          "<leader>iy", iter.yank,                                          { desc = "[Y]ank annotations" })
	map("n",          "<leader>ix", iter.clear,                                         { desc = "Clear all annotations" })
	map("n",          "]a",          iter.next_annotation,                               { desc = "Next annotation" })
	map("n",          "[a",          iter.prev_annotation,                               { desc = "Previous annotation" })
	-- stylua: ignore end
end)
