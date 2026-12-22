local panes = require("lib.panes")

rex.action({
	name = "file_browser",
	title = "File Browser",
	keywords = "file browser explorer folder",
	run = function(ctx)
		rex.session.new_split({
			session_id = ctx.session_id,
			anchor_id = ctx.block_id,
			direction = "horizontal",
			side = "after",
			focus = true,
			layout = rex.layout.block({
				flavor = "com.superlogical.fs.browser",
				label = "files",
				options = {
					working_dir = panes.cwd(ctx.block_id),
				},
			}),
		})
	end,
})
