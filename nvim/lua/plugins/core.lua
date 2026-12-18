-----------------------------------
-- Maintainer: Valentin Marlier  --
-----------------------------------
-- Core plugins
local project = require("utils.project")

return {
  { -- Starter screen with dynamic repository detection
    "echasnovski/mini.starter",
    version = "*",
    opts = function()
      local starter    = require('mini.starter')
      local expand     = require("utils.expand")

      local repo_path = "~/Git/pleo"

      local function create_repo_action(path)
        return function()
          project.open(path)
        end
      end

      local function generate_repositories_items(base_path, section_name)
        local items = {}
        local expanded_path = expand.path(base_path)

        local dirs = vim.fn.glob(expanded_path .. "/*", false, true)

        for _, dir in ipairs(dirs) do
          if vim.fn.isdirectory(dir) == 1 then
            local repo_name = vim.fn.fnamemodify(dir, ":t")

            if repo_name and repo_name ~= "" and not repo_name:match("^worktree__") then
              table.insert(items, {
                name = repo_name,
                action = create_repo_action(dir),
                section = section_name,
              })
            end
          end
        end
        return items
      end

      local function generate_worktrees_items(base_path, section_name)
        local items = {}
        local expanded_path = expand.path(base_path)
        local dirs = vim.fn.glob(expanded_path .. "/worktree__*", false, true)

        for _, dir in ipairs(dirs) do
          if vim.fn.isdirectory(dir) == 1 then
            local repo_name = vim.fn.fnamemodify(dir, ":t")
            local display_name = repo_name:gsub("^worktree__", ""):gsub("__", "/")

            table.insert(items, {
              name = display_name,
              action = create_repo_action(dir),
              section = section_name,
            })
          end
        end
        return items
      end

      -- Static personal project items
      -- Prefix them with a number to mark a difference
      local personal_items = {
        {
          name = "0. dotfiles",
          action = create_repo_action(expand.path("~/Git/valentin.marlier/dotfiles")),
          section = "vmarlier"
        },
        {
          name = "miniature-fiesta",
          action = create_repo_action(expand.path("~/Git/valentin.marlier/miniature-fiesta")),
          section = "vmarlier"
        },
        {
          name = "flowState",
          action = create_repo_action(expand.path("~/Git/valentin.marlier/Go/FlowState")),
          section = "vmarlier"
        },
        {
          name = "oreDb",
          action = create_repo_action(expand.path("~/Git/valentin.marlier/Go/OreDB")),
          section = "vmarlier"
        },
        {
          name = "pulseLog",
          action = create_repo_action(expand.path("~/Git/valentin.marlier/Go/PulseLog")),
          section = "vmarlier"
        },
        {
          name = "labo alloy pipeline",
          action = create_repo_action(expand.path("~/Git/valentin.marlier/labo-alloy-pipeline")),
          section = "vmarlier"
        },
        {
          name = "homio",
          action = create_repo_action(expand.path("~/Git/side/homio")),
          section = "Side"
        },
      }

      local tools = {
        {
          name = "HTTP Client",
          action = create_repo_action(expand.path("~/Git/valentin.marlier/http-client")),
          section = "Tools"
        }
      }

      local action_items = {
        { name = "Lazy",          action = "Lazy",           section = "Actions" },
        { name = "Mason",         action = "Mason",          section = "Actions" },
        { name = "Edit New file", action = project.new_file, section = "Actions" },
        { name = "Quit",          action = "q",              section = "Actions" },
      }

      local config = {
        evaluate_single = true,
        items = {
          personal_items,
          function() return generate_repositories_items(repo_path, 'Pleo') end,
          function() return generate_worktrees_items(repo_path, 'Worktree\'s') end,
          tools,
          action_items,
        },
        content_hooks = {
          starter.gen_hook.adding_bullet(),
          starter.gen_hook.aligning('center', 'center'),
        },
      }
      return config
    end,

    config = function(_, config)
      local starter = require("mini.starter")
      starter.setup(config)

      -- Add startup time display
      vim.api.nvim_create_autocmd("User", {
        pattern = "LazyVimStarted",
        desc = "Display startup time in mini.starter footer",
        callback = function(ev)
          local stats = require("lazy").stats()
          local ms = math.floor(stats.startuptime * 100 + 0.5) / 100
          local pad_footer = string.rep(" ", 8)

          starter.config.footer = pad_footer ..
              "⚡ Neovim loaded " .. stats.count .. " plugins in " .. ms .. "ms"

          if vim.bo[ev.buf].filetype == "ministarter" then
            pcall(starter.refresh)
          end
        end,
      })
    end
  },

  {                  -- Custom utility commands via UI
    "DanWlker/toolbox.nvim",
    cmd = "Toolbox", -- Lazy load on command
    keys = {
      { "<leader>ut", "<cmd>Toolbox<cr>", desc = "Open Toolbox" }
    },
    opts = {
      commands = {
        {
          name = 'Worktree create',
          execute = function()
            require("utils.worktree").create_worktree_context()
          end,
        },
        {
          name = 'Worktrees purge',
          execute = function()
            require("utils.worktree").cleanup_all_worktrees()
          end,
        },
        {
          name = "Git Stash with Branch Name",
          execute = function()
            if vim.fn.executable("git") ~= 1 then
              vim.notify("Git is not installed or not in PATH", vim.log.levels.ERROR)
              return
            end

            local branch_name = vim.fn.trim(vim.fn.system("git rev-parse --abbrev-ref HEAD"))
            if vim.v.shell_error ~= 0 then
              vim.notify("Not a git repository or no branch checked out.", vim.log.levels.ERROR)
              return
            end

            local output = vim.fn.system("git stash push -m '" .. branch_name .. "'")
            if vim.v.shell_error ~= 0 then
              vim.notify(output, vim.log.levels.WARN)
            else
              vim.notify("Stashed changes with message: " .. branch_name)
            end
          end,
          require_input = false,
        },
        {
          name = "Format JSON",
          execute = function()
            -- Add error handling for jq
            local has_jq = vim.fn.executable("jq") == 1
            if not has_jq then
              vim.notify("jq is not installed or not in PATH", vim.log.levels.ERROR)
              return
            end
            vim.cmd("%!jq '.'")
          end,
          require_input = false,
        },
        {
          name = "Change to Buffer Directory",
          execute = function()
            local buffer_dir = vim.fn.expand("%:p:h")
            if buffer_dir and buffer_dir ~= "" then
              vim.api.nvim_set_current_dir(buffer_dir)
              vim.notify("Changed directory to: " .. buffer_dir)
            else
              vim.notify("No buffer directory available", vim.log.levels.WARN)
            end
          end,
          require_input = false,
        },
        {
          name = "NoHighlight",
          execute = function()
            vim.cmd('nohlsearch')
          end,
          require_input = false,
        },
        {
          name = "Open Dashboard",
          execute = project.dashboard,
          require_input = false,
        },
      },
    },
  },

  {                      -- Syntax highlighting and code parsing
    "nvim-treesitter/nvim-treesitter",
    branch = "main",     -- Use main branch for Neovim 0.12+ (incompatible rewrite)
    build = ":TSUpdate", -- Essential for the new main branch
    lazy = false,        -- Don't lazy-load (required by new branch)

    init = function()
      vim.api.nvim_create_autocmd("FileType", {
        callback = function(args)
          local buf = args.buf
          local ft = vim.bo[buf].filetype
          if vim.bo[buf].buftype ~= "" then return end
          local lang = vim.treesitter.language.get_lang(ft)
          if not lang then return end

          local function start()
            vim.treesitter.start(buf, lang)
            if not vim.list_contains({ "python", "html", "yaml", "markdown" }, lang) then
              vim.bo[buf].indentexpr = "v:lua.require('nvim-treesitter').indentexpr()"
            end
            for _, win in ipairs(vim.fn.win_findbuf(buf)) do
              if ft == "javascriptreact" or ft == "typescriptreact" then
                vim.wo[win][0].foldmethod = "indent"
              else
                vim.wo[win][0].foldmethod = "expr"
                vim.wo[win][0].foldexpr = "v:lua.vim.treesitter.foldexpr()"
              end
            end
          end

          -- Bundled and already installed parsers don't need the CLI.
          if vim.treesitter.language.add(lang) then
            start()
          elseif vim.fn.executable("tree-sitter") == 1 then
            local treesitter = require("nvim-treesitter")
            if not vim.list_contains(treesitter.get_available(), lang) then return end
            treesitter.install(lang):await(vim.schedule_wrap(function(err)
              if err or not vim.api.nvim_buf_is_loaded(buf) or vim.bo[buf].filetype ~= ft then return end
              if vim.treesitter.language.add(lang) then start() end
            end))
          end
        end,
      })
    end,

    opts = {
      -- Automatically install these parsers
      install = {
        "bash",
        "css",
        "comment",
        "dart",
        "diff",
        "dockerfile",
        "go",
        "gomod",
        "gosum",
        "gowork",
        "hcl",
        "helm",
        "javascript",
        "json",
        "json5",
        "lua",
        "markdown",
        "markdown_inline",
        "regex",
        "sql",
        "terraform",
        "typescript",
        "tsx",
        "vimdoc",
        "yaml",
      },
    },

    config = function(_, opts)
      local treesitter = require("nvim-treesitter")

      -- Setup with options
      treesitter.setup(opts)

      -- Ensure tree-sitter CLI is available
      if vim.fn.executable("tree-sitter") ~= 1 then
        vim.api.nvim_echo({
          {
            "tree-sitter CLI not found. Parsers cannot be installed.",
            "ErrorMsg",
          },
        }, true, {})
        return false
      end

      -- Async install specified parsers
      treesitter.install(opts.install)
    end,
  },

}
