local M = {}
local api, fn = vim.api, vim.fn
local icons

local function colors()
  local function hl(group)
    return api.nvim_get_hl(0, { name = group, link = false })
  end
  local normal, fill = hl("Normal"), hl("TabLineFill")
  local active = hl("CursorLine").bg or normal.bg
  api.nvim_set_hl(0, "WorkspaceTree", { fg = hl("Comment").fg, bg = normal.bg, bold = true })
  for _, name in ipairs({ "Current", "Other" }) do
    local bg = name == "Current" and active or fill.bg or normal.bg
    local function set(part, fg)
      api.nvim_set_hl(0, "Workspace" .. name .. part, { fg = fg, bg = bg, bold = true })
    end
    set("", name == "Current" and normal.fg or fill.fg)
    set("Index", hl(name == "Current" and "Function" or "Comment").fg)
    set("Changed", hl("DiagnosticWarn").fg)
    set("Live", hl("String").fg)
  end
end

local programs = {
  claude = "Claude", claud = "Claude", copilot = "Copilot", codex = "Codex", gemini = "Gemini",
  git = "Git", docker = "Docker", kubectl = "kubectl", k9s = "k9s", make = "Make",
  terraform = "Terraform", tofu = "OpenTofu", nvim = "Neovim",
}

local function terminal_name(buf)
  -- Shell titles can contain arguments, repository paths and cluster names.
  local title = (vim.b[buf].term_title or ""):lower():gsub("^term://.-//%d+:", "")
  local command = title:match("^tokview%s+wrap%s+(%S+)") or title:match("^%S+") or ""
  return programs[command:match("[^/]+$")] or "Terminal"
end

local function content(tab)
  local focus = api.nvim_tabpage_get_win(tab)
  local focused = api.nvim_win_get_buf(focus)
  if api.nvim_win_get_config(focus).relative ~= "" or vim.bo[focused].filetype == "NvimTree" then
    focused = vim.t[tab].workspace_focus
  end
  local files, seen, term, modified = {}, {}, nil, false
  for _, win in ipairs(api.nvim_tabpage_list_wins(tab)) do
    if api.nvim_win_get_config(win).relative == "" then
      local buf = api.nvim_win_get_buf(win)
      local bo = vim.bo[buf]
      if bo.buftype == "terminal" then
        if not term or buf == focused then term = buf end
      elseif bo.filetype ~= "NvimTree" and (bo.buftype == "" or bo.buftype == "help") and not seen[buf] then
        seen[buf] = true
        modified = modified or bo.modified
        local name = fn.fnamemodify(api.nvim_buf_get_name(buf), ":t")
        table.insert(files, buf == focused and 1 or #files + 1,
          name == "" and "[No Name]" or fn.strtrans(name))
      end
    end
  end
  return files, term, modified
end

local function fit(text, width)
  if width < 1 then return "" end
  if fn.strdisplaywidth(text) <= width then return text end
  local low, high = 0, width - 1
  while low < high do
    local n = math.ceil((low + high) / 2)
    if fn.strdisplaywidth(fn.strcharpart(text, 0, n, 1)) < width then low = n else high = n - 1 end
  end
  return fn.strcharpart(text, 0, low, 1) .. "…"
end

