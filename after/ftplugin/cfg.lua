-- tla+ model config: only when there is a spec with the same name
local spec = vim.fn.expand("%:p:r") .. ".tla"
if vim.uv.fs_stat(spec) then
  vim.keymap.set("n", "<leader>ch", function()
    vim.cmd.edit(vim.fn.fnameescape(spec))
  end, { buffer = true, desc = "Switch to .tla (TLA+)" })
end
