-- core/leetcode_browser.lua
local M = {}

local function script_path()
  return vim.fn.stdpath("config") .. "/lua/scripts/get_leetcode_cookie.py"
end

local function python_bin()
  local venv_py = vim.fn.stdpath("data") .. "/leetcode-venv/bin/python3"
  if vim.fn.executable(venv_py) == 1 then
    return venv_py
  end
  return "python3"
end

local login_url = "https://leetcode.com/accounts/login/"
local retry_ms = 5000
local login_window_seconds = 180
local active
local preferred_browser = "firefox"
local browser_bins = {
  brave = { "brave", "brave-browser" },
  chrome = { "google-chrome-stable", "google-chrome" },
  chromium = { "chromium" },
  firefox = { "firefox" },
}

local function notify(message, level)
  vim.notify(message, level or vim.log.levels.INFO, { title = "LeetCode" })
end

local function parse_cookie(out, code)
  if code ~= 0 or not out then
    return nil, "Could not run the LeetCode browser helper."
  end
  if out:find("ERROR: Missing LEETCODE_SESSION or csrftoken cookies in browser", 1, true) then
    return nil, nil
  end
  if out:find("ERROR: browser_cookie3 is not installed", 1, true) then
    return nil, "The LeetCode browser helper needs browser_cookie3."
  end
  local ok, cookie = pcall(vim.json.decode, out)
  if not ok or type(cookie) ~= "table" then
    return nil, "The LeetCode browser helper returned invalid data."
  end
  for _, name in ipairs({ "LEETCODE_SESSION", "csrftoken" }) do
    if type(cookie[name]) ~= "string" or cookie[name] == "" or cookie[name]:find("[;%c]") then
      return nil, "The LeetCode browser session is incomplete."
    end
  end
  return cookie, nil
end

function M.get_cookie()
  local out = vim.fn.system({ python_bin(), script_path() })
  return parse_cookie(out, vim.v.shell_error)
end

function M.format_cookie_header(cookie)
  return string.format("csrftoken=%s; LEETCODE_SESSION=%s", cookie.csrftoken, cookie.LEETCODE_SESSION)
end

local function cache_path()
  local config = require("leetcode.config")
  if not config.storage.cache then
    config.setup()
  end
  return tostring(config.storage.cache:joinpath(config.is_cn and "cookie_cn" or "cookie"))
end

local function finish(flow, message, level)
  if active ~= flow then
    return
  end
  active = nil
  if message then
    notify(message, level)
  end
end

local function open_login(browser)
  for _, binary in ipairs(browser_bins[browser] or {}) do
    if vim.fn.executable(binary) == 1 then
      if vim.env.SWAYSOCK and vim.fn.executable("swaymsg") == 1 then
        local command = "exec " .. vim.fn.shellescape(binary) .. " " .. vim.fn.shellescape(login_url)
        vim.fn.system({ "swaymsg", "--quiet", command })
        if vim.v.shell_error == 0 then
          return true
        end
      end
      local job = vim.fn.jobstart({ binary, login_url }, { detach = true })
      if job > 0 then
        return true
      end
    end
  end
  return vim.ui.open(login_url)
end

local check

local function wait_for_login(flow)
  if not flow.interactive then
    finish(flow)
    return
  end

  if not flow.deadline then
    local browser = open_login(flow.browser)
    if not browser then
      finish(flow, "Could not open LeetCode. Sign in at leetcode.com, then run :LeetSync.",
        vim.log.levels.WARN)
      return
    end
    flow.deadline = vim.uv.hrtime() + login_window_seconds * 1e9
    notify("Finish signing in on LeetCode in your browser. Neovim will sync automatically.")
  elseif vim.uv.hrtime() >= flow.deadline then
    finish(flow, "Sign-in timed out. Run :LeetSync to try again.", vim.log.levels.WARN)
    return
  end

  vim.defer_fn(function()
    if active == flow then
      check(flow)
    end
  end, retry_ms)
end

