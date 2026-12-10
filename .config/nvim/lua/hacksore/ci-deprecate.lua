-- In CI, fail when this config calls a deprecated Neovim API.
-- Frames under stdpath("data") (lazy.nvim, mason) are plugins and are ignored.

local DEPRECATION_LOG = "/tmp/nvim-user-config-deprecations"

if type(vim.deprecate) ~= "function" then
  return
end

local function add_root(list, path)
  if type(path) ~= "string" or path == "" then
    return
  end
  list[#list + 1] = path
  local resolved = vim.uv.fs_realpath(path)
  if resolved and resolved ~= path then
    list[#list + 1] = resolved
  end
end

local function roots(kind)
  local found = {}
  add_root(found, vim.fn.stdpath(kind))
  return found
end

local config_roots = roots("config")
local data_roots = roots("data")

local function under(path, root_list)
  for _, root in ipairs(root_list) do
    if path == root or path:sub(1, #root + 1) == root .. "/" then
      return true
    end
  end
  return false
end

local function strip_at(source)
  if source:sub(1, 1) == "@" then
    return source:sub(2)
  end
  return source
end

--- First non-runtime frame walking out from vim.deprecate's caller.
--- @return "user"|"plugin"|nil
--- @return string|nil
local function caller_owner()
  for level = 3, 40 do
    local info = debug.getinfo(level, "S")
    if not info then
      return nil, nil
    end
    local raw = info.source or ""
    if raw ~= "" and raw:sub(1, 1) ~= "=" then
      local path = strip_at(raw)
      if not path:find("ci-deprecate.lua", 1, true) then
        local resolved = vim.uv.fs_realpath(path) or path
        local plugin = under(path, data_roots)
          or under(resolved, data_roots)
          or path:find("/lazy/", 1, true) ~= nil
          or path:find("/mason/", 1, true) ~= nil
        if plugin then
          return "plugin", path
        end
        local user = under(path, config_roots)
          or under(resolved, config_roots)
          or path:find("/lua/hacksore/", 1, true) ~= nil
          or path:find("/.config/nvim/init.lua", 1, true) ~= nil
        if user then
          return "user", path
        end
      end
    end
  end
  return nil, nil
end

local function record(message)
  io.stderr:write("\n" .. message .. "\n")
  local file = io.open(DEPRECATION_LOG, "a")
  if file then
    file:write(message, "\n")
    file:close()
  end
end

local original = vim.deprecate

vim.deprecate = function(name, alternative, version, plugin, backtrace)
  local owner, source = caller_owner()
  if owner == "user" then
    local message = string.format(
      "User config deprecation in %s: %s (use %s; removed in %s)\n%s",
      source or "unknown",
      tostring(name),
      tostring(alternative),
      tostring(version),
      debug.traceback("", 2)
    )
    record(message)
    error(message, 0)
  end
  return original(name, alternative, version, plugin, backtrace)
end
