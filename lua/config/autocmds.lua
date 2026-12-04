vim.api.nvim_create_autocmd({ "BufWritePre" }, {
  group = vim.api.nvim_create_augroup("TrimWhitespace", { clear = true }),
  desc = "Remove all trailing whitespace on save",
  pattern = { "*" },
  callback = function()
    if vim.g.autoformat == false or vim.b.autoformat == false then
      return
    end
    local save_cursor = vim.fn.getpos(".")
    pcall(function()
      vim.cmd([[keepp %s/\s\+$//e]])
    end)
    vim.fn.setpos(".", save_cursor)
  end,
})

-- only show cursorline in active window normal mode
vim.api.nvim_create_autocmd({ "InsertLeave", "WinEnter", "TabEnter", "TermLeave" }, {
  group = vim.api.nvim_create_augroup("SmartCursorline", { clear = true }),
  desc = "Enable cursorline only in active window",
  callback = function()
    if vim.bo.buftype == "" then
      vim.wo.cursorline = true
    end
  end,
})

vim.api.nvim_create_autocmd({ "InsertEnter", "WinLeave", "TabLeave" }, {
  group = "SmartCursorline",
  desc = "Enable cursorline only in active window",
  callback = function()
    if vim.bo.buftype == "" then
      vim.wo.cursorline = false
    end
  end,
})

vim.api.nvim_create_autocmd({ "BufRead", "FileType" }, {
  group = vim.api.nvim_create_augroup("UnConceal", { clear = true }),
  desc = "Disable conceal for Mentorship-Hour-Log.md",
  pattern = "Mentorship-Hour-Log.md",
  command = "setlocal conceallevel=0",
})

vim.api.nvim_create_autocmd({ "OptionSet", "WinEnter", "VimEnter" }, {
  group = vim.api.nvim_create_augroup("SmartTextWidth", { clear = true }),
  desc = "Enable text width only when wrap is disabled",
  pattern = "wrap",
  callback = function()
    if vim.opt.wrap:get() then
      vim.cmd("setlocal tw=0")
    else
      vim.cmd("setlocal tw=80")
    end
  end,
})

vim.api.nvim_create_autocmd("FileType", {
  desc = "Cycle quickfix list while inside qf window",
  group = vim.api.nvim_create_augroup("CycleQuickFix", { clear = true }),
  pattern = "qf",
  callback = function(event)
    local opts = { buffer = event.buf, silent = true }
    vim.keymap.set("n", "<C-n>", "<cmd>cn<CR>zz<cmd>wincmd p<CR>", opts)
    vim.keymap.set("n", "<C-p>", "<cmd>cN<CR>zz<cmd>wincmd p<CR>", opts)
  end,
})

vim.api.nvim_create_autocmd("TextYankPost", {
  group = vim.api.nvim_create_augroup("SSHClipboard", { clear = true }),
  desc = "Sync pasting with local clipboard while ssh-ed",
  callback = function()
    if os.getenv("SSH_CONNECTION") ~= nil then
      -- vim.highlight.on_yank()
      local copy_to_unnamedplus = require("vim.ui.clipboard.osc52").copy("+")
      copy_to_unnamedplus(vim.v.event.regcontents)
      local copy_to_unnamed = require("vim.ui.clipboard.osc52").copy("*")
      copy_to_unnamed(vim.v.event.regcontents)
    end
  end,
})

-- pluginless autosave
vim.api.nvim_create_autocmd({ "BufLeave", "FocusLost" }, {
  group = vim.api.nvim_create_augroup("AutoSave", { clear = true }),
  desc = "Auto save buffers when focus is lost (skips formatting).",
  callback = function()
    local file_path = vim.fn.expand("%") or ""
    if vim.bo.modifiable and vim.bo.buftype == "" and vim.bo.buflisted and vim.fn.filereadable(file_path) == 1 then
      vim.cmd([[silent noa up]]) -- save but without triggering autocmds (no format)
    end
  end,
})

-- properly set `titlestring` option
vim.api.nvim_create_autocmd({ "BufEnter", "TabNewEntered", "WinEnter", "WinLeave" }, {
  group = vim.api.nvim_create_augroup("titlestring", { clear = true }),
  callback = function()
    require("custom.utils").set_titlestring()
  end,
})

local function remove_from_qflist()
  local idx = vim.fn.line(".")
  local qflist = vim.fn.getqflist()
  table.remove(qflist, idx)
  vim.fn.setqflist(qflist, "r")
  vim.api.nvim_feedkeys(vim.keycode("<Esc>"), "n", true)
end

vim.api.nvim_create_autocmd("BufWinEnter", {
  pattern = "*",
  group = vim.api.nvim_create_augroup("qf", { clear = true }),
  callback = function()
    if vim.bo.buftype == "quickfix" then
      vim.keymap.set({ "n", "v" }, "D", remove_from_qflist, { buffer = true }) -- for VD
      vim.keymap.set("n", "dd", remove_from_qflist, { buffer = true })
      vim.keymap.set("v", "d", remove_from_qflist, { buffer = true })
    end
  end,
})

-- from snacks.lua
vim.api.nvim_create_autocmd("FileType", {
  pattern = "scratch",
  callback = function()
    vim.bo.filetype = "markdown"
    vim.b.autoformat = false
  end,
})

local formats =
  { "png", "jpg", "jpeg", "gif", "bmp", "webp", "tiff", "heic", "avif", "mp4", "mov", "avi", "mkv", "webm", "pdf" }
vim.api.nvim_create_autocmd({ "FileType", "BufReadCmd" }, {
  desc = "Set image filetypes",
  pattern = "*." .. table.concat(formats, ",*."),
  callback = function(e)
    vim.api.nvim_set_option_value("filetype", "image", { buf = e.buf })
    vim.api.nvim_set_option_value("modifiable", false, { buf = e.buf })
    vim.api.nvim_set_option_value("modified", false, { buf = e.buf })
    vim.api.nvim_set_option_value("swapfile", false, { buf = e.buf })
  end,
})

local fts = {
  "*.pvs",
  "*.prl",
  "*.prf",
  "*.jprf",
  "pvs-strategies",
  "*.kyx",
  "*.od",
  "*.objdump",
  "*.service",
  "*.int",
  ".plan",
}

vim.api.nvim_create_autocmd({ "BufReadPost", "BufNewFile", "VimEnter" }, {
  desc = "lazy-load custom filetype definitions",
  pattern = fts,
  callback = function(args)
    vim.filetype.add({
      extension = {
        pvs = "pvs",
        prl = "pvs",
        prf = "pvs",
        jprf = "json",
        kyx = "keymaeraX",
        od = "objdump",
        objdump = "objdump",
        plan = "plan",
        int = "conf",
        rtl = "xml",
      },
      filename = {
        ["pvs-strategies"] = "lisp",
      },
      pattern = {
        [".*%.service"] = "systemd",
        ["%.objdump$"] = "objdump",
        [".plan$"] = "plan",
        ["%.rtl$"] = "rtl",
      },
    })

    -- treesitter mappings
    vim.treesitter.language.register("erlang", "pvs")
    vim.treesitter.language.register("haskell", "keymaeraX")

    -- apply detection to the buffer that triggered this
    local ft = vim.filetype.match({ buf = args.buf })
    if ft then
      vim.bo[args.buf].filetype = ft
    end

    return true -- delete this autocmd!
  end,
})

vim.api.nvim_create_autocmd("TermOpen", {
  group = vim.api.nvim_create_augroup("LazyGit Custom Close Cmd", { clear = true }),
  callback = function()
    if
      vim.bo.filetype == "snacks_terminal"
      and vim.b.snacks_terminal
      and vim.b.snacks_terminal.cmd
      and vim.b.snacks_terminal.cmd[1] == "lazygit"
    then
      vim.keymap.set("t", "\\q", "<cmd>wincmd c<cr>", { desc = "Close LazyGit", buffer = true })
      local lazygit_config_path = vim.fs.normalize(vim.fn.stdpath("cache") .. "/lazygit-theme.yml")

      local check_file = io.open(lazygit_config_path, "rb")
      if check_file then
        local content = check_file:read("*a")
        check_file:close()
        if content:find("customCommands:") then
          return
        end
      end

      local f = io.open(lazygit_config_path, "ab")
      if f then
        f:write("\ncustomCommands:\n")
        f:write("  - key: 'q'\n")
        f:write("    context: 'global'\n")
        f:write("    description: 'Quit (nvim)'\n")
        -- use sstart /min to completely detach the process from lazygit's conpty session
        if vim.g.is_win then
          f:write("    command: ':: Close with \\q!'\n")
        else
          f:write(
            [[    command: 'setsid -f nvim --server "$NVIM" --remote-send "<CMD>wincmd c<CR>" >/dev/null 2>&1']] .. "\n"
          )
        end
        f:close()
      end
    end
  end,
})

-- In :term buffers running pwsh, Ctrl+Enter sends Right arrow (accepts the suggestion)
vim.api.nvim_create_autocmd("TermOpen", {
  callback = function(ev)
    if vim.api.nvim_buf_get_name(ev.buf):match("pwsh") then
      vim.keymap.set("t", "<C-CR>", "<Right>", { buffer = ev.buf })
    end
  end,
})
