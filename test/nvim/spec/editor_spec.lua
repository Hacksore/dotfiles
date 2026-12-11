local lsp = require("test.nvim.support.lsp")

describe("Neovim startup", function()
  it("opens with clean messages and logs", function()
    assert.same({}, require("test.nvim.support.startup").problems())
  end)
end)

describe("Language servers", function()
  after_each(function()
    vim.cmd("bwipeout!")
  end)

  it("ts_ls attaches and reports TS2322", function()
    lsp.assert_fixture("test/typescript/simple.ts", "typescript", "ts_ls", "2322")
  end)

  it("rust-analyzer attaches and reports E0308", function()
    lsp.assert_fixture("test/rust/src/main.rs", "rust", "rust_analyzer", "E0308")
  end)

  -- it("uses rustfmt.toml tab_spaces for Rust buffer indentation", ...)
  -- it("selects denols for a Deno project with a deno.json root marker", ...)
end)
