vim.opt_local.commentstring = "\\* %s"
vim.bo.comments = ":\\*" -- continue comments on new lines (not `(*`, pluscal code lives in those)

-- innermost /\ or \/ bullet at the start of a line or definition -> symbol ("" if none), column
local function bullet(lnum)
  local re = [[\v^%([^*]{-}\=\=)?\s*%(%(/\\|\\/)\s*)*\zs%(/\\|\\/)]]
  return unpack(vim.fn.matchstrpos(vim.fn.getline(lnum), re))
end

-- line up new lines with the previous line's bullet
function _G.tla_indent()
  local symbol, col = bullet(vim.v.lnum - 1)
  return symbol ~= "" and col or vim.fn.indent(vim.v.lnum - 1)
end
vim.bo.indentexpr = "v:lua.tla_indent()"
vim.bo.indentkeys = "o,O"

-- and repeat the bullet
local function new_line(key, lnum)
  local symbol = bullet(lnum)
  return symbol ~= "" and key .. symbol .. " " or key
end
local opts = { buffer = true, expr = true, replace_keycodes = false }
vim.keymap.set("n", "o", function() return new_line("o", vim.fn.line(".")) end, opts)
vim.keymap.set("n", "O", function() return new_line("O", vim.fn.line(".") - 1) end, opts)
vim.keymap.set("i", "<CR>", function()
  if vim.fn.getline("."):match("^%s*[/\\][/\\]%s*$") then
    return vim.keycode("<Esc>0C") -- enter on an empty bullet ends the list
  end
  return vim.fn.col(".") == vim.fn.col("$") and new_line("\r", vim.fn.line(".")) or MiniPairs.cr()
end, opts)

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
