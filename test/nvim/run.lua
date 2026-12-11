-- Run Busted inside the initialized editor so specs can use its real buffers and clients.
local function run()
  arg = { [0] = "busted", "--verbose", "--output=test/nvim/reporter.lua", assert(vim.env.NVIM_SPEC) }
  require("busted.runner")({ standalone = false })
end

vim.api.nvim_create_autocmd("VimEnter", {
  once = true,
  callback = function()
    vim.schedule(function()
      local ok, err = xpcall(run, debug.traceback)
      if not ok then
        -- Busted already prints assertion failures and can raise a nil error.
        if err then
          io.stderr:write(tostring(err) .. "\n")
        end
        vim.cmd("cquit 1")
      end
      vim.cmd("qa!")
    end)
  end,
})
