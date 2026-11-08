return {
  {
    "stevearc/conform.nvim",
    ---@param opts conform.setupOpts
    opts = function(_, opts)
      for _, ft in ipairs({
        "astro",
        "css",
        "graphql",
        "javascript",
        "javascriptreact",
        "json",
        "jsonc",
        "scss",
        "svelte",
        "typescript",
        "typescriptreact",
      }) do
        opts.formatters_by_ft[ft] = { "biome-check", "prettier", stop_after_first = true }
      end
      opts.formatters_by_ft.vue = { "biome", "prettier", stop_after_first = true }

      -- Prefer the daemon for each Prettier route, retaining the CLI if it is unavailable.
      for _, formatters in pairs(opts.formatters_by_ft) do
        if type(formatters) == "table" then
          for index, name in ipairs(formatters) do
            if name == "prettier" then
              table.insert(formatters, index, "prettierd")
              formatters.stop_after_first = true
              break
            end
          end
        end
      end

      -- Let each project choose its SQL dialect in .sqlfluff.
      opts.formatters.sqlfluff = { args = { "format", "-" } }

      -- Built-in cwd detection requires project config, including Prettier's package.json field.
      -- Replacing Prettier's override also removes LazyVim's global binary/parser probes.
      for _, name in ipairs({ "prettier", "prettierd", "biome", "biome-check" }) do
        opts.formatters[name] = { require_cwd = true }
      end
    end,
  },
  {
    "mason-org/mason.nvim",
    opts = { ensure_installed = { "prettierd" } },
  },
}
