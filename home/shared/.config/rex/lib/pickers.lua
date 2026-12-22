local M = {}

function M.matches(row, query)
	local needle = query:lower()
	for _, cell in ipairs(row) do
		if tostring(cell):lower():find(needle, 1, true) then
			return true
		end
	end
	return false
end

return M
