-----------------------------------
-- Maintainer: Valentin Marlier  --
-----------------------------------
-- Coding related (LSPs, Formatters, Diagnostics)

local kubernetes_schemas = vim.env.NVIM_K8S_SCHEMAS == "1"

-- Centralized server configuration
local servers = {
  gopls = {
    cmd = { "gopls" },
    filetypes = { "go", "gomod", "gowork", "gotmpl" },
    settings = {
      gopls = {
        codelenses = {
          gc_details = false,
          generate = true,
          regenerate_cgo = true,
          run_govulncheck = true,
          test = true,
          tidy = true,
          upgrade_dependency = true,
          vendor = true,
        },
        hints = {
          assignVariableTypes = true,
          compositeLiteralFields = true,
          compositeLiteralTypes = true,
          constantValues = true,
          functionTypeParameters = true,
          parameterNames = true,
          rangeVariableTypes = true,
        },
        analyses = {
          nilness = true,
          unusedparams = true,
          unusedwrite = true,
          useany = true,
        },
        completeUnimported = true,
        usePlaceholders = true,
        staticcheck = true,
        directoryFilters = { "-.git", "-.vscode", "-.idea", "-.vscode-test", "-node_modules" },
        semanticTokens = false,
      },
    },
  },
  helm_ls = {
    settings = {
      ['helm-ls'] = {
        yamlls = {
          path = "yaml-language-server",
        }
      }
    }
  },
  bashls = {},
  jsonls = {},
  lua_ls = {},
  terraformls = {},
  yamlls = {
    settings = {
      yaml = {
        validate = true,
        completion = true,
        hover = true,
        -- Kubernetes and CRD resolution can fetch remote schemas.
        kubernetesCRDStore = { enable = kubernetes_schemas },
        schemas = kubernetes_schemas and {
          kubernetes = {
            "**/*.k8s.yaml", "**/*.k8s.yml", "**/*.flux.yaml", "**/*.flux.yml",
            "**/gotk-components.yaml", "**/gotk-sync.yaml",
          },
        } or nil,
      },
    },
  },
  dockerls = {},
  marksman = {},
  -- prop tech project
  html = {},  -- Helpful for frontend work
  cssls = {}, -- For the frontend directory
  -- Mobile: Provides IDE features for the Dart/Flutter components
  dartls = {
    settings = {
      dart = {
        completeFunctionCalls = true,
        showTodos = true, -- Helps you find technical debt in the Dart code
      },
    },
  },
  -- Data: Schema-aware completion for the banking ledger and SQL migrations
  sqls = {
    on_attach = function(client, bufnr)
      require('sqls').on_attach(client, bufnr) -- Requires 'nanotee/sqls.nvim' plugin
    end,
  },
}

local function setup_servers()
  local capabilities = require("cmp_nvim_lsp").default_capabilities()
  capabilities.textDocument.foldingRange = { dynamicRegistration = false, lineFoldingOnly = true }
  vim.lsp.config("*", { capabilities = capabilities })

  -- Mason activates its installed servers, including extra ones installed by hand.
  local managed, manual = {}, { "pyright", "basedpyright", "ruff", "tofu_ls" }
  local external = { gopls = "gopls", terraformls = "terraform-ls" }
  for name, config in pairs(servers) do
    vim.lsp.config(name, config)
    if name == "dartls" or (external[name] and vim.fn.executable(external[name]) == 1) then
      table.insert(manual, name)
      vim.lsp.enable(name)
    else
      table.insert(managed, name)
    end
  end

  -- Optional tools are never added to Mason's automatic install list.
  if vim.fn.executable("basedpyright-langserver") == 1 then
    vim.lsp.enable("basedpyright")
  elseif vim.fn.executable("pyright-langserver") == 1 then
    vim.lsp.enable("pyright")
  end
  if vim.fn.executable("ruff") == 1 then
    vim.lsp.enable("ruff")
  end
  if vim.fn.executable("tofu-ls") == 1 then
    -- Upstream also claims Terraform files. Never attach both servers.
    vim.lsp.config("tofu_ls", { filetypes = { "opentofu", "opentofu-vars" } })
    vim.lsp.enable("tofu_ls")
  end
  require("mason-lspconfig").setup({
    ensure_installed = managed,
    automatic_enable = { exclude = manual },
  })

  -- A buffer can acquire its filetype with autocommands suppressed.
  -- Replay only native LSP activation, never a user's later stop/detach.
  vim.api.nvim_create_autocmd({ "FileType", "BufEnter" }, {
    group = vim.api.nvim_create_augroup("dotfiles_lsp_activation", { clear = true }),
    callback = function(ev)
      local bo, state = vim.bo[ev.buf], vim.b[ev.buf]
      if bo.buftype ~= "" or bo.filetype == "" then return end
      if state.dotfiles_lsp_filetype == bo.filetype then return end
      if ev.event == "BufEnter" then
        if not bo.buflisted or vim.api.nvim_buf_get_name(ev.buf) == "" then return end
        if vim.fn.exists("#nvim.lsp.enable#FileType") == 1 then
          vim.api.nvim_exec_autocmds("FileType", {
            group = "nvim.lsp.enable", buffer = ev.buf, modeline = false,
          })
        end
      end
      state.dotfiles_lsp_filetype = bo.filetype
    end,
  })
