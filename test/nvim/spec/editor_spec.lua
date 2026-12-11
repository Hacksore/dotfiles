local lsp = require("test.nvim.support.lsp")

describe("Neovim startup", function()
  it("emits no warnings or errors in messages or startup logs", function()
    assert.same({}, require("test.nvim.support.startup").problems())
  end)
end)

describe("configured language servers", function()
  after_each(function()
    vim.cmd("bwipeout!")
  end)

  it("attaches ts_ls and reports the TypeScript return type mismatch", function()
    lsp.assert_fixture("test/typescript/simple.ts", "typescript", "ts_ls", "2322")
  end)

  it("attaches rust-analyzer and reports the Rust assignment type mismatch", function()
    lsp.assert_fixture("test/rust/src/main.rs", "rust", "rust_analyzer", "E0308")
  end)

  -- it("uses rustfmt.toml tab_spaces for Rust buffer indentation", ...)
  -- it("selects denols for a Deno project with a deno.json root marker", ...)
end)
