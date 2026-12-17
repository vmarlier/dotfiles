-----------------------------------
-- Maintainer: Valentin Marlier  --
-----------------------------------
local M = {}

function M.create_worktree_context()
  local repo_dir = vim.fn.fnamemodify(vim.fn.getcwd(), ":t")

  -- 2. Ask for the purpose
  local purpose = vim.fn.input("Worktree purpose: ")
  if purpose == "" then return end

  -- 3. Construct the directory name: worktree__repo__purpose
  local worktree_name = "worktree__" .. repo_dir .. "__" .. purpose
  local target_path = "../" .. worktree_name

  -- 4. Execute git command
  local cmd = string.format("git worktree add %s -b %s", target_path, purpose)
  local output = vim.fn.system(cmd)
  print(output)

  -- 5. Optional: Automatically jump to it
  if vim.v.shell_error == 0 then
    vim.cmd("cd " .. target_path)
    vim.notify("Switched to context: " .. purpose)
  end
end

local function git(cwd, ...)
  local result = vim.system({ "git", "--no-optional-locks", "-C", cwd, ... }):wait()
  if result.code == 0 then return result.stdout or "" end
  return nil, vim.trim(result.stderr or "Git command failed")
end

local function contexts(cwd)
  local output, err = git(cwd, "worktree", "list", "--porcelain", "-z")
  if not output then
    vim.notify("Cannot list worktrees: " .. err, vim.log.levels.ERROR)
    return
  end

  local records, main = {}, nil
  -- Git lists the main worktree first. NUL delimiters preserve paths verbatim.
  for i, record in ipairs(vim.split(output, "\0\0", { plain = true, trimempty = true })) do
    local path = record:match("^worktree ([^%z]+)")
    if not path then
      vim.notify("Cannot read Git worktree list", vim.log.levels.ERROR)
      return
    end
    if i == 1 then main = path end
    records[path] = record
  end
  return records, main
end

local function skip_reason(path, record, main)
  if path == main then return "main worktree" end
  if not vim.fs.basename(path):match("^worktree__.+__.+$") then return "other name" end
  if record:find("\0locked", 1, true) then return "locked" end
  if record:find("\0prunable", 1, true) then return "unavailable" end
  local cwd = vim.fn.getcwd()
  if vim.fs.relpath(path, vim.uv.fs_realpath(cwd) or cwd) then return "current" end
  for _, buf in ipairs(vim.fn.getbufinfo({ bufmodified = 1 })) do
    if buf.name ~= "" and vim.fs.relpath(path, buf.name) then return "unsaved buffer" end
  end

  local status = git(path, "status", "--porcelain=v1", "--untracked-files=normal", "--ignore-submodules=none")
  if not status then return "status unknown" end
  if status ~= "" then return "dirty" end
end

local function remove_selected(cwd, records, targets)
  local paths = vim.tbl_map(function(item) return vim.fn.strtrans(item.path) end, targets)
  local prompt = ("Remove %d worktree(s)? Branches stay; ignored files may be deleted.\n"):format(#paths)
      .. table.concat(paths, "\n")
  if vim.fn.confirm(prompt, "&Cancel\n&Remove", 1) ~= 2 then return end

  -- Never expand the selection or act on a stale branch/HEAD after the preview.
  local current, main = contexts(cwd)
  if not current then return end
  local removed, skipped = 0, {}
  for _, item in ipairs(targets) do
    local path = item.path
    local reason
    if current[path] ~= records[path] then
      reason = "worktree changed"
    else
      reason = skip_reason(path, current[path], main)
    end
    if not reason then
      local ok, err = git(cwd, "worktree", "remove", "--", path)
      if ok then
        removed = removed + 1
      else
        reason = err
      end
    end
    if reason then table.insert(skipped, vim.fn.strtrans(path) .. ": " .. reason) end
  end

  local summary = ("Removed %d worktree(s), skipped %d"):format(removed, #skipped)
  if #skipped > 0 then
    vim.notify(summary .. "\n" .. table.concat(skipped, "\n"), vim.log.levels.WARN)
  else
    vim.notify(summary)
  end
  if removed > 0 and vim.bo.filetype == "ministarter" then
    require("mini.starter").refresh()
  end
end

function M.cleanup_all_worktrees()
  if vim.fn.executable("git") ~= 1 then
    vim.notify("Git is not installed or not in PATH", vim.log.levels.ERROR)
    return
  end
  local cwd = vim.fn.getcwd()
  local records, main = contexts(cwd)
  if not records then return end
  if not main then
    vim.notify("Git returned an empty worktree list", vim.log.levels.WARN)
    return
  end

  local items, paths, eligible = {}, vim.tbl_keys(records), 0
  table.sort(paths)
  for _, path in ipairs(paths) do
    local reason = skip_reason(path, records[path], main)
    if not reason then eligible = eligible + 1 end
    local name = vim.fs.basename(path):gsub("^worktree__", ""):gsub("__", "/")
    table.insert(items, { text = vim.fn.strtrans(name .. "  " .. path), path = path, reason = reason })
  end
  local title = "Worktree cleanup | Tab: mark  Ctrl-A: all  Enter: review"
  if eligible == 0 then
    title = (#paths == 1 and "No linked worktrees" or "No eligible worktrees") .. " | Enter: close"
  end
  Snacks.picker.pick({
    title = title,
    layout = "select",
    auto_confirm = false,
    items = items,
    formatters = { selected = { show_always = true } },
    format = function(item)
      local label = item.reason and ("Skip: " .. item.reason) or "Clean"
      return { { ("%-22s"):format(label), item.reason and "Comment" or "DiagnosticOk" }, { item.text } }
    end,
    confirm = function(picker)
      if eligible == 0 then
        picker:close()
        return
      end
      local targets = vim.tbl_filter(function(item) return not item.reason end, picker:selected({ fallback = true }))
      if #targets == 0 then
        vim.notify("Select a clean worktree to remove", vim.log.levels.WARN)
        return
      end
      picker:close()
      vim.schedule(function() remove_selected(cwd, records, targets) end)
    end,
  })
end

return M
