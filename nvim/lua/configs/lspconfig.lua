-- load defaults i.e lua_lsp (also sets capabilities, on_init and keymaps for every server)
require("nvchad.configs.lspconfig").defaults()

vim.lsp.config("pyright", { filetypes = { "python" } })

vim.lsp.config("gopls", {
  settings = {
    gopls = {
      analyses = {
        unusedparams = true,
      },
      staticcheck = true,
      gofumpt = true,
    },
  },
})

-- eslint: fix everything on save (the base on_attach creates :LspEslintFixAll)
local eslint_on_attach = vim.lsp.config.eslint.on_attach
vim.lsp.config("eslint", {
  on_attach = function(client, bufnr)
    if eslint_on_attach then
      eslint_on_attach(client, bufnr)
    end
    vim.api.nvim_create_autocmd("BufWritePre", {
      buffer = bufnr,
      command = "LspEslintFixAll",
    })
  end,
})

vim.lsp.enable { "html", "cssls", "ts_ls", "pyright", "gopls", "eslint" }
