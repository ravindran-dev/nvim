-- plugins/treesitter.lua
local ts = require("nvim-treesitter")
ts.setup()

local parsers = {
  "lua",
  "python",
  "c",
  "cpp",
  "javascript",
  "typescript",
  "rust",
  "go",
  "html",
  "css",
  "json",
  "markdown",
  "markdown_inline",
}

if vim.fn.executable("tree-sitter") == 1 then
  local installed = ts.get_installed()
  local missing = vim.tbl_filter(function(lang)
    return not vim.list_contains(installed, lang)
  end, parsers)
  if #missing > 0 then
    ts.install(missing)
  end
end

vim.api.nvim_create_autocmd("FileType", {
  group = vim.api.nvim_create_augroup("user_treesitter_attach", { clear = true }),
  callback = function(ev)
    if pcall(vim.treesitter.start, ev.buf) then
      local lang = vim.treesitter.language.get_lang(ev.match) or ev.match
      if vim.treesitter.query.get(lang, "indents") then
        vim.bo[ev.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
      end
    end
  end,
})