vim.opt_local.commentstring = "\\* %s"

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