local function save_session(flow, cookie)
  local file = cache_path()
  local plugin = require("leetcode.cache.cookie")
  local ok, auth_error = pcall(plugin.set, M.format_cookie_header(cookie))
  if vim.fn.filereadable(file) == 1 then
    vim.uv.fs_chmod(file, 384) -- 0600
  end

  if not ok or auth_error then
    local reason = ok and tostring(auth_error or ""):lower() or ""
    if reason:find("cookie expired", 1, true) or reason == "sign-in failed" then
      flow.skipped[vim.fn.sha256(cookie.LEETCODE_SESSION)] = true
      if browser_bins[cookie.browser] then
        flow.browser = cookie.browser
      end
      wait_for_login(flow)
      return
    end

    if reason:find("verify your email", 1, true) then
      finish(flow, flow.interactive and "Verify your email address on LeetCode, then run :LeetSync." or nil,
        vim.log.levels.WARN)
      return
    end
    if flow.interactive then
      finish(flow, "LeetCode could not verify the browser session. Check your connection and sign-in, then retry.",
        vim.log.levels.WARN)
    else
      finish(flow)
    end
    return
  end
  finish(flow, flow.interactive and "LeetCode synced. Open :Leet to pick a problem." or nil)
  local state = rawget(_G, "_Lc_state")
  if state and state.menu then
    pcall(require("leetcode.command").start_user_session)
  end
end

check = function(flow)
  local command = { python_bin(), script_path() }
  if flow.browser then
    vim.list_extend(command, { "--browser", flow.browser })
  end
  for digest in pairs(flow.skipped) do
    vim.list_extend(command, { "--skip-session", digest })
  end
  local ok, process = pcall(vim.system, command, {
    text = true,
    timeout = 8000,
  }, function(result)
    vim.schedule(function()
      if active ~= flow then
        return
      end
      flow.process = nil
      local cookie, err = parse_cookie(result.stdout, result.code)
      if cookie then
        save_session(flow, cookie)
      elseif err then
        finish(flow, flow.interactive and err or nil, vim.log.levels.WARN)
      else
        wait_for_login(flow)
      end
    end)
  end)
  if ok then
    flow.process = process
  else
    finish(flow, flow.interactive and "Could not start the LeetCode browser helper." or nil, vim.log.levels.WARN)
  end
end

local function start(interactive, browser)
  if active and browser and active.browser ~= browser then
    local previous = active
    active = nil
    if previous.process then
      pcall(previous.process.kill, previous.process, 15)
    end
  end
  if active then
    if interactive then
      if active.interactive then
        local name = active.browser == "firefox" and "Firefox" or active.browser or "your browser"
        if active.deadline then
          notify("Waiting for LeetCode sign-in in " .. name .. ". Sync resumes when you finish.")
        else
          notify("Checking the LeetCode session in " .. name .. ".")
        end
      else
        active.interactive = true
      end
    end
    return
  end
  if not interactive and vim.fn.filereadable(cache_path()) == 1 then
    return
  end
  local flow = { interactive = interactive, browser = browser, skipped = {} }
  active = flow
  check(flow)
end

function M.auto_sync()
  if #vim.api.nvim_list_uis() > 0 then
    start(false, preferred_browser)
  end
end

function M.sync(browser)
  if browser and not browser_bins[browser] then
    notify("Choose brave, chrome, chromium, or firefox.", vim.log.levels.WARN)
    return
  end
  start(true, browser or preferred_browser)
end

function M.setup()
  package.loaded["leetcode-ui.group.page.signin"] = require("core.leetcode_signin")(function()
    M.sync()
  end)
  vim.cmd([[cnoreabbrev <expr> leet getcmdtype() ==# ':' && getcmdline() ==# 'leet' ? 'Leet' : 'leet']])
  vim.api.nvim_create_user_command("LeetSync", function(args)
    M.sync(args.args ~= "" and args.args or nil)
  end, {
    nargs = "?",
    complete = function(prefix)
      return vim.tbl_filter(function(name)
        return vim.startswith(name, prefix)
      end, { "brave", "chrome", "chromium", "firefox" })
    end,
    desc = "Sign in to LeetCode and sync automatically",
  })
  vim.api.nvim_create_user_command("LeetSyncCancel", function()
    local flow = active
    if flow then
      finish(flow, "LeetCode sync cancelled.")
      if flow.process then
        pcall(flow.process.kill, flow.process, 15)
      end
    end
  end, { desc = "Cancel the pending LeetCode sign-in" })
end

return M
