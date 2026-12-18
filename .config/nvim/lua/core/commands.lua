vim.api.nvim_create_user_command("CopyBufferPath", function()
	local path = vim.fn.expand("%:p")
	vim.fn.setreg("+", path)
	vim.notify('Copied "' .. path .. '" to the clipboard!')
end, {})

vim.api.nvim_create_user_command("CopyDirectoryPath", function()
	local path = vim.fn.expand("%:p:h")
	vim.fn.setreg("+", path)
	vim.notify('Copied "' .. path .. '" to the clipboard!')
end, {})

vim.api.nvim_create_user_command("RemoveTrailingSpaces", function()
	vim.cmd("% s/\\s\\+$//e")
end, {})

vim.api.nvim_create_user_command("SetSchema", function()
	require("schema-companion").select_schema()
end, {})

local viewer_group = vim.api.nvim_create_augroup("BrowseViewer", { clear = true })
local viewer_job
local function stop_refresh()
	viewer_job = nil
	vim.api.nvim_clear_autocmds({ group = viewer_group })
end

vim.api.nvim_create_user_command("BrowseViewer", function(cmd)
	if cmd.bang then
		stop_refresh()
		return
	end

	local path = vim.fn.expand("%:p")
	if vim.fn.filereadable(path) == 0 then
		return vim.notify("Save the file before previewing it", vim.log.levels.WARN)
	end

	stop_refresh()
	viewer_job = vim.fn.jobstart({ "terminal-browser", "open", "--split", "right", path }, {
		on_exit = function(id, code)
			if code ~= 0 and id == viewer_job then
				stop_refresh()
				vim.notify("Could not open terminal-browser", vim.log.levels.WARN)
			end
		end,
	})
	if viewer_job <= 0 then
		return
	end

	local job = viewer_job
	vim.api.nvim_create_autocmd("BufWritePost", {
		group = viewer_group,
		buffer = 0,
		callback = function(event)
			if event.match ~= path then
				return
			end
			vim.fn.jobstart({ "terminal-browser", "action", "--", "reload" }, {
				on_exit = function(_, code)
					if code ~= 0 and viewer_job == job then
						stop_refresh()
						vim.notify("Browser reload failed; auto-refresh stopped", vim.log.levels.WARN)
					end
				end,
			})
		end,
	})
end, { bang = true, desc = "Preview file and refresh active tab on save (! stops refresh)" })
