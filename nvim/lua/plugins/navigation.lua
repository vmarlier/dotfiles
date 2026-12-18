-- File Navigation
local function my_on_attach(bufnr)
  local api = require "nvim-tree.api"

  local function opts(desc)
    return { desc = "nvim-tree: " .. desc, buffer = bufnr, noremap = true, silent = true, nowait = true }
  end

  -- default mappings
  api.config.mappings.default_on_attach(bufnr)

  -- custom mappings
  vim.keymap.set('n', '<bs>', api.tree.change_root_to_parent, opts('Up'))
  vim.keymap.set('n', '.', api.tree.change_root_to_node, opts('CD'))
  vim.keymap.set('n', '?', api.tree.toggle_help, opts('Help'))
end

return {
  { -- File tree
    "nvim-tree/nvim-tree.lua",
    version = "*",
    opts = function()
      local config = {
        on_attach          = my_on_attach,
        filters            = {
          dotfiles = false,
        },
        git                = {
          enable = false,
        },
        -- disables netrw completely
        disable_netrw      = true,
        -- hijack netrw window on startup
        hijack_netrw       = true,
        -- opens the tree when changing/opening a new tab if the tree wasn't previously opened
        open_on_tab        = false,
        -- hijacks new directory buffers when they are opened.
        -- update_to_buf_dir # has been replaced by hijack_directories for now, if rollback, think about switching back to the original parameter !
        hijack_directories = {
          -- enable the feature
          enable = true,
          -- allow to open the tree if it was previously closed
          auto_open = true,
        },
        -- hijack the cursor in the tree to put it at the start of the filename
        hijack_cursor      = false,
        sync_root_with_cwd = true,
        -- show lsp diagnostics in the signcolumn
        diagnostics        = {
          enable = true,
          severity = {
            min = vim.diagnostic.severity.ERROR,
          },
          icons = {
            hint = "",
            info = "",
            warning = "",
            error = "",
          }
        },
        actions            = {
          open_file = {
            resize_window = false,
          },
          change_dir = {
            enable = true,
            global = true,
          },
        },

        view               = {
          -- width of the window, can be either a number (columns) or a string in `%`, for left or right side placement
          width = 30,
          -- side of the tree, can be one of 'left' | 'right' | 'top' | 'bottom'
          side = 'left',
        },
      }
      return config
    end,
    config = function(_, config)
      -- Resolve relative arguments before the tree can change the working directory.
      local target = vim.fn.argc() == 1 and vim.fn.fnamemodify(vim.fn.argv(0), ":p")
      local tree = require("nvim-tree")
      tree.setup(config)

      if target and vim.fn.isdirectory(target) == 1 then
        vim.api.nvim_create_autocmd("VimEnter", {
          once = true,
          nested = true,
          callback = function() require("utils.project").open(target) end,
        })
      end

      -- A directory argument can start in a lone tree. Only quit after an editor window closes.
      vim.api.nvim_create_autocmd("WinClosed", {
        callback = function(event)
          local win = tonumber(event.match)
          if vim.api.nvim_win_get_config(win).relative ~= "" then return end
          if vim.bo[vim.api.nvim_win_get_buf(win)].filetype == "NvimTree" then return end
          vim.schedule(function()
            if #vim.api.nvim_list_wins() ~= 1 or vim.bo.filetype ~= "NvimTree" then return end
            if #vim.fn.getbufinfo({ bufmodified = 1 }) == 0 then
              vim.cmd("quit")
            end
          end)
        end,
      })
    end
  },
  {
    "bassamsdata/namu.nvim",
    config = function()
      require("namu").setup({
        -- Enable the modules you want
        namu_symbols = {
          enable = true,
          options = {}, -- here you can configure namu
        },
        -- Optional: Enable other modules if needed
        colorscheme = {
          enable = false,
          options = {
            -- NOTE: if you activate persist, then please remove any vim.cmd("colorscheme ...") in your config, no needed anymore
            persist = true,      -- very efficient mechanism to Remember selected colorscheme
            write_shada = false, -- If you open multiple nvim instances, then probably you need to enable this
          },
        },
        ui_select = { enable = false }, -- vim.ui.select() wrapper
      })
    end
  },
  {
    'Bekaboo/dropbar.nvim',
    -- optional, but required for fuzzy finder support
    dependencies = {
      'nvim-telescope/telescope-fzf-native.nvim',
      build = 'make'
    },
    config = function()
      local dropbar_api = require('dropbar.api')
      vim.keymap.set('n', '<Leader>;', dropbar_api.pick, { desc = 'Pick symbols in winbar' })
      vim.keymap.set('n', '[;', dropbar_api.goto_context_start, { desc = 'Go to start of current context' })
      vim.keymap.set('n', '];', dropbar_api.select_next_context, { desc = 'Select next context' })
      require('dropbar').setup({
        menu = {
          preview = false,
        }
      })
    end
  }
}
