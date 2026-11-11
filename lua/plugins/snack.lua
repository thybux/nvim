return {
  {
    "folke/snacks.nvim",
    opts = {
      picker = {
        sources = {
          explorer = {
            hidden = true, -- .env, .eslintrc, .github…
            ignored = true, -- fichiers gitignorés
            exclude = { "node_modules", ".git", ".next", "dist", ".turbo" },
          },
          files = { hidden = true }, -- pour <leader>ff
          grep = { hidden = true }, -- pour <leader>sg
        },
      },
    },
  },
}
