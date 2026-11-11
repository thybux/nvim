-- Theme JetBrains (New UI Dark / Light) : couleurs extraites d'IntelliJ.
-- Suit `vim.o.background` (dark par defaut, `:set background=light` pour le theme clair).
--
-- Le reste du fichier rapproche le rendu TS/JS et Rust de WebStorm / RustRover,
-- la ou jb.nvim retombe sur les couleurs par defaut d'IntelliJ.

local TS_FILETYPES = {
  typescript = true,
  typescriptreact = true,
  javascript = true,
  javascriptreact = true,
}

-- Variable de module (top-level, importee, globale) : violet italique dans WebStorm.
local GLOBAL_VARIABLE = "@lsp.typemod.variable.global"
-- Fonction globale / exportee : bleu dans WebStorm.
local GLOBAL_FUNCTION = "@function.exported.typescript"
-- Nom de type (classe, interface, alias, enum). WebStorm les laisse en texte normal ;
-- choix perso : la couleur des references de types de GoLand.
local TS_TYPE = "@lsp.type.type.typescript"
local TS_TYPE_TOKENS = { class = true, interface = true, type = true, enum = true }
local TS_COLORS = {
  dark = { type = "#6FAFBD", type_parameter = "#507874" },
  light = { type = "#336ECC", type_parameter = "#20999D" },
}

-- jb.nvim colore les tokens semantiques `function` / `method` generiques comme du
-- texte normal (defaut IntelliJ/Java). Ex : `z.string()` ou `string` est une fonction
-- exportee d'un namespace -> token LSP `function`, qui masquait le bleu treesitter.
-- `fix_highlights` redefinit ces groupes apres chaque chargement du theme.

-- Couleurs RustRover absentes des groupes de jb.nvim (reprises de sa palette
-- IntelliJ, `Rust|Types|...`), par fond.
local RUST_COLORS = {
  dark = { type = "#86985D", trait = "#8D91DC", static = "#9876AA", self = "#D98EB3", mutable = "#84868C" },
  light = { type = "#A04908", trait = "#835DDA", static = "#871094", self = "#1C5DFE", mutable = "#2B2D30" },
}

local function fix_highlights()
  local dark = vim.o.background ~= "light"
  local rust = dark and RUST_COLORS.dark or RUST_COLORS.light
  local ts = dark and TS_COLORS.dark or TS_COLORS.light
  local groups = {
    [TS_TYPE] = { fg = ts.type },
    -- jb.nvim force ces deux-la en texte normal (priorite au-dessus du type seul)
    ["@lsp.typemod.class.defaultLibrary.typescript"] = { link = TS_TYPE },
    ["@lsp.type.function.typescript"] = { link = GLOBAL_FUNCTION },
    ["@lsp.type.function.javascript"] = { link = GLOBAL_FUNCTION },
    [GLOBAL_VARIABLE] = { link = "@variable.builtin.typescript" },
    -- JSX : meme choix que le plugin pour TSX (groupe vide -> treesitter decide,
    -- sinon les balises de composants prendraient la couleur des fonctions).
    ["@lsp.type.function.javascriptreact"] = {},

    -- Rust (tokens rust-analyzer) : fonctions, macros et types comme RustRover
    ["@lsp.type.function.rust"] = { link = "Function" },
    ["@lsp.type.method.rust"] = { link = "Function" },
    ["@lsp.type.macro.rust"] = { link = "@function.macro.rust" },
    ["@lsp.type.struct.rust"] = { fg = rust.type },
    ["@lsp.type.union.rust"] = { fg = rust.type },
    ["@lsp.type.enum.rust"] = { fg = rust.type, italic = true },
    ["@lsp.type.typeAlias.rust"] = { fg = rust.type, italic = dark },
    ["@lsp.type.interface.rust"] = { fg = rust.trait }, -- traits
    ["@lsp.typemod.namespace.crateRoot.rust"] = { fg = rust.trait },
    ["@lsp.type.enumMember.rust"] = { link = "@constant.builtin.rust" },
    ["@lsp.type.typeParameter.rust"] = { link = "@type.parameter.rust" },
    ["@lsp.type.lifetime.rust"] = { link = "@type.parameter_lifetime.rust" },
    ["@lsp.type.const.rust"] = { link = "@constant" },
    ["@lsp.type.static.rust"] = { fg = rust.static },
    ["@lsp.type.selfKeyword.rust"] = { fg = rust.self },
    -- `mut` : souligne, comme RustRover
    ["@lsp.mod.mutable.rust"] = { underline = true, sp = rust.mutable },
  }
  for ft in pairs(TS_FILETYPES) do
    for token in pairs(TS_TYPE_TOKENS) do
      local group = ("@lsp.type.%s.%s"):format(token, ft)
      if group ~= TS_TYPE then
        groups[group] = { link = TS_TYPE }
      end
    end
    groups["@lsp.typemod.class.declaration." .. ft] = { link = TS_TYPE }
    groups["@lsp.type.typeParameter." .. ft] = { fg = ts.type_parameter } -- comme WebStorm
  end
  for group, hl in pairs(groups) do
    vim.api.nvim_set_hl(0, group, hl)
  end
