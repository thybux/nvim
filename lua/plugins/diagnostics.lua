-- Diagnostics facon JetBrains : soulignement + signe dans la marge partout,
-- le message complet seulement sous la ligne du curseur.
return {
  "neovim/nvim-lspconfig",
  opts = {
    diagnostics = {
      virtual_text = false,
      virtual_lines = { current_line = true },
    },
  },
}
