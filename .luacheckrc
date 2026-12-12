---@diagnostic disable: lowercase-global, undefined-global
cache = true
std = "luajit"
self = false
max_line_length = 180
globals = { "vim", "describe", "it", "use" }

files["test/nvim/**/*.lua"] = {
  std = "luajit+busted",
  globals = { "arg" },
}