end

-- tsserver marque `local` les variables declarees dans une fonction. Tout le reste
-- (const top-level, import, global) est une "variable globale" pour WebStorm, mais
-- jb.nvim ne fait pas la difference : on surligne ces tokens nous-memes.
local function is_global_variable(token)
  return token.type == "variable" and not token.modifiers["local"]
end

local function on_token_update(args)
  if not TS_FILETYPES[vim.bo[args.buf].filetype] then
    return
  end
  local token = args.data.token
  if is_global_variable(token) then
    vim.lsp.semantic_tokens.highlight_token(token, args.buf, args.data.client_id, GLOBAL_VARIABLE)
  end
end

-- tsserver n'emet aucun token semantique dans les clauses `import { ... }` : les
-- noms importes restent donc en texte normal. On retrouve la nature de chaque nom
-- via le token de sa premiere utilisation dans le fichier, et on colore l'import.
local import_ns = vim.api.nvim_create_namespace("jb_ts_imports")

local IMPORT_QUERY = [[
  (import_specifier name: (identifier) @name !alias)
  (import_specifier alias: (identifier) @name)
  (import_clause (identifier) @name)
  (namespace_import (identifier) @name)
]]
-- `type_identifier` (utilisation en position de type) n'existe pas dans la
-- grammaire JavaScript : on retombe alors sur la seconde requete.
local USAGE_QUERIES = { "[(identifier) (type_identifier)] @id", "(identifier) @id" }
local MAX_USAGES_TRIED = 5

local queries = {}
local function get_query(lang, source)
  local key = lang .. source
  if queries[key] == nil then
    local ok, query = pcall(vim.treesitter.query.parse, lang, source)
    queries[key] = ok and query or false
  end
  return queries[key]
end

local function import_hl_group(bufnr, row, col)
  for _, token in ipairs(vim.lsp.semantic_tokens.get_at_pos(bufnr, row, col) or {}) do
    if is_global_variable(token) then
      return GLOBAL_VARIABLE
    elseif token.type == "function" then
      return GLOBAL_FUNCTION
    elseif TS_TYPE_TOKENS[token.type] then
      return TS_TYPE
    end
    return nil -- namespace, etc. : couleur par defaut
  end
  return false -- pas de token a cette position : essayer une autre utilisation
end

