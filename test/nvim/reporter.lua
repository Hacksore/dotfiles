-- Keep each tree together even when a plugin writes progress during a test.
return function()
  local busted = require("busted")
  local handler = require("busted.outputHandlers.base")()
  local rows = {}
  local depth = 0
  local color = os.getenv("NVIM_TEST_COLOR") == "1"

  local function paint(code, text)
    return color and ("\27[" .. code .. "m" .. text .. "\27[0m") or text
  end

  local function duration(seconds)
    return seconds < 1 and ("%.0fms"):format(seconds * 1000) or ("%.2fs"):format(seconds)
  end

  busted.subscribe({ "file", "start" }, function(file)
    table.insert(rows, paint("1", file.name))
    return nil, true
  end)

  busted.subscribe({ "describe", "start" }, function(group)
    depth = depth + 1
    table.insert(rows, string.rep("  ", depth) .. group.name)
    return nil, true
  end)

  busted.subscribe({ "describe", "end" }, function()
    depth = depth - 1
    return nil, true
  end)

  local marks = {
    success = paint("1;32", "✓"),
    pending = paint("33", "↓"),
    failure = paint("1;31", "×"),
    error = paint("1;31", "×"),
  }
  busted.subscribe({ "test", "end" }, function(test, _, status)
    table.insert(
      rows,
      string.rep("  ", depth + 1) .. marks[status] .. " " .. test.name .. "  " .. paint("2", duration(test.duration))
    )
    return nil, true
  end)

  busted.subscribe({ "suite", "end" }, function(suite)
    for _, problems in ipairs({ handler.failures, handler.errors }) do
      for _, problem in ipairs(problems) do
        table.insert(rows, "\n" .. paint("31", "FAIL") .. "  " .. problem.name)
        table.insert(rows, type(problem.message) == "string" and problem.message or vim.inspect(problem.message))
        if problem.trace and problem.trace.traceback then
          table.insert(rows, problem.trace.traceback)
        end
      end
    end

    local totals = { paint("32", handler.successesCount .. " passed") }
    if handler.failuresCount > 0 then
      table.insert(totals, paint("31", handler.failuresCount .. " failed"))
    end
    if handler.errorsCount > 0 then
      table.insert(totals, paint("31", handler.errorsCount .. (handler.errorsCount == 1 and " error" or " errors")))
    end
    if handler.pendingsCount > 0 then
      table.insert(totals, paint("33", handler.pendingsCount .. " skipped"))
    end
    table.insert(rows, "\nTests  " .. table.concat(totals, " · ") .. "  " .. paint("2", duration(suite.duration)))
    io.write("\n", table.concat(rows, "\n"), "\n")
    io.flush()
    rows = {}
    return nil, true
  end)

  return handler
end
