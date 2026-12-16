
return {
  {
    "neovim/nvim-lspconfig",
    opts = {
      servers = {
        html = {
          settings = {
            html = {
              validate = {
                enable = false,
              },
            },
          },
        },
        tailwindcss = {
          filetypes = {
            "html",
            "css",
            "scss",
            "javascript",
            "javascriptreact",
            "typescript",
            "typescriptreact",
          },
        },
      },
    },
  },
}
