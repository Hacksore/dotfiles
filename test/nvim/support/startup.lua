local M = { notifications = {} }

-- Loaded with --cmd, before init.lua or any plugins can emit a notification.
local notify = vim.notify
vim.notify = function(message, level, ...)
  if level and level >= vim.log.levels.WARN then
    table.insert(M.notifications, tostring(message))
  end
  return notify(message, level, ...)
end

local function collect(lines, source, problems)
  for _, line in ipairs(lines) do
    local lower = line:lower()
    if
      line:match("%f[%w][EW]%d+:")
      or lower:match("%f[%a]warn%f[%A]")
      or lower:match("%f[%a]warning%f[%A]")
      or lower:match("%f[%a]error%f[%A]")
      or lower:match("^err%s")
      or lower:match("^wrn%s")
      or lower:find(" is deprecated", 1, true)
    then
      table.insert(problems, source .. ": " .. line)
    end
  end
end

function M.problems()
  local problems = vim.deepcopy(M.notifications)
  for _, key in ipairs({ "errmsg", "warningmsg" }) do
    if vim.v[key] ~= "" then
      table.insert(problems, "v:" .. key .. ": " .. vim.v[key])
    end
  end
  collect(vim.split(vim.api.nvim_exec2("messages", { output = true }).output, "\n"), ":messages", problems)

  -- Closing 'verbosefile' flushes the startup trace before reading it.
  local verbosefile = vim.o.verbosefile
  vim.o.verbosefile = ""
  collect(vim.fn.readfile(verbosefile), "startup", problems)
  local logfile = vim.env.NVIM_LOG_FILE or (vim.fn.stdpath("log") .. "/nvim.log")
  if vim.fn.filereadable(logfile) == 1 then
    collect(vim.fn.readfile(logfile), "nvim log", problems)
  end
  return problems
end

return M
