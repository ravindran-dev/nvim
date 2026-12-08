-- Neovim follows the active Dmon theme, live: `dmon theme set` rewrites
-- tokens.json and every open Neovim repaints within a second.
local M = {}
local path = vim.fn.expand("~/.config/dmon/theme/tokens.json")
local last, watcher

function M.tokens()
  local file = io.open(path, "r")
  if not file then
    return nil
  end
  local text = file:read("*a")
  file:close()
  local ok, data = pcall(vim.json.decode, text)
  if ok and type(data) == "table" and data.colors then
    return data, text
  end
end

function M.apply()
  local data, text = M.tokens()
  if not data then
    return false
  end
  last = text
  local c, light = data.colors, data.mode == "light"
  vim.o.background = light and "light" or "dark"
  require("tokyonight").setup({
    style = light and "day" or "night",
    light_style = "day",
    day_brightness = 0.2,
    cache = false,
    terminal_colors = true,
    styles = { comments = { italic = true }, keywords = { italic = true }, functions = { bold = true } },
    on_colors = function(t)
      t.bg, t.fg, t.fg_dark, t.fg_float = c.bg0, c.fg, c.fg2, c.fg
      t.bg_dark, t.bg_sidebar, t.bg_statusline = c.bg1, c.bg1, c.bg1
      t.bg_float, t.bg_popup, t.bg_highlight = c.surface, c.surface, c.elevated
      t.comment, t.fg_gutter, t.border, t.border_highlight = c.fg3, c.faint, c.border, c.accent
      t.blue, t.green, t.red, t.yellow = c.info, c.success, c.error, c.warning
      t.cyan, t.purple, t.magenta = c.cyan, c.magenta, c.magenta
    end,
    on_highlights = function(hl)
      hl.Cursor = { fg = c.bg0, bg = c.accent }
      hl.lCursor = hl.Cursor
      hl.CursorLine = { bg = c.elevated }
      hl.CursorLineNr = { fg = c.accent, bold = true }
      hl.LineNr = { fg = c.faint }
      hl.FloatBorder = { fg = c.accent, bg = c.surface }
      hl.TelescopeBorder = { fg = c.accent, bg = c.surface }
      hl.DashboardHeader = { fg = c.accent, bold = true }
      hl.DashboardMenu = { fg = c.fg2 }
    end,
  })
  vim.cmd.colorscheme(light and "tokyonight-day" or "tokyonight-night")
  return true
end

function M.setup()
  if not M.apply() then
    return false
  end
  if not watcher then
    watcher = (vim.uv or vim.loop).new_fs_poll()
    watcher:start(path, 1000, vim.schedule_wrap(function()
      local data, text = M.tokens()
      if data and text ~= last then
        M.apply()
        vim.cmd("redraw!")
      end
    end))
  end
  return true
end

return M
