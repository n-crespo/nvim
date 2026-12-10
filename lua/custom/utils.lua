local M = {}

---@diagnostic disable: undefined-field
local uv = vim.loop
local api = vim.api
local fn = vim.fn

--- Get the parent directory of a buffer. Returns nil if this cannot be found.
---
--- @param bufnr number Buffer number to inspect
--- @return string|nil path An absolute path to the buffer's directory, or nil
local function path_to_buf(bufnr)
  local name = api.nvim_buf_get_name(bufnr)
  if name ~= "" then
    -- make it absolute and strip to the parent directory
    return fn.fnamemodify(name, ":p:h")
  end
end

--- Determines a directory based on buffer context, with fallbacks.
---
--- @param filename string? Optional filename to append to the directory
--- @return string dir Absolute path to the chosen directory or file path
function M.get_dir_with_fallback(filename)
  filename = filename or ""

  local cur_buf_path = path_to_buf(0)
  if cur_buf_path and uv.fs_stat(cur_buf_path) then
    if filename ~= "" then
      local filename_path = cur_buf_path .. "/" .. filename
      if uv.fs_stat(filename_path) then
        -- using current buffer path (with filename attached)
        return cur_buf_path .. "/" .. filename
      end
    end
    -- use LazyVim's builtin function for finding root directory
    return LazyVim.root()
  end

  -- try to get alternate buffer's directory
  local alt_bufnr = fn.bufnr("#")
  local alt_dir = api.nvim_buf_is_valid(alt_bufnr) and path_to_buf(alt_bufnr)

  if alt_dir then
    return alt_dir -- use alt buffer dir if valid
  end
  return uv.cwd() or "~" -- default to home directory
end

-- returns true if neovim has been started as a man pager
function M.is_man_pager()
  for _, arg in ipairs(vim.v.argv) do
    if arg == "+Man!" then
      return true
    end
  end
  return false
end

-- https://github.com/ixru/nvim-markdown
function M.find_word_under_cursor()
  local cursor = api.nvim_win_get_cursor(0)
  local mode = fn.mode(".")
  if mode:find("n") then
    -- normal mode is converted to 1 index while insert mode is
    -- left as 0 index, this is because of how spaces are counted
    cursor[2] = cursor[2] + 1
  end
  local line = fn.getline(cursor[1])
  local word_start, word_stop, word
  local start = 1
  repeat
    -- repeats until it finds a link the cursor is inside or ends as nil
    word_start, word_stop, word = line:find("([^%s]+)", start)
    if word_start then
      start = word_stop + 1
    end
  until not word_start or (word_start <= cursor[2] and word_stop >= cursor[2])
  if word_start then
    return {
      start = word_start,
      stop = word_stop,
      text = word,
    }
  else
    return nil
  end
end

--- Returns the markdown link (`[text](dest)` or `![alt](dest)`) under the cursor, or nil.
function M.find_link_under_cursor()
  local line = api.nvim_get_current_line()
  local col = api.nvim_win_get_cursor(0)[2] + 1
  local init = 1
  while true do
    -- %b keeps brackets/parens balanced so `[a [b]](x)` and `(wiki/Foo_(bar))` work
    local s, e = line:find("!?%b[]%b()", init)
    if not s or s > col then
      return nil
    end
    if col <= e then
      local text, dest = line:sub(s, e):match("^!?%[(.*)%]%((.*)%)$")
      dest = vim.trim(dest)
      -- `<dest with spaces>` or `dest "optional title"`
      return { text = text, url = dest:match("^<(.-)>") or dest:match("^%S+") or "" }
    end
    init = e + 1
  end
end

--- Opens `str` with the system handler if it is a URL, returning whether it was one.
local function open_url(str)
  if str:match("^%a[%w+.-]*://") or str:match("^mailto:") then
    vim.ui.open(str)
    return true
  end
  return false
end

--- Jumps to a line number, clamped to the buffer length.
local function goto_line(lnum)
  vim.cmd("normal! m'") -- so <C-o> jumps back
  api.nvim_win_set_cursor(0, { math.max(1, math.min(lnum, api.nvim_buf_line_count(0))), 0 })
  vim.cmd("normal! zz")
