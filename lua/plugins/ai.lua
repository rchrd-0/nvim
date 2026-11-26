local in_herdr = vim.env.HERDR_ENV == "1"
-- Prefer Herdr if both markers are inherited from nested terminal sessions.
local in_rex = not in_herdr and (vim.env.REX_BLOCK or "") ~= ""

local disabled_paths = {
  -- "$HOME/Library/CloudStorage/OneDrive-Personal/05_Obsidian",
}

local function is_disabled_path(bufname)
  for _, path in ipairs(disabled_paths) do
    if string.find(bufname, vim.fn.expand(path), 1, true) ~= nil then
      return true
    end
  end

  return false
end

local function copilot_nes_jump_or_apply()
  if not vim.b.nes_state then
    return false
  end

  local nes_api = require("copilot.nes.api")
  if nes_api.nes_walk_cursor_start_edit() then
    return true
  end

  if nes_api.nes_apply_pending_nes() then
    nes_api.nes_walk_cursor_end_edit()
    return true
  end

  return false
end

local function setup_copilot_ai_nes()
  LazyVim.cmp.actions.ai_nes = function()
    if copilot_nes_jump_or_apply() then
      return true
    end
  end
end

return {
  {
    "zbirenbaum/copilot.lua",
    dependencies = { "copilotlsp-nvim/copilot-lsp" },
    init = setup_copilot_ai_nes,
    keys = {
      {
        "<tab>",
        function()
          return copilot_nes_jump_or_apply() and "" or "<tab>"
        end,
        mode = "n",
        expr = true,
        desc = "Goto/Apply Next Edit Suggestion",
      },
    },
    opts = function(_, opts)
      opts.suggestion = vim.tbl_deep_extend("force", opts.suggestion or {}, {
        enabled = true,
        auto_trigger = true,
        keymap = {
          accept = "<M-l>",
          accept_word = false,
          accept_line = "<M-.>",
          next = "<M-]>",
          prev = "<M-[>",
          dismiss = "<C-]>",
        },
      })
      opts.filetypes = {
        bigfile = false,
        harpoon = false,
        snacks_input = false,
        snacks_notif = false,
        snacks_picker_input = false,
        trouble = false,
      }
      opts.should_attach = function(_, bufname)
        return not is_disabled_path(bufname)
      end
      opts.nes = vim.tbl_deep_extend("force", opts.nes or {}, {
        enabled = true,
        auto_trigger = true,
        keymap = {
          accept_and_goto = false,
          accept = false,
          dismiss = "<Esc>",
        },
      })
    end,
  },
  {
    "ChmaraX/herdr-nvim",
    cond = in_herdr,
    event = "VeryLazy",
    cmd = "Herdr",
    -- Only annotations and references; the sidebar is a separate Herdr plugin.
    opts = {
      prefix = "<leader>a",
      keymaps = true,
      clear_after_send = true,
    },
  },
  {
    "rawnly/rex.nvim",
    main = "rex-nvim",
    cond = in_rex,
    event = "VeryLazy",
    cmd = "Rex",
    config = function(_, opts)
      -- rex.nvim's RPC client needs the socket, which Rex may leave unset.
      if (vim.env.REX_SERVER or "") == "" and vim.fn.executable("rex") == 1 then
        local result = vim.system({ "rex", "--autostart=false", "whoami", "--json" }, { text = true }):wait(1000)
        if result.code == 0 then
          local ok, info = pcall(vim.json.decode, result.stdout)
          if ok and type(info) == "table" and type(info.endpoint) == "string" then
            vim.env.REX_SERVER = info.endpoint
          end
        end
      end
      require("rex-nvim").setup(opts)
    end,
    opts = {
      prefix = "<leader>a",
      keymaps = true,
      clear_after_send = true,
    },
  },
  {
    "folke/which-key.nvim",
    optional = true,
    opts = {
      spec = (in_herdr or in_rex) and {
        { "<leader>a", group = "agent", mode = { "n", "x" } },
      } or {},
    },
  },
}
