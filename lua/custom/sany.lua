-- nvim-lint linter for TLA+, using SANY (the syntax/semantic checker in tla2tools.jar)
local jar = "C:/Tools/tla/tla2tools.jar"

-- SANY on windows rejects absolute paths with forward slashes
local function native(path)
  return vim.fn.has("win32") == 1 and (path:gsub("/", "\\")) or path
end

-- convert a 1-based character column to a 0-based byte column (they differ after unicode symbols)
local function byte_col(line, char_col)
  return vim.str_byteindex(line, "utf-32", math.max(char_col - 1, 0), false)
end

local function parse(output, bufnr)
  if not vim.api.nvim_buf_is_valid(bufnr) then
    return {}
  end
  local this_module = vim.fn.fnamemodify(vim.api.nvim_buf_get_name(bufnr), ":t:r")
  local buf_lines = vim.api.nvim_buf_get_lines(bufnr, 0, -1, false)
  local lines = vim.split(output, "\r?\n")
  local diagnostics = {}
  local seen = {} -- SANY repeats errors from imported modules

  local function add(severity, message, l1, c1, l2, c2)
    local key = table.concat({ severity, l1, c1, message }, ":")
    if seen[key] then
      return
    end
    seen[key] = true
    local first, last = buf_lines[l1] or "", buf_lines[l2] or ""
    diagnostics[#diagnostics + 1] = {
      lnum = l1 - 1,
      col = byte_col(first, c1),
      end_lnum = l2 - 1,
      end_col = byte_col(last, c2 + 1),
      severity = severity,
      message = message,
      source = "sany",
    }
  end

  -- for problems without a position in this file: point at where `name` is mentioned, else line 1
  local function add_at_name(severity, message, name)
    for i, line in ipairs(buf_lines) do
      local s, e = line:find("%f[%w_]" .. vim.pesc(name) .. "%f[^%w_]")
      if s then
        add(severity, message, i, vim.fn.strchars(line:sub(1, s)), i, vim.fn.strchars(line:sub(1, e)))
        return
      end
    end
    add(severity, message, 1, 1, 1, vim.fn.strchars(buf_lines[1] or ""))
  end

  local parsing -- module currently being parsed
  local severity -- set once inside an "*** Errors" / "*** Warnings" section
  local has_syntax_error = false
  local i = 1
  while i <= #lines do
    local line = lines[i]
    parsing = line:match("^Parsing file .-([^/\\]+)%.tla") or parsing

    if line:match("^%*%*%* Errors") or line:match("^%*%*%* Abort") then
      severity = vim.diagnostic.severity.ERROR
    elseif line:match("^%*%*%* Warnings") then
      severity = vim.diagnostic.severity.WARN
    end

    -- syntax errors are printed while parsing, before any section
    local l, c = line:match("at line (%d+), column (%d+)")
    if l and parsing == this_module and (line:match("^Encountered") or line:match("^Lexical error")) then
      has_syntax_error = true
      l, c = tonumber(l), tonumber(c)
      add(vim.diagnostic.severity.ERROR, vim.trim(line), l, c, l, c)
    end

    -- inside a section: a location, a blank line, then the message
    local l1, c1, l2, c2, module = line:match("^line (%d+), col (%d+) to line (%d+), col (%d+) of module (%S+)")
    local in_module = line:match("^In module (%S+)")
    if severity and (l1 or in_module or line:match("^Unknown location")) then
      local message = {}
      i = i + 1
      while lines[i] and (lines[i] ~= "" or #message == 0) do
        if lines[i] ~= "" then
          message[#message + 1] = vim.trim(lines[i])
        end
        i = i + 1
      end
      message = table.concat(message, "\n")

      if module == this_module then
        add(severity, message, tonumber(l1), tonumber(c1), tonumber(l2), tonumber(c2))
      elseif module then
        add_at_name(severity, ("%s.tla:%s:%s: %s"):format(module, l1, c1, message), module)
      elseif not (has_syntax_error and message:match("^Could not parse module")) then
        local name = message:match("source file for module (%S+)") or message:match("^Could not parse module (%S+)")
        add_at_name(severity, message, name or this_module)
      end
    end
    i = i + 1
  end
  return diagnostics
end

return {
  cmd = "java",
  args = {
    "-XX:+UseSerialGC",
    -- find modules next to the file, whatever the cwd is
    function()
      return "-DTLA-Library=" .. native(vim.fs.dirname(vim.api.nvim_buf_get_name(0)))
    end,
    "-cp",
    jar,
    "tla2sany.SANY",
    function()
      return native(vim.api.nvim_buf_get_name(0))
    end,
  },
  append_fname = false,
  stdin = false,
  stream = "stdout",
  ignore_exitcode = true,
  -- SANY reads the file on disk, so skip buffers with unsaved changes (lazyvim also lints on InsertLeave)
  condition = function(ctx)
    return not vim.bo.modified and vim.uv.fs_stat(ctx.filename) ~= nil and vim.uv.fs_stat(jar) ~= nil
  end,
  parser = parse,
}
