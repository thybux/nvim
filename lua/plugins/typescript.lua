-- TypeScript / JavaScript
-- Base : extras LazyVim (lang.typescript + vtsls, biome, prettier, eslint, test.core, dap.core).
-- Formatage choisi par projet :
--   biome.json present   -> biome-check (format + organize imports + fix)
--   config Prettier       -> prettier
--   config ESLint         -> eslint --fix au save
return {
  -- Reglages vtsls (serveur TS)
  {
    "neovim/nvim-lspconfig",
    opts = {
      servers = {
        vtsls = {
          settings = {
            typescript = {
              tsserver = { maxTsServerMemory = 8192 },
              preferences = {
                importModuleSpecifier = "non-relative",
                preferTypeOnlyAutoImports = true,
              },
              inlayHints = {
                -- moins bavard que le defaut LazyVim
                parameterNames = { enabled = "literals" },
                variableTypes = { enabled = false },
              },
            },
            vtsls = {
              autoUseWorkspaceTsdk = true,
            },
          },
        },
      },
    },
  },

  -- Erreurs TS lisibles ("Type X is not assignable..." -> phrase claire)
  {
    "dmmulroy/ts-error-translator.nvim",
    ft = { "typescript", "typescriptreact", "javascript", "javascriptreact" },
    opts = {},
  },

  -- Type-check de tout le projet (tsc --noEmit) -> quickfix
  {
    "dmmulroy/tsc.nvim",
    cmd = "TSC",
    keys = {
      { "<leader>ct", "<cmd>TSC<cr>", desc = "TypeScript check (projet)", ft = { "typescript", "typescriptreact" } },
    },
    opts = {
      use_trouble_qflist = true,
      auto_open_qflist = true,
      flags = { watch = false },
    },
  },

  -- Tests : Vitest + Jest via neotest (<leader>t...)
  {
    "nvim-neotest/neotest",
    optional = true,
    dependencies = {
      "marilari88/neotest-vitest",
      "nvim-neotest/neotest-jest",
    },
    opts = {
      adapters = {
        ["neotest-vitest"] = {},
        ["neotest-jest"] = {
          jestCommand = "npx jest",
          cwd = function()
            return vim.fn.getcwd()
          end,
        },
      },
    },
  },

  -- Outils installes par Mason
  {
    "mason-org/mason.nvim",
    opts = { ensure_installed = { "biome", "js-debug-adapter" } },
  },
}
