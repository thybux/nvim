-- Rust
-- Base : extra LazyVim lang.rust (rustaceanvim, crates.nvim, codelldb) + dap.core + test.core.
-- rust-analyzer : binaire Mason (prioritaire dans le PATH de nvim) ou rustup.
return {
  {
    "mrcjkb/rustaceanvim",
    -- v9+ exige Neovim 0.12. A retirer apres `brew upgrade neovim`.
    version = "^8",
    opts = function(_, opts)
      opts.server = opts.server or {}

      -- on garde les keymaps LazyVim et on ajoute les notres
      local lazyvim_on_attach = opts.server.on_attach
      opts.server.on_attach = function(client, bufnr)
        if lazyvim_on_attach then
          lazyvim_on_attach(client, bufnr)
        end
        local map = function(lhs, cmd, desc)
          vim.keymap.set("n", lhs, function()
            vim.cmd.RustLsp(cmd)
          end, { buffer = bufnr, desc = desc })
        end
        map("K", { "hover", "actions" }, "Rust Hover (actions)")
        map("<leader>ce", "explainError", "Rust Explain Error")
        map("<leader>cD", "renderDiagnostic", "Rust Render Diagnostic")
        map("<leader>cm", "expandMacro", "Rust Expand Macro")
        map("<leader>co", "openCargo", "Rust Open Cargo.toml")
        map("<leader>cp", "parentModule", "Rust Parent Module")
        map("<leader>cj", "joinLines", "Rust Join Lines")
        map("<leader>cx", "runnables", "Rust Runnables")
        map("<leader>cT", "testables", "Rust Testables")
      end

      opts.server.default_settings = vim.tbl_deep_extend("force", opts.server.default_settings or {}, {
        ["rust-analyzer"] = {
          -- clippy au save au lieu de cargo check
          check = {
            command = "clippy",
            extraArgs = { "--no-deps" },
          },
          cargo = { targetDir = true }, -- target separe : RA ne bloque plus `cargo build`
          imports = {
            granularity = { group = "module" },
            prefix = "self",
          },
          completion = {
            fullFunctionSignatures = { enable = true },
            postfix = { enable = true },
          },
          inlayHints = {
            bindingModeHints = { enable = false },
            closureReturnTypeHints = { enable = "with_block" },
            lifetimeElisionHints = { enable = "skip_trivial" },
            maxLength = 25,
          },
          lens = {
            enable = true,
            references = { adt = { enable = false }, method = { enable = false } },
          },
        },
      })
    end,
  },

  -- Cargo.toml : affiche les versions dispo + popup crate
  {
    "Saecki/crates.nvim",
    opts = {
      popup = { border = "rounded" },
    },
    keys = {
      { "<leader>cv", function() require("crates").show_versions_popup() end, desc = "Crate versions", ft = "toml" },
      { "<leader>cU", function() require("crates").upgrade_all_crates() end, desc = "Upgrade all crates", ft = "toml" },
    },
  },
}