end

return {
  { -- LSP + Completion setup
    "neovim/nvim-lspconfig",
    dependencies = {
      { "williamboman/mason.nvim", opts = { PATH = "append" } },
      "williamboman/mason-lspconfig.nvim",
      "hrsh7th/nvim-cmp",
      "hrsh7th/cmp-nvim-lsp",
      "hrsh7th/cmp-path",
      "lukas-reineke/cmp-under-comparator",
      -- prop tech project
      "nanotee/sqls.nvim",
    },
    config = function()
      -- Setup completion first
      local cmp = require('cmp')
      cmp.setup {
        snippet = {
          expand = function(args)
            vim.snippet.expand(args.body)
          end,
        },
        sorting = {
          comparators = {
            cmp.config.compare.offset,
            cmp.config.compare.exact,
            cmp.config.compare.score,
            require("cmp-under-comparator").under,
            cmp.config.compare.kind,
            cmp.config.compare.sort_text,
            cmp.config.compare.length,
            cmp.config.compare.order,
          },
        },
        mapping = {
          ['<UP>'] = cmp.mapping.select_prev_item(),
          ['<DOWN>'] = cmp.mapping.select_next_item(),
          ['<CR>'] = cmp.mapping.confirm {
            behavior = cmp.ConfirmBehavior.Replace,
            select = true,
          },
          ['<Tab>'] = function(fallback)
            if cmp.visible() then
              cmp.select_next_item()
            else
              fallback()
            end
          end,
          ['<S-Tab>'] = function(fallback)
            if cmp.visible() then
              cmp.select_prev_item()
            else
              fallback()
            end
          end,
        },
        sources = {
          { name = 'nvim_lsp' },
          { name = 'path' },
        },
      }
      setup_servers()

      vim.hl.priorities.semantic_tokens = 95
      vim.lsp.log.set_level("OFF")
    end,
  },

  { -- Formatting
    "stevearc/conform.nvim",
    opts = {
      formatters_by_ft = {
        go                 = { "goimports", lsp_format = "first", "gofmt" },
        terraform          = { "terraform_fmt" },
        tf                 = { "terraform_fmt" },
        ["terraform-vars"] = { "terraform_fmt" },
        opentofu           = { "tofu_fmt" },
        ["opentofu-vars"]  = { "tofu_fmt" },
        lua                = { lsp_format = "first" },
        json               = { lsp_format = "first" },
        -- prop tech project
        -- Standard formatting for the Dart components
        dart               = { "dart_format" },
        -- Ensures consistent formatting for ledger SQL files
        sql                = { "sql_formatter" },
      },
      formatters = {
        shfmt = {
          prepend_args = { "-i", "2", "-ci" },
        }
      },
      format_on_save = {
        timeout_ms = 2000
      },
    },
  },

  { -- LSP navigator and Diagnostics
    "folke/trouble.nvim",
    opts = {
      auto_preview = true,
      preview = {
        scratch = true,
      },
      modes = {
        lsp = {
          sections = {
            "lsp_definitions",
            "lsp_references",
            "lsp_declarations",
            "lsp_type_definitions",
          },
        },
      },
    }
  },

  { -- Helm-specific enhancements
    "qvalentin/helm-ls.nvim",
    ft = "helm",
    opts = {
      conceal_templates = {
        enabled = true,
      },
      indent_hints = {
        enabled = true,
        only_for_current_line = true,
      },
    },
  },
}
