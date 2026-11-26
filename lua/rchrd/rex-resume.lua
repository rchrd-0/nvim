local token = vim.env.OSC7577_TOKEN
vim.env.OSC7577_TOKEN = nil

local pane = (vim.env.REX_BLOCK or ""):match("^block:([%w%-]+)$")
if not token or not pane then
  return
end

local directory = vim.fn.stdpath("state") .. "/sessions/rex"
local checkpoint = directory .. "/" .. pane .. ".vim"
local group = vim.api.nvim_create_augroup("RexResume", { clear = true })
local last_save = 0

local function report()
  local argv = vim.tbl_map(vim.base64.encode, { "nvim", "-S", checkpoint })
  -- Neovim's TUI is the parent of the editor process that runs this file.
  local body = ("pid=%d:time=%d:argv=%s"):format(vim.uv.os_getppid(), os.time(), table.concat(argv, ","))
  local mac = vim.fn.sha256(body .. ":" .. token)
  assert(io.stderr:write("\27]7577;", body, ":mac=", mac, "\27\\"))
  assert(io.stderr:flush())
end

local function save()
  if #vim.api.nvim_list_uis() == 0 then
    return
  end
  local has_file = vim.iter(vim.api.nvim_list_bufs()):any(function(buf)
    return vim.bo[buf].buflisted and vim.bo[buf].buftype == "" and vim.api.nvim_buf_get_name(buf) ~= ""
  end)
  if not has_file then
    return
  end

  vim.fn.mkdir(directory, "p", 448)
  local previous_session = vim.v.this_session
  local pending = checkpoint .. ".tmp"
  local saved, err = pcall(vim.cmd.mksession, { args = { pending }, bang = true })
  vim.v.this_session = previous_session
  if not saved then
    vim.notify(tostring(err), vim.log.levels.ERROR)
    return
  end
  local renamed, rename_error = vim.uv.fs_rename(pending, checkpoint)
  if not renamed then
    vim.notify(tostring(rename_error), vim.log.levels.ERROR)
    return
  end

  last_save = os.time()
  report()
end

vim.api.nvim_create_user_command("RexCheckpoint", save, { desc = "Save this Rex pane's editor session" })
vim.api.nvim_create_autocmd({ "VimEnter", "CursorHold" }, {
  group = group,
  callback = function()
    if os.time() - last_save >= 15 then
      save()
    end
  end,
})
vim.api.nvim_create_autocmd("SessionLoadPost", {
  group = group,
  callback = function()
    if vim.v.this_session == checkpoint then
      last_save = os.time()
      report()
    else
      save()
    end
  end,
})
