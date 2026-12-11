local M = {}

local util = require("hacksore.utils.test.lsp")

local function test()
  print("⌛ Starting typescript LSP validation...")
  local buf_info = util.get_buffer_info()

  util.wait_for_diagnostics(buf_info.buf, util.TYPESCRIPT_CLIENT_NAME)

  local diagnostics = vim.diagnostic.get(buf_info.buf)
  if #diagnostics == 0 then
    print("❌ ERROR: No diagnostics found. LSP might not be working correctly.")
    vim.cmd("cquit 1")
    return
  end

  print("📊 Typescript diagnostics found: " .. #diagnostics)
  for id, diag in ipairs(diagnostics) do
    print("  [" .. id .. "] " .. diag.message)
  end

  local expected = "Type 'number' is not assignable to type 'string'."
  assert(diagnostics[1].message == expected, "Unexpected diagnostic: " .. diagnostics[1].message)

  print("✅ LSP validation completed successfully!\n")
end

vim.api.nvim_create_user_command("TestLSPTypescript", test, {})

return M
