-- core/leetcode_cookie.lua
local browser = require("core.leetcode_browser")

local M = {}

function M.get_browser_cookie()
  local cookie, err = browser.get_cookie()
  if not cookie then
    return nil, "❌ " .. (err or "Failed to read cookie from browser.")
  end
  return browser.format_cookie_header(cookie)
end

return M
