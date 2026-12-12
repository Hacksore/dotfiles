describe("Plugin maintenance", function()
  it("lazy.nvim finishes without failed tasks", function()
    local lazy = require("lazy")
    vim.cmd(vim.env.NVIM_FROZEN_LOCK == "1" and "Lazy! restore" or "Lazy! update")
    local failures = {}
    for _, plugin in ipairs(lazy.plugins()) do
      for _, task in ipairs(plugin._.tasks or {}) do
        if task:has_errors() then
          table.insert(failures, plugin.name .. "/" .. task.name .. ": " .. task:output())
        end
      end
    end
    assert.same({}, failures)
  end)

  it("updates the Mason registry", function()
    local registry = require("mason-registry")
    local updated, failure
    registry:once("update:success", function()
      updated = true
    end)
    registry:once("update:failed", function(errors)
      failure = vim.inspect(errors)
    end)

    -- :MasonUpdate runs synchronously in a headless editor.
    vim.cmd.MasonUpdate()
    ---@diagnostic disable-next-line: redundant-parameter
    assert.is_true(updated, failure or "MasonUpdate returned without updating the registry")
  end)
end)
