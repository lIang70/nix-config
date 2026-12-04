-- Hyprland 0.57 Lua configuration.
-- Loaded from ~/.config/hypr/hyprland.lua via home-manager's extraLuaFiles.

local mod      = "SUPER"
local terminal = "ghostty"
local menu     = "noctalia msg panel-toggle launcher"

---------------------
---- MONITORS ------
---------------------

hl.monitor({
  output   = "",
  mode     = "preferred",
  position = "auto",
  scale    = 1,
})

---------------------
---- ENVIRONMENT ----
---------------------

hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")
hl.env("NIXOS_OZONE_WL", "1")

---------------------
---- LOOK & FEEL ----
---------------------

hl.config({
  general = {
    gaps_in = 5,
    gaps_out = 16,
    border_size = 3,
    col = {
      active_border = {
        colors = { "rgba(33ccffee)", "rgba(00ff99ee)" },
        angle = 45,
      },
      inactive_border = "rgba(595959aa)",
    },
    layout = "dwindle",
    resize_on_border = true,
    allow_tearing = false,
  },

  decoration = {
    rounding = 10,
    active_opacity = 1.0,
    inactive_opacity = 0.97,
    shadow = {
      enabled = true,
      range = 12,
      render_power = 3,
    },
    blur = {
      enabled = true,
      size = 10,
      passes = 3,
      vibrancy = 0.2,
      new_optimizations = true,
    },
  },

  dwindle = {
    preserve_split = true,
    smart_split = false,
  },

  master = {
    new_status = "master",
  },

  input = {
    kb_layout = "us",
    follow_mouse = 1,
    sensitivity = 0,
    touchpad = {
      natural_scroll = true,
      tap_to_click = true,
      disable_while_typing = true,
    },
  },

  misc = {
    force_default_wallpaper = 0,
    disable_hyprland_logo = true,
    disable_splash_rendering = true,
    focus_on_activate = true,
  },

  animations = {
    enabled = true,
  },
})

hl.curve("easeOutQuint", {
  type = "bezier",
  points = { { 0.23, 1 }, { 0.32, 1 } },
})
hl.curve("easeInOutCubic", {
  type = "bezier",
  points = { { 0.65, 0.05 }, { 0.36, 1 } },
})

hl.animation({ leaf = "windows", enabled = true, speed = 5, bezier = "easeOutQuint" })
hl.animation({ leaf = "windowsIn", enabled = true, speed = 4, bezier = "easeOutQuint", style = "popin 85%" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 3, bezier = "easeInOutCubic", style = "popin 80%" })
hl.animation({ leaf = "fade", enabled = true, speed = 6, bezier = "easeOutQuint" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 5, bezier = "easeOutQuint", style = "slide" })

hl.gesture({
  fingers = 3,
  direction = "horizontal",
  action = "workspace",
})

---------------------
---- WINDOW RULES ----
---------------------

hl.window_rule({
  name = "float-pavucontrol",
  match = { class = "^(pavucontrol)$" },
  float = true,
})

hl.window_rule({
  name = "size-pavucontrol",
  match = { class = "^(pavucontrol)$" },
  size = "800 600",
})

hl.window_rule({
  name = "float-btop",
  match = { title = "^(btop)$" },
  float = true,
  size = "1000 640",
})

hl.window_rule({
  name = "float-nm-connection-editor",
  match = { class = "^(nm-connection-editor)$" },
  float = true,
})

hl.window_rule({
  name = "float-blueman",
  match = { class = "^(blueman-manager)$" },
  float = true,
})

hl.window_rule({
  name = "float-picture-in-picture",
  match = { title = "^(Picture-in-Picture)$" },
  float = true,
})

-- Ghostty draws its own 0.92 translucent background; this only dims unfocused windows.
hl.window_rule({
  name = "ghostty-unfocused-opacity",
  match = { class = "^(com[.]mitchellh[.]ghostty)$" },
  opacity = "1.0 0.85",
})

hl.window_rule({
  name = "suppress-maximize",
  match = { class = ".*" },
  suppress_event = "maximize",
})

---------------------
---- KEYBINDINGS -----
---------------------

-- basics
hl.bind(mod .. " + T", hl.dsp.exec_cmd(terminal))
hl.bind(mod .. " + Q", hl.dsp.window.close())
hl.bind(mod .. " + SHIFT + Q", hl.dsp.exit())
hl.bind("ALT + SPACE", hl.dsp.exec_cmd(menu))

