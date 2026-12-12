local assert = require("luassert")
local M = {}

function M.assert_fixture(path, filetype, server, code)
  vim.cmd.edit(vim.fn.fnameescape(path))
  local buf = vim.api.nvim_get_current_buf()
  assert.are.equal(vim.fn.fnamemodify(path, ":p"), vim.api.nvim_buf_get_name(buf))
  assert.are.equal(filetype, vim.bo[buf].filetype)

  local client
  local attached = vim.wait(60000, function()
    client = vim.lsp.get_clients({ bufnr = buf, name = server })[1]
    return client ~= nil
  end, 100)
  -- The bundled luassert types omit the optional failure message.
  ---@diagnostic disable-next-line: redundant-parameter
  assert.is_true(attached, server .. " did not attach to " .. path)

  local namespaces = {
    vim.lsp.diagnostic.get_namespace(client.id, false),
    vim.lsp.diagnostic.get_namespace(client.id, true),
  }
  local received = vim.wait(90000, function()
    for _, namespace in ipairs(namespaces) do
      for _, diagnostic in ipairs(vim.diagnostic.get(buf, { namespace = namespace })) do
        if diagnostic.severity == vim.diagnostic.severity.ERROR and tostring(diagnostic.code) == code then
          return true
        end
      end
    end
    return false
  end, 100)
  local message = ("%s expected %s in %s, got %s"):format(server, code, path, vim.inspect(vim.diagnostic.get(buf)))
  ---@diagnostic disable-next-line: redundant-parameter
  assert.is_true(received, message)
end

return M
