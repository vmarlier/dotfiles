-- Run by install.sh with nvim -l, without sourcing the interactive init.lua.
assert(vim.fn.has("nvim-0.12") == 1, "Neovim 0.12 or newer is required")
local cli = vim.system({ "tree-sitter", "--version" }, { text = true }):wait()
local version = cli.code == 0 and vim.version.parse(cli.stdout, { strict = false })
assert(version and vim.version.ge(version, "0.26.1"), "tree-sitter CLI 0.26.1 or newer is required")
local config = vim.fn.stdpath("config")
assert(vim.uv.fs_realpath(config) == vim.uv.fs_realpath(vim.fs.dirname(arg[0])),
  "Neovim config does not point at the reviewed checkout")
vim.opt.rtp:prepend(config)
vim.go.loadplugins = true
require("config.bootstrap")

-- Reuse the plugin specs and native builds, not UI startup or async :TSUpdate.
local specs, parsers = {}
for _, path in ipairs(vim.fn.globpath(config, "lua/plugins/*.lua", false, true)) do
  for _, spec in ipairs(dofile(path)) do
    if spec[1] == "nvim-treesitter/nvim-treesitter" then
      parsers = spec.opts.install
      spec.build = false
    end
    spec.lazy, spec.init, spec.config, spec.opts = true, nil, nil, nil
    specs[#specs + 1] = spec
  end
end
assert(parsers and #parsers > 0, "Missing Tree-sitter parser declarations")

local lazy = require("lazy")
lazy.setup({
  spec = specs,
  defaults = { lazy = true },
  local_spec = false,
  install = { missing = true },
  checker = { enabled = false },
  change_detection = { enabled = false },
})
for _, plugin in ipairs(lazy.plugins()) do
  assert(plugin._.installed and not require("lazy.core.plugin").has_errors(plugin),
    "Failed to install or build " .. plugin.name)
end

-- Mason can be a top-level spec or a configured dependency.
lazy.load({ plugins = { "mason.nvim", "nvim-treesitter" } })
local mason = require("mason")
if not mason.has_setup then
  mason.setup({ PATH = "append" })
end
local registry = require("mason-registry")
local missing = {}
for _, entry in ipairs(arg) do
  local package_name = assert(entry:match("^([^:]+):"))
  if not registry.is_installed(package_name) then
    missing[#missing + 1] = package_name
  end
end
if #missing > 0 then
  vim.cmd.MasonInstall(unpack(missing))
end
for _, entry in ipairs(arg) do
  local bin = vim.fn.stdpath("data") .. "/mason/bin/" .. entry:match(":(.+)$")
  assert(vim.fn.executable(bin) == 1, "Missing Mason executable: " .. bin)
end

-- Python would otherwise be installed on the first FileType event.
table.insert(parsers, "python")
local ts = require("nvim-treesitter")
assert(ts.install(parsers):wait(300000), "Tree-sitter installation failed")
for _, lang in ipairs(parsers) do
  assert(vim.treesitter.language.add(lang), "Cannot load Tree-sitter parser: " .. lang)
end
