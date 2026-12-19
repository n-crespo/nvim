-- output of the tla runner (R in a .tla file): follow "line 22, col 5 to line 23, col 21 of module X"

-- location on the cursor line, or above it in the same paragraph (the header of a state)
local function get_location()
  for lnum = vim.fn.line("."), 1, -1 do
    local line = vim.fn.getline(lnum)
    local l1, c1, l2, c2, rest = line:match("[Ll]ine (%d+), col%a* (%d+) to line (%d+), col%a* (%d+) (.*)")
    if l1 then
      local module = rest:match("^of module ([%w_]+)") or rest:match("^in ([%w_]+)")
      local file = vim.b.runner_dir .. "/" .. (module or "") .. ".tla"
      if not vim.uv.fs_stat(file) then -- standard modules are inside the jar
        break
      end
      local buf = vim.fn.bufadd(file)
      vim.fn.bufload(buf)
      return { buf = buf, from = { l1 - 1, c1 - 1 }, to = { l2 - 1, tonumber(c2) } }
    elseif line == "" then
      break
    end
  end
  vim.notify("No source location here")
end

vim.keymap.set("n", "<CR>", function()
  local loc = get_location()
  if not loc then
    return
  end
  local win = vim.fn.bufwinid(loc.buf)
  if win ~= -1 then
    vim.api.nvim_set_current_win(win)
  else
    vim.cmd("aboveleft sbuffer " .. loc.buf)
  end
  vim.bo[loc.buf].buflisted = true
  vim.cmd("normal! m'")
  vim.api.nvim_win_set_cursor(0, { math.min(loc.from[1] + 1, vim.fn.line("$")), loc.from[2] })
  vim.cmd("normal! zv")
  vim.hl.range(loc.buf, vim.api.nvim_create_namespace("tlc"), "Visual", loc.from, loc.to, { timeout = 500 })
end, { buffer = true, desc = "Go to source" })

vim.keymap.set("n", "K", function()
  local loc = get_location()
  if not loc then
    return
  end
  -- start at the definition's name, it can be above the reported range
  local lines = vim.api.nvim_buf_get_lines(loc.buf, 0, loc.to[1] + 1, false)
  local first = math.min(loc.from[1] + 1, #lines)
  while first > 1 and not lines[first]:match("^%S") do
    first = first - 1
  end
  local buf = vim.lsp.util.open_floating_preview(vim.list_slice(lines, first), "", { border = "rounded", focus_id = "tlc" })
  pcall(vim.treesitter.start, buf, "tlaplus")
end, { buffer = true, desc = "Preview source" })
