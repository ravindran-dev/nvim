return function(sign_in)
  local Button = require("leetcode-ui.lines.button.menu")
  local Buttons = require("leetcode-ui.group.buttons.menu")
  local ExitButton = require("leetcode-ui.lines.button.menu.exit")
  local Group = require("leetcode-ui.group")
  local Page = require("leetcode-ui.group.page")
  local Title = require("leetcode-ui.lines.title")

  local page = Page()
  page:insert(require("leetcode-ui.lines.menu-header"))
  page:insert(Title({}, "Sign in"))
  page:insert(Buttons({
    Button("Sign in with browser", {
      icon = "󰖟",
      sc = "s",
      on_press = sign_in,
    }),
    Button("Enter cookie manually", {
      icon = "󱛖",
      sc = "c",
      on_press = require("leetcode.command").cookie_prompt,
    }),
    ExitButton(),
  }))

  local footer = Group({}, { hl = "Number" })
  footer:append("leetcode." .. require("leetcode.config").domain)
  page:insert(footer)
  return page
end
