-- Options are automatically loaded before lazy.nvim startup
-- Default options that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/options.lua
-- Add any additional options here
--
vim.opt.linespace = 10
-- Police JetBrains (GUI uniquement : Neovide, etc. En terminal c'est Warp qui decide).
vim.o.guifont = "JetBrainsMono Nerd Font Mono:h14"

-- .env : l'extra LazyVim util.dot les classe en `sh`, donc bashls/shellcheck
-- s'y attachent et signalent chaque variable comme inutilisee (SC2034).
-- Filetype dedie `dotenv` : plus aucun linter shell, coloration gardee via le
-- parseur treesitter bash. Priorite haute : l'extra s'enregistre apres ce fichier.
vim.filetype.add({
  filename = { [".env"] = "dotenv" },
  pattern = {
    [".*/%.env%.[%w_.-]+"] = { "dotenv", { priority = 100 } },
    [".*%.env"] = "dotenv",
  },
})
vim.treesitter.language.register("bash", "dotenv")

-- TS : Prettier ne formate que si le projet a une config Prettier.
-- Sinon Biome (si biome.json) ou ESLint prennent le relais -> pas de conflit.
vim.g.lazyvim_prettier_needs_config = true
