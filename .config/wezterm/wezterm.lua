local wezterm = require("wezterm")
local config = wezterm.config_builder()
local act = wezterm.action
local theme = require("theme")

theme.apply_to_config(config)
-- Font
config.font = wezterm.font({
  family = "JetBrainsMono Nerd Font",
  weight = "DemiBold",
})
config.font_size = 20.0

-- Window
config.window_close_confirmation = "AlwaysPrompt"
config.window_decorations = "RESIZE"
config.enable_tab_bar = false
config.window_padding = {
  left = "0.5cell",
  right = "0.5cell",
  top = "0.5cell",
  bottom = "0.5cell",
}

-- the option scripture for good option keys™
config.send_composed_key_when_left_alt_is_pressed = true

-- keys
config.keys = {
  {
    key = "LeftArrow",
    mods = "OPT",
    action = wezterm.action({ SendString = "\x1bb" }),
  },
  {
    key = "RightArrow",
    mods = "OPT",
    action = wezterm.action({ SendString = "\x1bf" }),
  },
  -- allow control + k to move up
  {
    key = "K",
    mods = "CTRL",
    action = wezterm.action.SendKey { key = "K", mods = "CTRL" }
  },
  -- shell to redraw its prompt
  {
    key = "k",
    mods = "SUPER",
    action = act.Multiple({
      act.ClearScrollback("ScrollbackAndViewport"),
      act.SendKey({ key = "L", mods = "CTRL" }),
    }),
  },
}

-- WezTerm also fires this event when it first shows a GUI window.
wezterm.on("window-config-reloaded", function(window)
  local id = tostring(window:window_id())
  if not wezterm.GLOBAL.windows_centered then
    wezterm.GLOBAL.windows_centered = {}
  end
  if wezterm.GLOBAL.windows_centered[id] then
    return
  end

  local screens = wezterm.gui.screens()
  local screen = screens.active
  local x, y = screen.x, screen.y
  local size_scale, position_scale = 1, 1
  if wezterm.target_triple:find("darwin") then
    -- macOS reports bottom-left origins in each display's backing pixels.
    -- set_position uses top-left coordinates in the primary display's pixels.
    size_scale, position_scale = screen.scale, screens.main.scale
    x = screen.x / size_scale
    y = screens.main.height / position_scale - (screen.y + screen.height) / size_scale
  end

  -- Round the 7.5% margins first so opposite edges have the same gap.
  local margin_x = math.floor(screen.width / size_scale * 0.075 + 0.5)
  local margin_y = math.floor(screen.height / size_scale * 0.075 + 0.5)
  local width = screen.width - 2 * margin_x * size_scale
  local height = screen.height - 2 * margin_y * size_scale
  -- Move first so macOS has room to grow the window at its destination.
  window:set_position((x + margin_x) * position_scale, (y + margin_y) * position_scale)
  window:set_inner_size(width, height)
  wezterm.GLOBAL.windows_centered[id] = true
end)

return config