local function label(tab, index, selected, width)
  local group = selected and "WorkspaceCurrent" or "WorkspaceOther"
  local function color(part)
    return "%#" .. group .. part .. "#"
  end
  local prefix = (selected and "▌" or " ") .. index .. " "
  if width < fn.strdisplaywidth(prefix) + 9 then
    return "%" .. index .. "T" .. color("Index") .. fit(tostring(index), width) .. "%T"
  end
  local files, term, modified = content(tab)
  local space = width - fn.strdisplaywidth(prefix) - 1
  local suffix = ""
  if term then
    local closed = vim.b[term].workspace_exited
    suffix = color(closed and "Index" or "Live") .. (closed and " ×" or " ●")
    space = space - 2
  end
  if modified then
    suffix = color("Changed") .. " ✎" .. suffix
    space = space - 2
  end

  local text = files[1] or (term and "›_ " .. terminal_name(term) or "[No Name]")
  local icon = files[1] and icons and icons.get_icon(files[1])
  if icon and space > 10 then text = icon .. " " .. text end
  if files[1] and term then
    local task = " · " .. terminal_name(term)
    if fn.strdisplaywidth(task) + 5 > space then task = " ›_" end
    space = space - fn.strdisplaywidth(task)
    suffix = color("") .. task .. suffix
  end
  if #files > 1 then
    local extra = " +" .. (#files - 1)
    local pair = text .. " · " .. files[2]
    if #files == 2 and fn.strdisplaywidth(pair) <= space then
      text = pair
    else
      text = fit(text, space - #extra) .. extra
    end
  end
  text = fit(text, space):gsub("%%", "%%%%")
  return "%" .. index .. "T" .. color("Index") .. prefix .. color("") .. text .. suffix .. " %T"
end

local function tree_width()
  for _, win in ipairs(api.nvim_tabpage_list_wins(0)) do
    if vim.bo[api.nvim_win_get_buf(win)].filetype == "NvimTree"
        and api.nvim_win_get_config(win).relative == "" and api.nvim_win_get_position(win)[2] == 0 then
      local width = api.nvim_win_get_width(win) + 1 -- Include the split separator.
      if width < vim.o.columns then return width end
    end
  end
  return 0
end

function M.render()
  local tabs, current = api.nvim_list_tabpages(), fn.tabpagenr()
  local offset = tree_width()
  local header = fit(" Explorer", offset)
  local parts = { "%#WorkspaceTree#" .. header .. string.rep(" ", offset - fn.strdisplaywidth(header)) }
  local available = vim.o.columns - offset
  local count = #tabs
  if count * 17 > available then
    count = math.max(1, math.floor((available - 2) / 17))
  end
  local first = math.max(1, math.min(current - math.floor(count / 2), #tabs - count + 1))
  local last = first + count - 1
  local more = count < #tabs and available >= 19
  local width = math.floor((available - (more and 2 or 0)) / count)
  if more and first > 1 then parts[#parts + 1] = "%#TabLineFill#…" end
  for i = first, last do
    parts[#parts + 1] = label(tabs[i], i, i == current, width)
  end
  if more and last < #tabs then parts[#parts + 1] = "%#TabLineFill#…" end
  return table.concat(parts) .. "%#TabLineFill#"
end

function M.setup()
  icons = package.loaded["nvim-web-devicons"]
  colors()
  local group = api.nvim_create_augroup("WorkspaceTabs", { clear = true })
  api.nvim_create_autocmd("ColorScheme", { group = group, callback = colors })
  api.nvim_create_autocmd({ "WinEnter", "BufEnter" }, {
    group = group,
    callback = function(ev)
      if api.nvim_win_get_config(0).relative == "" and vim.bo[ev.buf].filetype ~= "NvimTree" then
        vim.t.workspace_focus = ev.buf
      end
    end,
  })
  api.nvim_create_autocmd({ "TermOpen", "TermClose", "TermLeave", "TextChangedT", "WinResized", "BufModifiedSet" }, {
    group = group,
    callback = function(ev)
      if ev.event == "TextChangedT" then
        local name = terminal_name(ev.buf)
        if vim.b[ev.buf].workspace_program == name then return end
        vim.b[ev.buf].workspace_program = name
      elseif ev.event == "TermClose" or ev.event == "TermOpen" then
        vim.b[ev.buf].workspace_exited = ev.event == "TermClose"
      end
      vim.schedule(vim.cmd.redrawtabline)
    end,
  })
  vim.o.tabline = "%!v:lua.require'utils.tabline'.render()"
end

return M
