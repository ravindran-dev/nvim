require("core.options")
require("core.keymaps")
require("core.autocmds")
require("core.lazy")
require("core.dashboard")
require("core.search")
require("core.theme")
require("core.cpp").setup()

vim.api.nvim_create_autocmd("VimEnter", {
  callback = function()
    if vim.fn.argc() == 0 then
      require("core.dashboard").open()
    end
  end,
})
vim.api.nvim_create_autocmd("VimLeavePre", {
  callback = function()
    vim.cmd("mksession! ~/.local/share/nvim/session.vim")
  end
})
local ok, persistence = pcall(require, "persistence")
if ok then
  vim.api.nvim_create_autocmd("VimLeavePre", {
    callback = function()
      persistence.save()
    end,
  })
end

vim.opt.clipboard:append("unnamedplus")


vim.opt.shortmess:append("I")

vim.keymap.set("n", "<leader>th", ":belowright split | terminal<CR>")


vim.keymap.set("n", "<leader>tv", ":vsplit | terminal<CR>")

vim.keymap.set("n", "<leader>tf", function()
  require("core.floatterm").toggle()
end)
vim.api.nvim_create_autocmd("TermOpen", {
  callback = function()
    vim.cmd("startinsert")
  end
})
vim.keymap.set("t", "<Esc>", [[<C-\><C-n>]])
vim.keymap.set("n", "<leader>t", ":FloatermToggle<CR>")
vim.keymap.set("t", "<leader>t", "<C-\\><C-n>:FloatermToggle<CR>")

vim.keymap.set("n", "<C-a>", "ggVG", { noremap = true, silent = true })
vim.opt.clipboard = "unnamedplus"

vim.keymap.set("v", "<C-c>", '"+y', { noremap = true, silent = true })
vim.keymap.set("n", "<C-c>", '"+yy', { noremap = true, silent = true })


vim.keymap.set("n", "<C-v>", '"+p', { noremap = true, silent = true })
vim.keymap.set("i", "<C-v>", '<Esc>"+pa', { noremap = true, silent = true })
vim.keymap.set("v", "<C-v>", '"+p', { noremap = true, silent = true })

vim.keymap.set("n", "<C-a>", "ggVG", { noremap = true, silent = true })


vim.keymap.set("i", "<C-a>", function()
  vim.cmd("normal! ggVG")
end, { noremap = true, silent = true })

vim.keymap.set("n", "<C-z>", "u", { noremap = true, silent = true })

vim.keymap.set("i", "<C-z>", function()
  vim.cmd("normal! u")
end, { noremap = true, silent = true })

vim.keymap.set("n", "<C-y>", "<C-r>", { noremap = true, silent = true })


vim.keymap.set("i", "<C-y>", function()
  vim.cmd("normal! <C-r>")
end, { noremap = true, silent = true })