local function highlight_imports(bufnr)
  if not vim.api.nvim_buf_is_valid(bufnr) or not TS_FILETYPES[vim.bo[bufnr].filetype] then
    return
  end
  local ok, parser = pcall(vim.treesitter.get_parser, bufnr, nil, { error = false })
  if not ok or not parser then
    return
  end
  local lang = parser:lang()
  local import_query = get_query(lang, IMPORT_QUERY)
  local usage_query = get_query(lang, USAGE_QUERIES[1]) or get_query(lang, USAGE_QUERIES[2])
  local tree = parser:parse()[1]
  if not import_query or not usage_query or not tree then
    return
  end
  local root = tree:root()

  local imports = {} -- nom -> noeuds de l'import
  local import_nodes = {}
  for _, node in import_query:iter_captures(root, bufnr) do
    local name = vim.treesitter.get_node_text(node, bufnr)
    imports[name] = imports[name] or {}
    table.insert(imports[name], node)
    import_nodes[node:id()] = true
  end
  vim.api.nvim_buf_clear_namespace(bufnr, import_ns, 0, -1)
  if next(imports) == nil then
    return
  end

  local groups, tried = {}, {}
  for _, node in usage_query:iter_captures(root, bufnr) do
    local name = vim.treesitter.get_node_text(node, bufnr)
    if imports[name] and groups[name] == nil and not import_nodes[node:id()] then
      tried[name] = (tried[name] or 0) + 1
      if tried[name] <= MAX_USAGES_TRIED then
        local row, col = node:start()
        local group = import_hl_group(bufnr, row, col)
        if group ~= false then
          groups[name] = group or ""
        end
      end
    end
  end

  for name, nodes in pairs(imports) do
    local group = groups[name]
    if group and group ~= "" then
      for _, node in ipairs(nodes) do
        local row, col, end_row, end_col = node:range()
        vim.api.nvim_buf_set_extmark(bufnr, import_ns, row, col, {
          end_row = end_row,
          end_col = end_col,
          hl_group = group,
          priority = vim.hl.priorities.semantic_tokens,
        })
      end
    end
  end
end

-- Rafraichit les imports a chaque reponse de tokens semantiques du serveur.
local function on_lsp_request(args)
  local request = args.data.request
  if request.type ~= "complete" or not vim.startswith(request.method or "", "textDocument/semanticTokens") then
    return
  end
  local bufnr = args.buf
  -- schedule : laisser le handler de Neovim enregistrer les tokens d'abord
  vim.schedule(function()
    highlight_imports(bufnr)
  end)
end

return {
  {
    "nickkadutskyi/jb.nvim",
    lazy = false,
    priority = 1000,
    opts = {},
    init = function()
      local group = vim.api.nvim_create_augroup("jb_webstorm_tweaks", { clear = true })
      vim.api.nvim_create_autocmd("ColorScheme", { group = group, pattern = "jb", callback = fix_highlights })
      vim.api.nvim_create_autocmd("LspTokenUpdate", { group = group, callback = on_token_update })
      vim.api.nvim_create_autocmd("LspRequest", { group = group, callback = on_lsp_request })
    end,
  },
  {
    "LazyVim/LazyVim",
    opts = {
      colorscheme = "jb",
    },
  },
  -- Barre de navigation JetBrains dans la barre de statut :
  -- `projet › dossier › sous-dossier › [icone] fichier`, a la place du chemin LazyVim.
  {
    "nvim-lualine/lualine.nvim",
    opts = function(_, opts)
      local icons = LazyVim.config.icons
      local nav = {
        { "nav_bar", padding = { left = 1, right = 0 } }, -- composant fourni par jb.nvim
        { "filetype", icon_only = true, separator = "", padding = { left = 0, right = 0 } },
        { "filename", path = 0, padding = { left = 0, right = 1 } },
        {
          "diagnostics",
          symbols = {
            error = icons.diagnostics.Error,
            warn = icons.diagnostics.Warn,
            info = icons.diagnostics.Info,
            hint = icons.diagnostics.Hint,
          },
        },
      }
      -- Les 4 premiers composants LazyVim (racine, diagnostics, icone, chemin) sont
      -- remplaces ; on garde ce qui suit (symboles trouble, etc.).
      opts.sections.lualine_c = vim.list_extend(nav, vim.list_slice(opts.sections.lualine_c, 5))
    end,
  },
}
