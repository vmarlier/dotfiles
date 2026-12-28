-- Project dashboard and tool launcher for Rex.
-- Replaces the Neovim starter: one Rex session per project, tools as tabs.
-- Actions: `dashboard` (pick a project or tool) and `launch` (open a tool here).
local home = os.getenv("HOME")
local shell = "com.superlogical.terminal.shell"
local terminal = "com.superlogical.terminal"

local pleo = home .. "/Git/pleo"

-- Keep in step with the owner's project list; sections mirror the old dashboard.
local static_projects = {
  { name = "0. dotfiles",         path = home .. "/Git/valentin.marlier/dotfiles",            section = "vmarlier" },
  { name = "miniature-fiesta",    path = home .. "/Git/valentin.marlier/miniature-fiesta",    section = "vmarlier" },
  { name = "flowState",           path = home .. "/Git/valentin.marlier/Go/FlowState",        section = "vmarlier" },
  { name = "oreDb",               path = home .. "/Git/valentin.marlier/Go/OreDB",            section = "vmarlier" },
  { name = "pulseLog",            path = home .. "/Git/valentin.marlier/Go/PulseLog",         section = "vmarlier" },
  { name = "labo alloy pipeline", path = home .. "/Git/valentin.marlier/labo-alloy-pipeline", section = "vmarlier" },
  { name = "homio",               path = home .. "/Git/side/homio",                           section = "Side" },
  { name = "HTTP Client",         path = home .. "/Git/valentin.marlier/http-client",         section = "Tools" },
}

-- Each tool opens as a tab. `command` is nil for a plain shell.
local tools = {
  { id = "shell",    title = "Shell",       icon = "terminal", command = nil },
  { id = "claude",   title = "Claude Code", icon = "code",     command = { "claude" } },
  { id = "copilot",  title = "Copilot CLI", icon = "code",     command = { "copilot" } },
  { id = "opencode", title = "OpenCode",    icon = "code",     command = { "opencode" } },
  { id = "nvim",     title = "Neovim",      icon = "document", command = { "nvim" } },
}