end

--- Jumps to the heading whose GitHub-style slug is `anchor`.
local function goto_heading(anchor)
  local parser = require("markdown-plus.headers.parser")
  anchor = vim.uri_decode(anchor):lower()
  for _, h in ipairs(parser.get_all_headers()) do
    if parser.generate_slug(h.text) == anchor then
      return goto_line(h.line_num)
    end
  end
  vim.notify("Heading not found: #" .. anchor, vim.log.levels.WARN)
end

--- Opens `path` (relative to the buffer dir, cwd, or project root), returning whether it exists.
function M.follow_path(path, tab)
  path = path:gsub('^"(.-)[.,"]?$', "%1")
  if path == "" then
    return false
  end
  local candidates = (path:match("^[~/\\]") or path:match("^%a:[/\\]")) and { fn.expand(path) }
    or { fn.expand("%:p:h") .. "/" .. path, fn.getcwd(0, 0) .. "/" .. path, LazyVim.root() .. "/" .. path }
  for _, p in ipairs(candidates) do
    if uv.fs_stat(p) then
      vim.cmd((tab and "tabe " or "e ") .. fn.fnameescape(fn.fnamemodify(p, ":.")))
      return true
    end
  end
  return false
end

--- Opens a URL, heading anchor, or file (with optional `#L10`/`#heading`), returning whether it was handled.
local function follow_markdown_link(url, tab)
  if open_url(url) then
    return true
  end
  local path, anchor = url:match("^([^#]*)#?(.*)$")
  if path == "" then
    if tab then
      vim.cmd("tabe %")
    end
  elseif not M.follow_path(vim.uri_decode(path), tab) then
    return false
  end
  if anchor ~= "" then
    local lnum = anchor:match("^L(%d+)") or anchor:match("^(%d+)$")
    if lnum then
      goto_line(tonumber(lnum))
    else
      goto_heading(anchor)
    end
  end
  return true
end

--- Follows the markdown link, URL, or file path under the cursor (like `gf`/`gx`).
---
--- @param tab boolean? open in a new tab
function M.follow_link(tab)
  -- keep <CR> working in quickfix lists
  if vim.bo.filetype == "qf" then
    api.nvim_feedkeys(api.nvim_replace_termcodes("<CR>", true, false, true), "n", false)
    return
  end

  local link = M.find_link_under_cursor()
  if link and link.url ~= "" and follow_markdown_link(link.url, tab) then
    return
  end

  local word = M.find_word_under_cursor()
  if word then
    local text = word.text:gsub("^[<(\"']+", ""):gsub("[.,:;>)\"']+$", "")
    if open_url(text) then
      return
    end
    local path, lnum = text:match("^(.-):(%d+)")
    if M.follow_path(path or text, tab) then
      if lnum then
        goto_line(tonumber(lnum))
      end
      return
    end
  end

  -- <cfile> catches paths `find_word_under_cursor` can't, e.g. inside `(...)` or `"..."`
  local cfile = fn.expand("<cfile>")
  if cfile ~= "" and (open_url(cfile) or M.follow_path(cfile, tab)) then
    return
  end

  if tab then
    vim.cmd([[tabe]])
  else
    vim.cmd([[silent! normal! gF]])
  end
end

-- returns true if picker is open (don't want tabline changing)
local function picker_open()
  local P = package.loaded["snacks.picker.core.picker"]
  return P and #P.get() > 0
end

local ignored_bt = { prompt = true, nofile = true, terminal = true, quickfix = true }

function M.set_titlestring()
  local ft = vim.api.nvim_get_option_value("filetype", { buf = 0 })
  local bt = vim.api.nvim_get_option_value("buftype", { buf = 0 })
  local bh = vim.api.nvim_get_option_value("bufhidden", { buf = 0 })
  if ft == "checkhealth" then
    vim.opt.titlestring = ":checkhealth - nvim"
  elseif ignored_bt[bt] or bh ~= "" or picker_open() then
    return
  else
    local name = vim.fn.expand("%:t")
    if name == "" then
      name = "[No Name]"
    end
    vim.opt.titlestring = name .. (name ~= "" and " - " or "") .. "nvim"
  end
end

return M
