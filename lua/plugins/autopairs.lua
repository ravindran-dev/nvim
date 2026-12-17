-- lua/plugins/autopairs.lua
local status_ok, npairs = pcall(require, "nvim-autopairs")
if not status_ok then
  return
end

npairs.setup({
  check_ts = true,
  ts_config = {
    lua = { "string" },
    javascript = { "template_string" },
    cpp = { "string_literal", "raw_string_literal", "char_literal", "comment" },
    c = { "string_literal", "char_literal", "comment" },
  },
  disable_filetype = { "TelescopePrompt", "spectre_panel" },
  fast_wrap = {
    map = "<M-e>",
    chars = { "{", "[", "(", '"', "'" },
    pattern = [=[[%'%"%>%]%)%}%,]]=],
    end_key = "$",
    keys = "qwertyuiopzxcvbnmasdfghjkl",
    check_comma = true,
    highlight = "PmenuSel",
    highlight_grey = "LineNr",
  },
})

local cmp_autopairs_ok, cmp_autopairs = pcall(require, "nvim-autopairs.completion.cmp")
if cmp_autopairs_ok then
  local cmp_ok, cmp = pcall(require, "cmp")
  if cmp_ok then
    cmp.event:on("confirm_done", cmp_autopairs.on_confirm_done())
  end
end