local function tilde(path)
  if path:sub(1, #home) == home then return "~" .. path:sub(#home + 1) end
  return path
end

local function list_dirs(base, pattern)
  local r = rex.exec({ "find", base, "-mindepth", "1", "-maxdepth", "1", "-type", "d", "-name", pattern })
  if r == nil or not r.ok then return {} end
  local dirs = {}
  for line in r.stdout:gmatch("[^\n]+") do dirs[#dirs + 1] = line end
  table.sort(dirs)
  return dirs
end

local function projects()
  local list = {}
  for _, p in ipairs(static_projects) do list[#list + 1] = p end

  for _, dir in ipairs(list_dirs(pleo, "*")) do
    local name = dir:match("([^/]+)$")
    if not name:match("^worktree__") then
      list[#list + 1] = { name = name, path = dir, section = "Pleo" }
    end
  end
  for _, dir in ipairs(list_dirs(pleo, "worktree__*")) do
    local name = dir:match("([^/]+)$"):gsub("^worktree__", ""):gsub("__", "/")
    list[#list + 1] = { name = name, path = dir, section = "Worktree's" }
  end
  return list
end

local function session_by_label(label)
  local res = rex.call("session.list")
  for _, s in ipairs(res and res.sessions or {}) do
    if s.label == label then return s.session_id end
  end
end

local function shell_layout(cwd, command, label, env)
  return rex.layout.block{
    flavor = shell,
    label = label,
    options = { cwd = cwd, command = command, env = env },
  }
end

-- Switch to the project's session, creating it with a shell tab on first use.
local function open_project(project)
  local id = session_by_label(project.name)
  if id == nil then
    local created, err = rex.call("session.create", {
      label = project.name,
      initial_windows = {
        { window_label = "Shell", layout = shell_layout(project.path) },
      },
    })
    if created == nil then error("cannot create session: " .. tostring(err), 0) end
    id = created.session_id
  end
  rex.client.queue("session.select", { session_id = id })
  return id
end

local function file_url_to_path(url)
  local path = url and url:match("^file://[^/]*(/.*)$")
  if path == nil then return nil end
  return (path:gsub("%%(%x%x)", function(h) return string.char(tonumber(h, 16)) end))
end

local function current_dir(ctx)
  local ok, res = pcall(rex.block.call, terminal, "pwd", { block_id = ctx.block_id })
  return ok and res and file_url_to_path(res.pwd) or home
end

local placements = {
  { id = "tab",   title = "New tab",         subtitle = "Own tab in this session", icon = "plus" },
  { id = "right", title = "Split right",     subtitle = "Pane beside the current one", icon = "plus" },
  { id = "below", title = "Split below",     subtitle = "Pane under the current one", icon = "plus" },
}

local function find(list, id)
  for _, item in ipairs(list) do
    if item.id == id then return item end
  end
end

local function open_tool(tool, placement, ctx)
  local layout = shell_layout(current_dir(ctx), tool.command)
  local res, err
  if placement == "tab" then
    res, err = rex.session.new_window{ window_label = tool.title, layout = layout }
  else
    res, err = rex.session.new_split{
      anchor_id = ctx.block_id,
      direction = placement == "right" and "horizontal" or "vertical",
      side = "after",
      focus = true,
      layout = layout,
    }
  end
  if res == nil then error("cannot open " .. tool.title .. ": " .. tostring(err), 0) end
end

-- Ask for a tool, then where to put it, unless the caller already chose.
local function launch(ctx, args)
  local tool_id = args.tool
  if tool_id == nil then
    local items = {}
    for _, t in ipairs(tools) do
      items[#items + 1] = { id = t.id, title = t.title, icon = t.icon,
                            subtitle = t.command and t.command[1] or "login shell" }
    end
    tool_id = rex.ui.pick{
      title = "Open tool in " .. tilde(current_dir(ctx)),
      placeholder = "Filter tools",
      items = items,
    }
    if tool_id == nil then return end
  end
  local tool = find(tools, tool_id)
  if tool == nil then error("unknown tool: " .. tool_id, 0) end

  local placement = args.placement
  if placement == nil then
    placement = rex.ui.pick{ title = tool.title .. " where?", items = placements }
    if placement == nil then return end
  end
  if find(placements, placement) == nil then error("unknown placement: " .. placement, 0) end
  open_tool(tool, placement, ctx)
end

local function dashboard(ctx, args)
  local by_id, items = {}, {}
  local open = {}
  for _, s in ipairs((rex.call("session.list") or {}).sessions or {}) do open[s.label] = true end

  items[#items + 1] = { id = "action:launch", title = "Open a tool…", subtitle = "Shell, agents, Neovim in a tab or pane", icon = "terminal" }

  local icons = { Tools = "gear", ["Worktree's"] = "branch" }
  for _, p in ipairs(projects()) do
    by_id["project:" .. p.path] = p
    items[#items + 1] = {
      id = "project:" .. p.path,
      title = p.name,
      subtitle = p.section,
      icon = icons[p.section] or "folder",
      detail = open[p.name] and "● open" or nil,
    }
  end

  local choice = args.project and ("project:" .. args.project)
  if choice == nil then
    choice = rex.ui.pick{ title = "Dashboard", placeholder = "Filter projects and tools", items = items }
  end
  if choice == nil then return end

  if choice == "action:launch" then return launch(ctx, {}) end

  local project = by_id[choice]
  if project == nil then error("unknown project: " .. tostring(args.project), 0) end
  return { session_id = open_project(project) }
end

rex.action{
  name = "dashboard",
  title = "Dashboard: Projects and Tools",
  description = "Pick a project (one session each) or open a tool",
  keywords = "project session switch workspace",
  args = { project = "string?" },
  run = dashboard,
}

rex.action{
  name = "launch",
  title = "Launch Tool Here…",
  description = "Open a shell, agent CLI or Neovim in a new tab or pane of this session",
  keywords = "shell claude copilot opencode nvim agent split pane tab",
  args = { tool = "string?", placement = "string?" },
  run = launch,
}

-- Session/tab switcher in Rex's own palette, the curated counterpart of Cmd+K:
-- every tab of every open session, current session first. Starting a project
-- session is left to the rexdash TUI (Cmd+Shift+P).
-- The server's PATH has no `rex`, so call the binary bundled with the server.
local rex_bin = home .. "/Library/Application Support/com.superlogical.rex/RexServer/Versions/Current/Rex Server.app/Contents/MacOS/rex"

local function inspect_session(id)
  local r = rex.exec({ rex_bin, "session", "inspect", id, "--json" })
  if r == nil or not r.ok then return nil end
  return rex.json.decode(r.stdout)
end

local function switch(ctx)
  local listed = (rex.call("session.list") or {}).sessions or {}
  local ok, here = pcall(rex.session.view, {})
  local current = ok and here and here.session_id or nil
  table.sort(listed, function(a, b)
    if (a.session_id == current) ~= (b.session_id == current) then return a.session_id == current end
    return false
  end)

  local items, targets = {}, {}
  for _, s in ipairs(listed) do
    local info = inspect_session(s.session_id)
    local windows = info and info.windows or {}
    for i, w in ipairs(windows) do
      local id = "window:" .. w.window_id
      targets[id] = { session_id = s.session_id, window_id = w.window_id }
      local name = w.label:match("^Window %x+$") and ("Tab " .. i) or w.label
      local detail
      if w.window_id == info.active_window_id then
        detail = s.session_id == current and "● here" or "● active"
      end
      items[#items + 1] = {
        id = id,
        title = s.label,
        subtitle = #windows > 1 and (name .. " · " .. i .. " of " .. #windows) or "Session",
        icon = "terminal",
        detail = detail,
      }
    end
  end

  -- Tools opened next to the pane you are in, like Cmd+D and Cmd+Shift+D.
  local where = {
    { id = "right", subtitle = "Pane to the right" },
    { id = "below", subtitle = "Pane below" },
    { id = "tab",   subtitle = "New tab in this session" },
  }
  for _, t in ipairs(tools) do
    for _, w in ipairs(where) do
      items[#items + 1] = {
        id = "tool:" .. t.id .. ":" .. w.id,
        title = t.title,
        subtitle = w.subtitle,
        icon = w.id == "tab" and "plus" or t.icon,
      }
    end
  end

  local choice = rex.ui.pick{ title = "Switch", placeholder = "Filter sessions, tabs and tools", items = items }
  if choice == nil then return end
  if targets[choice] then
    rex.client.queue("session.select", targets[choice])
    return
  end
  local tool_id, placement = choice:match("^tool:(%w+):(%w+)$")
  local tool = tool_id and find(tools, tool_id)
  if tool then open_tool(tool, placement, ctx) end
end

rex.action{
  name = "switch",
  title = "Switch Session or Tab…",
  description = "Go to any tab of any open session",
  keywords = "session tab window switch go",
  run = switch,
}

-- Open the rexdash TUI in a floating layer of the current window and focus it.
-- A second press closes the layer. `view` is "projects" or "windows".
rex.action{
  name = "dashboard_tui",
  title = "Dashboard: Open TUI",
  args = { view = "string?" },
  description = "Floating project dashboard (rexdash)",
  keywords = "project session rexdash tui float",
  run = function(ctx, args)
    local view = rex.session.view{}
    for _, w in ipairs(view and view.windows or {}) do
      for _, layer in ipairs(w.layers or {}) do
        for _, b in ipairs(layer.blocks or {}) do
          if layer.kind ~= "tiled" and b.label == "rexdash" then
            rex.session.close_layer{ layer_id = layer.layer_id }
            return
          end
        end
      end
    end
    local res, err = rex.session.new_layer{
      bounds = { 0.1, 0.1, 0.8, 0.8 },
      focus = true,
      layout = shell_layout(home, { "rexdash" }, "rexdash", { REXDASH_ANCHOR = ctx.block_id, REXDASH_VIEW = (args and args.view) or "projects" }),
    }
    if res == nil then error("cannot open rexdash: " .. tostring(err), 0) end
  end,
}

rex.bind("cmd+shift+p", "dashboard_tui", { view = "projects" })
rex.bind("cmd+shift+o", "switch")
rex.bind("cmd+shift+l", "launch")
-- Quick shells without the pickers.
rex.bind("ctrl+cmd+t", "launch", { tool = "shell", placement = "tab" })
rex.bind("ctrl+cmd+r", "launch", { tool = "shell", placement = "right" })
rex.bind("ctrl+cmd+d", "launch", { tool = "shell", placement = "below" })
