-- Debug helper for "why does my terminal run Windows PowerShell instead of pwsh?"
--
-- How the terminal shell is chosen in this config:
--   1. lua/plugins/all.lua (snacks opts) calls LazyVim.terminal.setup("pwsh") on Windows.
--      It sets vim.o.shell = "pwsh" if vim.fn.executable("pwsh") == 1, otherwise
--      falls back to "powershell" WITHOUT any warning.
--   2. Snacks.terminal (<C-q>, floating term) and :terminal start `vim.o.shell`
--      as it is at the moment the terminal is created.
--   3. Snacks reuses an existing terminal for the same id, so a terminal opened
--      once with the wrong shell keeps that shell until it is closed.
--
-- Usage:
--   :ShellDebug  -> opens a report (current shell, who set it, PATH, and the
--                  real process behind every open terminal buffer)
--
-- setup() is called from lua/config/options.lua so it can trace every
-- `vim.o.shell = ...` assignment from startup on, with a stack trace.

local M = {}

---@type {time: string, from: string?, to: string, how: string, trace: string}[]
M.log = {}

local function short_trace()
  local lines = vim.split(debug.traceback("", 3), "\n", { trimempty = true })
  local out = {}
  for _, l in ipairs(lines) do
    -- skip the traceback header and our own frames
    if not l:match("^stack traceback") and not l:match("shell_debug") then
      out[#out + 1] = "    " .. vim.trim(l)
    end
    if #out >= 8 then
      break
    end
  end
  return table.concat(out, "\n")
end

local function record(from, to, how)
  M.log[#M.log + 1] = {
    time = os.date("%H:%M:%S"),
    from = from,
    to = to,
    how = how,
    trace = short_trace(),
  }
end

--- name of the process with this pid, e.g. "pwsh.exe"
local function proc_name(pid)
  local ok, info = pcall(vim.api.nvim_get_proc, pid)
  return ok and info and info.name or "?"
end

local function proc_children(pid)
  local ok, kids = pcall(vim.api.nvim_get_proc_children, pid)
  if not ok or not kids then
    return {}
  end
  return vim.tbl_map(function(k)
    return ("%s (%d)"):format(proc_name(k), k)
  end, kids)
end

function M.setup()
  if M._setup then
    return
  end
  M._setup = true

  record(nil, vim.o.shell, "initial value")

  -- trace `vim.o.shell = x` (LazyVim.terminal.setup, mason, ...)
  local mt = getmetatable(vim.o)
  if mt and mt.__newindex then
    local orig = mt.__newindex
    mt.__newindex = function(t, k, v)
      if k == "shell" then
        record(vim.o.shell, tostring(v), "vim.o.shell =")
      end
      return orig(t, k, v)
    end
  end

  -- catch :set shell=..., vim.opt.shell, nvim_set_option_value (not fired during startup)
  vim.api.nvim_create_autocmd("OptionSet", {
    pattern = "shell",
    callback = function()
      record(vim.v.option_old, vim.v.option_new, "OptionSet (" .. vim.v.option_type .. ")")
    end,
  })

  -- what actually ran when a terminal opened
  vim.api.nvim_create_autocmd("TermOpen", {
    callback = function(ev)
      local job = vim.b[ev.buf].terminal_job_id
      local ok, pid = pcall(vim.fn.jobpid, job)
      M.log[#M.log + 1] = {
        time = os.date("%H:%M:%S"),
        to = vim.o.shell,
        how = ("TermOpen buf %d -> %s (pid %s)"):format(ev.buf, ok and proc_name(pid) or "?", ok and pid or "?"),
        trace = "    " .. vim.api.nvim_buf_get_name(ev.buf),
      }
    end,
  })
end

function M.report()
  local L = {}
  local function add(s)
    vim.list_extend(L, vim.split(s or "", "\n"))
  end

  add("# Shell debug")
  add("")
  add("## Current setting")
  add("- vim.o.shell:        `" .. vim.o.shell .. "`")
  add("- vim.o.shellcmdflag: `" .. vim.o.shellcmdflag:sub(1, 60) .. "...`")
  local snacks_shell = vim.tbl_get(package.loaded, "snacks", "config", "terminal", "shell")
  add("- Snacks terminal.shell override: `" .. vim.inspect(snacks_shell) .. "` (nil = uses vim.o.shell)")
  local ok, verbose = pcall(vim.api.nvim_exec2, "verbose set shell?", { output = true })
  add("- :verbose set shell?")
  add("```")
  add(ok and vim.trim(verbose.output) or "?")
  add("```")

  add("")
  add("## Resolution (what LazyVim.terminal.setup checks)")
  for _, exe in ipairs({ "pwsh", "powershell" }) do
    add(("- executable(%q) = %d  ->  %s"):format(exe, vim.fn.executable(exe), vim.fn.exepath(exe)))
  end
  add("  If pwsh is 0 here, LazyVim silently fell back to Windows PowerShell.")

  add("")
  add("## How nvim was launched")
  local me = vim.fn.getpid()
  local ok_me, info = pcall(vim.api.nvim_get_proc, me)
  if ok_me and info then
    local ppid = info.ppid
    local chain = { ("%s (%d)"):format(info.name, me) }
    for _ = 1, 4 do
      if not ppid or ppid == 0 then
        break
      end
      local ok_p, p = pcall(vim.api.nvim_get_proc, ppid)
      if not ok_p or not p then
        break
      end
      chain[#chain + 1] = ("%s (%d)"):format(p.name, ppid)
      ppid = p.ppid
    end
    add("- process chain: " .. table.concat(chain, " <- "))
  end
  add("- $SHELL:   " .. tostring(vim.env.SHELL))
  add("- $ComSpec: " .. tostring(vim.env.ComSpec))
  add("- PATH entries mentioning powershell/scoop:")
  for _, p in ipairs(vim.split(vim.env.PATH or "", ";", { trimempty = true })) do
    if p:lower():match("powershell") or p:lower():match("scoop") then
      add("    " .. p)
    end
  end

  add("")
  add("## Open terminal buffers")
  local any = false
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    if vim.api.nvim_buf_is_valid(buf) and vim.bo[buf].buftype == "terminal" then
      any = true
      local job = vim.b[buf].terminal_job_id
      local ok_pid, pid = pcall(vim.fn.jobpid, job)
      local st = vim.b[buf].snacks_terminal
      add(("- buf %d: %s"):format(buf, vim.api.nvim_buf_get_name(buf)))
      if st then
        add(("    snacks id=%s cmd=%s"):format(tostring(st.id), vim.inspect(st.cmd)))
      end
      if ok_pid then
        add(("    process: %s (pid %d)"):format(proc_name(pid), pid))
        local kids = proc_children(pid)
        if #kids > 0 then
          add("    children: " .. table.concat(kids, ", "))
        end
      end
    end
  end
  if not any then
    add("- none (open one with <C-q>, then run :ShellDebug again)")
  end

  add("")
  add("## Shell change log (oldest first)")
  if not M._setup then
    add("- tracing not active: call require('custom.shell_debug').setup() early in options.lua")
  end
  for _, e in ipairs(M.log) do
    add(("- %s  %s  %s -> `%s`"):format(e.time, e.how, e.from and ("`" .. e.from .. "`") or "", e.to))
    if e.trace ~= "" then
      add(e.trace)
    end
  end

  vim.cmd("botright new")
  local buf = vim.api.nvim_get_current_buf()
  vim.bo[buf].buftype = "nofile"
  vim.bo[buf].bufhidden = "wipe"
  vim.bo[buf].filetype = "markdown"
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, L)
  vim.bo[buf].modifiable = false
  vim.keymap.set("n", "q", "<cmd>close<cr>", { buffer = buf })
end

vim.api.nvim_create_user_command("ShellDebug", M.report, { desc = "Explain which shell terminals use" })

return M
