vim.opt_local.commentstring = "\\* %s"
vim.bo.comments = ":\\*" -- continue comments on new lines (not `(*`, pluscal code lives in those)

-- innermost leading /\ or \/ bullet of a line -> its byte position, symbol
local function get_bullet(lnum)
  local line = vim.fn.getline(lnum)
  if line:match("^%s*\\%*") then -- comment
    return
  end
  -- bullets only count at the start of a line or definition, not in `a /\ b`
  local pos = line:match("^.-==%s*()[/\\][/\\]") or line:match("^%s*()")
  local bullet
  while line:match("^/\\", pos) or line:match("^\\/", pos) do
    bullet = pos
    pos = line:match("^..%s*()", pos)
  end
  if bullet then
    return bullet, line:sub(bullet, bullet + 1)
  end
end

-- line up new lines with the previous line's bullet
function _G.tla_indent()
  local lnum = vim.v.lnum - 1
  local pos = get_bullet(lnum)
  return pos and vim.fn.strdisplaywidth(vim.fn.getline(lnum):sub(1, pos - 1)) or vim.fn.indent(lnum)
end
vim.opt_local.indentexpr = "v:lua.tla_indent()"
vim.opt_local.indentkeys = "o,O" -- only for new lines, don't re-indent while typing

-- continue bullet lists: repeat the bullet on the new line
local function continue_list(key, lnum_offset)
  local _, symbol = get_bullet(vim.fn.line(".") + lnum_offset)
  return key .. (symbol and symbol .. " " or "")
end
local expr = { buffer = true, expr = true, replace_keycodes = false }
vim.keymap.set("n", "o", function() return continue_list("o", 0) end, expr)
vim.keymap.set("n", "O", function() return continue_list("O", -1) end, expr)
vim.keymap.set("i", "<CR>", function()
  local line, col = vim.api.nvim_get_current_line(), vim.fn.col(".")
  if line:match("^%s*/\\%s*$") or line:match("^%s*\\/%s*$") then
    return vim.keycode("<Esc>0C") -- enter on an empty bullet ends the list
  elseif line:sub(col):match("^%s*$") and get_bullet(vim.fn.line(".")) then
    return continue_list("\r", 0)
  end
  return _G.MiniPairs and MiniPairs.cr() or "\r"
end, expr)

-- the way back is in cfg.lua
vim.keymap.set("n", "<leader>ch", function()
  vim.cmd.edit(vim.fn.fnameescape(vim.fn.expand("%:p:r") .. ".cfg"))
end, { buffer = true, desc = "Switch to .cfg (TLA+)" })

-- pretty print: <spec>.pdf next to the spec, then open it
vim.keymap.set("n", "<leader>cp", function()
  vim.cmd("silent update")
  local tmp = vim.fn.tempname() -- for latex's extra files
  vim.fn.mkdir(tmp, "p")
  -- stylua: ignore
  local cmd = {
    "java", "-cp", "C:/Tools/tla/tla2tools.jar", "tla2tex.TLA", "-shade", "-nops",
    "-latexCommand", "pdflatex", "-latexOutputExt", "pdf", "-metadir", tmp, vim.fn.expand("%:t"),
  }
  local pdf = vim.fn.expand("%:p:r") .. ".pdf"
  Snacks.notify.info("Generating pdf", { id = "tla_pdf" })
  vim.system(cmd, { cwd = vim.fn.expand("%:p:h"), text = true }, function(job)
    vim.schedule(function()
      vim.fn.delete(tmp, "rf")
      if job.code == 0 then
        Snacks.notify.info("Done!", { id = "tla_pdf" })
        vim.ui.open(pdf)
      else
        Snacks.notify.error(job.stdout .. job.stderr, { id = "tla_pdf" })
      end
    end)
  end)
end, { buffer = true, desc = "TLA+ Pretty Print (pdf)" })
