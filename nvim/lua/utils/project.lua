local M = {}

local function close_overlay()
  if vim.bo.filetype == "ministarter" and vim.api.nvim_win_get_config(0).relative ~= "" then
    vim.api.nvim_win_close(0, false)
    return true
  end
  return false
end

function M.open(path)
  local ok, err = pcall(vim.api.nvim_set_current_dir, path)
  if not ok then
    vim.notify("Cannot open project: " .. err, vim.log.levels.ERROR)
    return
  end
  if vim.bo.filetype == "ministarter" and not close_overlay() then
    require("mini.starter").close()
  end
  require("nvim-tree.api").tree.open({ path = path })
end

function M.dashboard()
  local starter = require("mini.starter")
  if vim.bo.filetype == "ministarter" then
    starter.refresh()
    return
  end

  local buf = vim.api.nvim_create_buf(false, true)
  local scale = 0.856
  local width = math.max(1, math.floor(vim.o.columns * scale))
  local height = math.max(1, math.floor((vim.o.lines - vim.o.cmdheight) * scale))
  vim.api.nvim_open_win(buf, true, {
    relative = "editor",
    width = width,
    height = height,
    col = math.floor((vim.o.columns - width) / 2),
    row = math.floor((vim.o.lines - vim.o.cmdheight - height) / 2),
    border = "rounded",
    title = " Projects ",
    title_pos = "center",
  })
  starter.open(buf)
  vim.keymap.set("n", "<Esc>", close_overlay, { buffer = buf, desc = "Return to project" })
  vim.keymap.set("n", "<C-c>", close_overlay, { buffer = buf, desc = "Return to project" })
end

function M.new_file()
  close_overlay()
  vim.cmd.enew()
end

return M