-- file managers
hl.bind(mod .. " + E", hl.dsp.exec_cmd(terminal .. " -e yazi"))
hl.bind(mod .. " + SHIFT + E", hl.dsp.exec_cmd("luciole"))

-- resource monitor
hl.bind(mod .. " + B", hl.dsp.exec_cmd(terminal .. " --title=btop -e btop"))

hl.bind(mod .. " + V", hl.dsp.window.float({ action = "toggle" }))
hl.bind(mod .. " + P", hl.dsp.window.pseudo())

-- splits
hl.bind(mod .. " + J", hl.dsp.layout("togglesplit"))
hl.bind(mod .. " + SHIFT + H", hl.dsp.layout("preselect l"))
hl.bind(mod .. " + SHIFT + L", hl.dsp.layout("preselect r"))
hl.bind(mod .. " + SHIFT + K", hl.dsp.layout("preselect u"))
hl.bind(mod .. " + SHIFT + J", hl.dsp.layout("preselect d"))

hl.bind(mod .. " + RETURN", hl.dsp.window.fullscreen({ mode = "fullscreen" }))
hl.bind(mod .. " + SHIFT + RETURN", hl.dsp.window.fullscreen({ mode = "maximized" }))

-- focus
hl.bind(mod .. " + left", hl.dsp.focus({ direction = "left" }))
hl.bind(mod .. " + right", hl.dsp.focus({ direction = "right" }))
hl.bind(mod .. " + up", hl.dsp.focus({ direction = "up" }))
hl.bind(mod .. " + down", hl.dsp.focus({ direction = "down" }))
hl.bind(mod .. " + H", hl.dsp.focus({ direction = "left" }))
hl.bind(mod .. " + L", hl.dsp.focus({ direction = "right" }))
hl.bind(mod .. " + K", hl.dsp.focus({ direction = "up" }))

-- move windows
hl.bind(mod .. " + SHIFT + left", hl.dsp.window.move({ direction = "left" }))
hl.bind(mod .. " + SHIFT + right", hl.dsp.window.move({ direction = "right" }))
hl.bind(mod .. " + SHIFT + up", hl.dsp.window.move({ direction = "up" }))
hl.bind(mod .. " + SHIFT + down", hl.dsp.window.move({ direction = "down" }))

-- workspaces
for i = 1, 6 do
  hl.bind(mod .. " + " .. i, hl.dsp.focus({ workspace = i }))
  hl.bind(mod .. " + SHIFT + " .. i, hl.dsp.window.move({ workspace = i }))
end
hl.bind(mod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mod .. " + mouse_up", hl.dsp.focus({ workspace = "e-1" }))

-- screenshots / lock screen / clipboard
hl.bind(mod .. " + S", hl.dsp.exec_cmd("noctalia msg screenshot-region"))
hl.bind(mod .. " + A", hl.dsp.exec_cmd("noctalia msg screenshot-fullscreen"))
hl.bind(mod .. " + ESCAPE", hl.dsp.exec_cmd("noctalia msg session lock"))
hl.bind(mod .. " + SHIFT + ESCAPE", hl.dsp.exec_cmd("noctalia msg panel-toggle session-menu"))
hl.bind(mod .. " + C", hl.dsp.exec_cmd("noctalia msg panel-toggle clipboard"))
hl.bind(mod .. " + SPACE", hl.dsp.exec_cmd("fcitx5-remote -t"))

-- volume / brightness
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("wpctl set-volume -l 1.4 @DEFAULT_AUDIO_SINK@ 5%+"), { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"), { locked = true, repeating = true })
hl.bind("XF86AudioMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"), { locked = true, repeating = true })
hl.bind("XF86AudioPlay", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true, repeating = true })
hl.bind("XF86AudioNext", hl.dsp.exec_cmd("playerctl next"), { locked = true, repeating = true })
hl.bind("XF86AudioPrev", hl.dsp.exec_cmd("playerctl previous"), { locked = true, repeating = true })
hl.bind("XF86MonBrightnessUp", hl.dsp.exec_cmd("brightnessctl -q s +10%"), { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("brightnessctl -q s 10%-"), { locked = true, repeating = true })

-- mouse move/resize
hl.bind(mod .. " + mouse:272", hl.dsp.window.drag(), { mouse = true })
hl.bind(mod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

---------------------
---- AUTOSTART ------
---------------------

hl.on("hyprland.start", function()
  hl.exec_cmd("fcitx5 -d")
end)
