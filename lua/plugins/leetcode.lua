-- plugins/leetcode.lua
require("leetcode").setup({
  arg = "leetcode",
  lang = "python3",

  storage = {
    home = vim.fn.expand("~/.leetcode"),
    cache = vim.fn.stdpath("cache") .. "/leetcode",
  },

  -- Allow opening :Leet even when other buffers/files are already open
  plugins = {
    non_standalone = true,
  },

  picker = {
    provider = "telescope",
  },

  editor = {
    reset_previous_code = true,
    fold_imports = true,
  },

  console = {
    open_on_runcode = true,
    dir = "row",
    size = {
      width = "90%",
      height = "75%",
    },
    result = {
      size = "60%",
    },
    testcase = {
      virt_text = true,
      size = "40%",
    },
  },

  description = {
    position = "left",
    width = "40%",
    show_stats = true,
  },

  image_support = false,
})


local browser = require("core.leetcode_browser")
browser.setup()
if vim.v.vim_did_enter == 1 then
  browser.auto_sync()
else
  vim.api.nvim_create_autocmd("VimEnter", {
    once = true,
    callback = browser.auto_sync,
  })
end
