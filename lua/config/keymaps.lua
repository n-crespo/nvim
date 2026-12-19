local map = vim.keymap.set

---------------------------
-----== NORMAL MODE ==-----
---------------------------

-- Replace the word cursor is on globally
map("n", "<leader>ci", [[:%s/\<<C-r><C-w>\>/<C-r><C-w>/gI<Left><Left><Left>]], { desc = "Change instances" })
map("n", "<leader>a", function()
  local dir = vim.fn.expand("%:p:h")
  vim.ui.select({ "Yes", "No" }, { prompt = "Switch to " .. dir .. "?" }, function(choice)
    if choice == "Yes" then
      vim.cmd.cd(dir)
      print("Switched to " .. dir)
    end
  end)
end, { desc = "Auto Locate" })

map("n", "<C-d>", function()
  if vim.fn.line(".") == 1 then
    return "M"
  end
  return "<C-d>zz"
end, { expr = true })

map("n", "<C-u>", function()
  if vim.fn.line(".") == vim.fn.line("$") then
    return "M"
  end
  return "<C-u>zz"
end, { expr = true })
map("n", "n", "nzzzv", { noremap = true })
map("n", "N", "Nzzzv", { noremap = true })

-- don't let cursor fly around when using J
map("n", "J", "mzJ`z<cmd>delm z<CR>", { silent = true })
map("n", "\\j", "j", { remap = false })
map("n", "\\k", "k", { remap = false })

-- follow links!
map("n", "<CR>", function()
  require("custom.utils").follow_link()
end, { noremap = true, silent = true, desc = "Follow link" })
map("n", "<S-CR>", function()
  require("custom.utils").follow_link(true)
end, { noremap = true, silent = true, desc = "Follow link in new tab" })

-- select entire file
map("n", "<C-a>", "ggVG")

-- select last changed/yanked text
map(
  "n",
  "gp",
  '"`[" . strpart(getregtype(), 0, 1) . "`]"',
  { expr = true, replace_keycodes = false, desc = "Select last changed/yanked text" }
)

-- apply last created macro over selected region
-- map("x", "Q", ":norm @@<cr>", { desc = "Play Q macro", silent = true })

-- duplicate lines
map("n", "yc", "yygccp", { remap = true, desc = "Copy and comment current line" })

-- close tabs/all buffers
map("n", "<leader><Tab>q", "<cmd>tabclose<cr>", { desc = "Close tab" })

-- exclude "desc" so they don't populate which-key
map("n", "<leader>1", "<cmd>silent! tabn 1<cr>", { silent = true })
map("n", "<leader>2", "<cmd>silent! tabn 2<cr>", { silent = true })
map("n", "<leader>3", "<cmd>silent! tabn 3<cr>", { silent = true })
map("n", "<leader>4", "<cmd>silent! tabn 4<cr>", { silent = true })
map("n", "<leader>5", "<cmd>silent! tabn 5<cr>", { silent = true })
map("n", "<leader>6", "<cmd>silent! tabn 6<cr>", { silent = true })
map("n", "<leader>7", "<cmd>silent! tabn 7<cr>", { silent = true })
map("n", "<leader>8", "<cmd>silent! tabn 8<cr>", { silent = true })
map("n", "<leader>9", "<cmd>silent! tabn 9<cr>", { silent = true })

-- splits/windows
map("n", "<leader>wr", "<C-w>r", { desc = "Rotate window" })
map("n", "|", "<cmd>vsplit<cr>", { remap = true, silent = true, desc = "Vertical split" })
map("n", "_", "<cmd>split<cr>", { remap = true, silent = true, desc = "Horizontal split" })
map("n", "<M-\\>", "<cmd>vsplit<cr>", { remap = true, silent = true, desc = "Vertical split" })
map("n", "<M-->", "<cmd>split<cr>", { remap = true, silent = true, desc = "Vertical split" })

-- z= with vim.ui.select() (selection UI)
-- (you can also type a number to pick the nth suggestion)
local spell_on_choice = vim.schedule_wrap(function(_, idx)
  if type(idx) == "number" then
    vim.cmd.normal({ idx .. "z=", bang = true })
  end
end)
local spell_select = function()
  if vim.v.count > 0 then
    spell_on_choice(nil, vim.v.count)
    return
  end
  local cword = vim.fn.expand("<cword>")
  vim.ui.select(vim.fn.spellsuggest(cword, vim.o.lines), { prompt = "Change " .. cword .. " to:" }, spell_on_choice)
end
map("n", "z=", spell_select)

-- auto pick the first spelling suggestion and apply it
map("n", "<leader>fs", "1z=", { remap = true, silent = true, desc = "Fix spelling" })
map("n", "<leader>fl", "[s1z=", { remap = true, silent = true, desc = "Fix last spelling" })

map("n", "<leader>R", function()
  local plugins = require("lazy").plugins()
  local plugin_names = {}
  for _, plugin in ipairs(plugins) do
    table.insert(plugin_names, plugin.name)
  end

  vim.ui.select(plugin_names, {
    title = "Reload plugin",
  }, function(selected)
    require("lazy").reload({ plugins = { selected } })
  end)
end, { desc = "Reload plugin" })

---------------------------
-----== VISUAL MODE ==-----
---------------------------

-- search within selection by default when using / in visual mode
map("x", "/", "<Esc>/\\%V")
map("n", "g/", "*") -- `:h *`
map("n", "g?", "#")
map("v", "g/", "*", { remap = true }) -- `:h default-mappings`
map("v", "g?", "$", { remap = true })

-- go to visual end of line (unless wrap is disabled)
map({ "n", "v", "o" }, "E", function()
  if vim.opt.wrap:get() then
    vim.cmd("normal! g$")
  else
    vim.cmd("normal! $")
  end
end, { silent = true })
map({ "n", "v", "o" }, "B", function()
  if vim.opt.wrap:get() then
    vim.cmd("normal! g^")
  else
    vim.cmd("normal! ^")
  end
end, { silent = true })

map("x", "<bs>", "d", { remap = true })

---------------------------
-----== INSERT MODE ==-----
---------------------------

map({ "i", "c" }, "<C-Del>", "<C-o>de") -- traditional functionality of <C-delete>
map({ "i", "c" }, "<M-BS>", "<C-u>") -- clean line (windows keymap)
map({ "i", "c", "t" }, "<C-BS>", "<C-w>", { remap = true }) -- clean line (windows keymap)
map("i", "<D-BS>", "<C-u>") -- clean line (windows keymap)
map("s", "<BS>", "<C-O>c", { remap = true }) -- backspace to clear snippets

-- in insert mode auto-correct the last misspelled word
map("i", "<C-l>", "<c-g>u<Esc>[s1z=`]a<c-g>u", { desc = "Auto correct", silent = true })

-- easier navigation in cmdline
map("c", "<C-a>", "<Home>")
map("c", "<C-e>", "<End>")

-----------------------------
-----== TERMINAL MODE ==-----
-----------------------------

-- paste easier in terminal
map("t", "<C-v>", "<c-\\><c-n><cmd>norm p<Cr>a", { remap = true })
map("t", "<C-v>", "<c-\\><c-n><cmd>norm p<Cr>a", { remap = true })

--------------------------
-----== MANY MODES ==-----
--------------------------

local lazygit_term
local function is_lazygit(t)
  local info = t:buf_valid() and vim.b[t.buf].snacks_terminal
  return info and type(info.cmd) == "table" and info.cmd[1] == "lazygit"
end
local function toggle_lazygit()
  -- Any visible lazygit float (even one opened via <leader>gg or one whose
  -- reference we lost) should be hidden, never duplicated.
  for _, t in ipairs(Snacks.terminal.list()) do
    if is_lazygit(t) and t:win_valid() then
      lazygit_term = t
      return t:hide()
    end
  end
  if lazygit_term and lazygit_term:win_valid() then
    lazygit_term:hide()
  elseif lazygit_term and lazygit_term:buf_valid() then
    lazygit_term:focus()
    lazygit_term:show()
  else
    lazygit_term = Snacks.lazygit({ cwd = LazyVim.root.git() })
  end
end
map({ "n", "t" }, "<C-S-j>", toggle_lazygit, { desc = "Toggle Lazygit (single instance)" })

vim.api.nvim_create_user_command("G", function()
  local pretty_path =
    require("lazyvim.util.lualine").pretty_path({ directory_hl = "", filename_hl = "", modified_hl = "" })({})
  if pretty_path ~= "" then
    pretty_path = "\n" .. pretty_path .. ""
  end
  vim.notify("[" .. vim.fn.fnamemodify(vim.api.nvim_buf_get_name(0), ":p:~") .. "]" .. pretty_path)
end, { nargs = 0 })

vim.api.nvim_create_user_command("C", function()
  local mc_ns = vim.api.nvim_create_namespace("nvim.multicursor")
  vim.api.nvim_buf_clear_namespace(0, mc_ns, 0, -1)
end, { nargs = 0 })

-- for vscode on macos (see mini.move)
map("n", "<D-]>", "<M-]>", { remap = true })
map("i", "<D-]>", "<M-]>", { remap = true })
map("v", "<D-]>", "<M-]>", { remap = true })
map("n", "<D-[>", "<M-[>", { remap = true })
map("i", "<D-[>", "<M-[>", { remap = true })
map("v", "<D-[>", "<M-[>", { remap = true })

-- follow links better
map({ "n", "x" }, "gx", function()
  vim.ui.open(vim.fn.expand("<cfile>"))
end, { silent = true })

-- increment and decrement with plus and minus (since i override <c-a>)
map({ "n", "v" }, "+", "<c-a>", { noremap = true, silent = true })
map({ "n", "v" }, "-", "<C-x>", { noremap = true, silent = true })

-- : (easier to hit when using in combination with <C-k>)
map({ "n", "v" }, "<C-;>", ":", { remap = true, silent = false, desc = "Command mode" })

--- Clean carriage returns from the specified register
local function clean_register(reg)
  local content = vim.fn.getreg(reg)
  if type(content) == "string" then
    vim.fn.setreg(reg, content:gsub("\r", ""))
  elseif type(content) == "table" then
    for i, line in ipairs(content) do
      content[i] = line:gsub("\r", "")
    end
    vim.fn.setreg(reg, content)
  end
end

-- normal mode paste
map("n", "p", function()
  clean_register(vim.v.register)
  vim.cmd("normal! p")
end, { silent = true })

-- visual mode paste to void register
map("x", "p", function()
  clean_register(vim.v.register)
  vim.cmd('normal! "_p')
end, { silent = true })

-- allow changing and deleting without overriding current paste registers
-- in other words automatically delete or change to the void register
map({ "n", "v" }, "D", '"_D', { noremap = true, silent = true })
map({ "n", "v" }, "d", '"_d', { noremap = true, silent = true })
map({ "n", "v" }, "C", '"_C', { noremap = true, silent = true })
map({ "n", "v" }, "c", '"_c', { noremap = true, silent = true })
map({ "n", "v" }, "x", '"_x', { noremap = true, silent = true })
map("n", "X", "0D", { remap = true, desc = "Clear line", silent = true })

-- paste from system clipboard
map("i", "<C-v>", "<C-r>+", { noremap = true, silent = true })
map("c", "<C-v>", "<C-r>+")

-- delete to register
map("v", "<leader>D", '"+d', { desc = "Delete and copy", silent = true, remap = false })
map("n", "<leader>D", '"+dd', { desc = "Delete and copy", silent = true })

map({ "n", "i" }, "<M-z>", function()
  vim.wo.wrap = not vim.wo.wrap
end, { desc = "Toggle Wrap" })

map({ "n", "v", "o" }, "go", "%", { desc = "Go to other pair" })

-----------------------
-----== SPECIAL ==-----
-----------------------

-- default mappings, just removing description so they're hidden from whichkey
map("x", "Y", "y$")
map("x", "&", ":&&<CR>")

-- Executes shell command from neovim making file executable
map("n", "<leader>X", "<cmd>!chmod +x %<CR>", { silent = true, desc = "Make Executable" })

map("n", "<leader>o", function()
  if vim.fn.has("win32") == 1 then
    vim.cmd([[!start "%"]])
  elseif vim.fn.executable("wsl-open") == 1 then
    vim.cmd([[silent! !wsl-open %]])
  else
    vim.cmd([[Open %]])
  end
end, { desc = "Open with OS" })

-- requires mini.surround
map("x", '"', "gsaq", { remap = true, desc = "Surround Selection with Quotes" })
map("x", "'", "gsa'", { remap = true, desc = "Surround Selection with Quotes" })
map("x", "<C-b>", "gsab", { remap = true, desc = "Surround Selection with Parens" })

-- better scrolling with mouse
map("n", "<ScrollWheelUp>", "<C-y>")
map("n", "<ScrollWheelDown>", "<C-e>")
map("n", "<ScrollWheelLeft><ScrollWheelLeft>", "zh") -- left scroll
map("n", "<ScrollWheelRight><ScrollWheelRight>", "zl") -- right scroll
-- k("n", "<M-ScrollWheelUp>", "zh") -- left scroll
-- k("n", "<M-ScrollWheelDown>", "zl") -- right scroll
map({ "n", "i" }, "<ScrollWheelLeft>", "")
map({ "n", "i" }, "<ScrollWheelRight>", "")
map("i", "<ScrollWheelUp>", "")
map("i", "<ScrollWheelDown>", "")

map("n", "<C-f>", "<C-e>", { remap = true })
map("n", "<C-b>", "<C-y>", { remap = true })

-- media control buttons (don't send keypresses)
map({ "i", "n" }, "", "<Nop>") -- volume up
map({ "i", "n" }, "", "<Nop>") -- volume down
map({ "i", "n" }, "", "<Nop>") -- mute
map({ "i", "n" }, "", "<Nop>") -- mute
map({ "i", "n" }, "", "<Nop>") -- prev
map({ "i", "n" }, "", "<Nop>") -- skip

-- note: these will work in every filetype
local abbreviations = {
  { "dont", "don't" },
  { "shouldnt", "shouldn't" },
  { "cant", "can't" },
  { "wont", "won't" },
  { "wouldnt", "wouldn't" },
  { "seperate", "separate" },
  { "teh", "the" },
  { "thats", "that's" },
  { "itll", "it'll" },
}
for _, v in ipairs(abbreviations) do
  vim.cmd(string.format("iabbrev %s %s", v[1], v[2]))
end

vim.cmd("cnoreabbrev Set set")
vim.api.nvim_create_user_command("W", "w", { nargs = 0 })
vim.api.nvim_create_user_command("E", "e", { nargs = 0 })
vim.api.nvim_create_user_command("Q", "qa", { nargs = 0 })
vim.api.nvim_create_user_command("Wq", "wq", { nargs = 0 })
vim.api.nvim_create_user_command("WQ", "wq", { nargs = 0 })
vim.api.nvim_create_user_command("X", "LazyExtras", { nargs = 0 })

-- force save as sudo, good for readonly files
vim.api.nvim_create_user_command("WF", "silent! w !sudo tee %", { nargs = 0, desc = "Force save" })

-- clean ^Ms (windows newlines created when pasting into WSL from windows)
vim.api.nvim_create_user_command("Clean", "silent! %s/\r//g", { nargs = 0, desc = "Clean newline characters" })
vim.api.nvim_create_user_command("Trim", [[keepp %s/\s\+$//e]], { nargs = 0, desc = "Trim trailing whitespace" })

-- save without removing trailing whitespace
map({ "n", "i" }, "<C-D-S>", "<cmd>noa up<CR>", { remap = false, desc = "Save (noa)", silent = true })
map({ "n", "i" }, "<D-s>", "<cmd>noa up<CR>", { remap = false, desc = "Save (noa)", silent = true })
map("n", "<M-C-S>", "<cmd>noa up<CR>", { remap = false, desc = "Save (noa)", silent = true })

-- Define a command to get word and character count of the current file
vim.api.nvim_create_user_command("Wordcount", function()
  vim.notify(
    "Word Count: " .. vim.fn.wordcount().words .. "\nChar Count: " .. vim.fn.wordcount().chars,
    vim.log.levels.INFO
  )
end, { desc = "Display word/char count" })

-- get word count of current file
map("n", "<C-S-C>", "<cmd>Wordcount<cr>", { desc = "Display word/char count" })

-----------------------
-----== VSCODE ==------
-----------------------

-- setup vscode overrides
if not vim.g.vscode then
  -- done with bufferline
  -- map("n", "<S-h>", "<cmd>tabprev<cr>", { desc = "Previous tab" })
  -- map("n", "<S-l>", "<cmd>tabnext<cr>", { desc = "Next tab" })

  map("n", "<leader>q", function()
    -- stylua: ignore
    local close_window = function() vim.cmd("close") end
    local ok, _ = pcall(close_window)
    if not ok then
      pcall(vim.cmd("bdelete"))
    end
  end, { desc = "Close window", silent = true })
else
  local vscode = require("vscode")

  map("n", "<C-d>", "18j", { remap = true })
  map("n", "<C-u>", "18k", { remap = true })

    -- Remap folding keys
    -- stylua: ignore start
    map('n', 'zM', function() vscode.call("editor.foldAll") end, { noremap = true, silent = true })
    map('n', 'zR', function() vscode.call("editor.unfoldAll") end, { noremap = true, silent = true })
    map('n', 'zc', function() vscode.call("editor.fold") end, { noremap = true, silent = true })
    map('n', 'zC', function() vscode.call("editor.foldRecursively") end, { noremap = true, silent = true })
    map('n', 'zo', function() vscode.call("editor.unfold") end, { noremap = true, silent = true })
    map('n', 'zO', function() vscode.call("editor.unfoldRecursively") end, { noremap = true, silent = true })
    map('n', 'za', function() vscode.call("editor.toggleFold") end, { noremap = true, silent = true })
  -- stylua: ignore end

  -- Better up and down (Fix folds were automatically opening when navigating with j, k)
  -- stylua: ignore start
  map("n", "j", function()
    if vim.v.count == 0 then vscode.call("cursorDown") else return "j" end
  end, { expr = true })
  map("n", "k", function()
    if vim.v.count == 0 then vscode.call("cursorUp") else return "k" end
  end, { expr = true })
  -- stylua: ignore end

  vim.cmd([[
    function s:moveCursor(to)
        normal! m'
        call VSCodeExtensionNotify('move-cursor', a:to)
    endfunction
  ]])

  map("n", "*", function()
    vim.cmd(":silent! norm! *")
    local curline = vim.fn.line(".")
    vscode.call("revealLine", { args = { lineNumber = curline, at = "center" } })
  end, { noremap = true, silent = true })

  map("n", "n", function()
    vim.cmd(":silent! norm! n")
    local curline = vim.fn.line(".")
    vscode.call("revealLine", { args = { lineNumber = curline, at = "center" } })
  end, { noremap = true, silent = true })

  map("n", "N", function()
    vim.cmd(":silent! norm! N")
    local curline = vim.fn.line(".")
    vscode.call("revealLine", { args = { lineNumber = curline, at = "center" } })
  end, { noremap = true, silent = true })

  map("n", "g/", function()
    vim.cmd(":silent! norm! *")
    local curline = vim.fn.line(".")
    vscode.call("revealLine", { args = { lineNumber = curline, at = "center" } })
  end, { noremap = true, silent = true })

  vim.cmd([[
    function! s:split(...) abort
      let direction = a:1
      let file = exists('a:2') ? a:2 : ''
      call VSCodeCall(direction ==# 'h' ? 'workbench.action.splitEditorDown' : 'workbench.action.splitEditorRight')
      if !empty(file)
        call VSCodeExtensionNotify('open-file', expand(file), 'all')
      endif
    endfunction

    nnoremap _ <Cmd>call <SID>split('h')<CR>
    nnoremap \| <Cmd>call <SID>split('v')<CR>
  ]])

  vim.notify = vscode.notify

  vim.keymap.del("n", "<leader>qq")
  map("n", "<leader>q", "<cmd>call VSCodeNotify('workbench.action.closeActiveEditor')<CR>", { silent = true })
end

-- clean ^Ms (windows newlines created when pasting into WSL from winddows)
map("n", "<C-S-s>", function()
  local view = vim.fn.winsaveview()
  vim.cmd([[silent! keeppatterns %s/\r//ge]])
  vim.fn.winrestview(view)
  vim.notify("Cleaned all newline characters!", vim.log.levels.INFO, { title = "File Saved" })
end, { desc = "clean ^M" })

-----------------------
-----== RUNNER ==------
-----------------------

-- NOTE: requires ~/.netrc:
--
-- machine plan.cat
-- login n1ck
-- password {password_here}
--
local function run_plan()
  vim.ui.select({ "write", "read" }, {
    prompt = "What do you want to do with .plan?",
  }, function(choice)
    if not choice then
      return
    end

    if choice == "write" then
      local text = table.concat(vim.api.nvim_buf_get_lines(0, 0, -1, false), "\n") .. "\n"

      vim.system({
        "curl",
        "-fsS",
        "--netrc",
        "-F",
        "plan=<-",
        "https://plan.cat/stdin",
      }, {
        text = true,
        stdin = text,
      }, function(res)
        vim.schedule(function()
          if res.code == 0 then
            vim.notify("Published .plan")
          else
            vim.notify("Failed to publish .plan", vim.log.levels.ERROR)
          end
        end)
      end)

      return
    end

    if choice == "read" then
      vim.system({
        "curl",
        "-fsSL",
        "https://plan.cat/~n1ck",
      }, {
        text = true,
      }, function(res)
        vim.schedule(function()
          if res.code ~= 0 then
            vim.notify("Failed to fetch published .plan", vim.log.levels.ERROR)
            return
          end

          local lines = vim.split(res.stdout, "\n", { plain = true })

          if lines[#lines] == "" then
            table.remove(lines)
          end

          vim.api.nvim_buf_set_lines(0, 0, -1, false, lines)
          vim.cmd.write()

          vim.notify("Read plan to ~/.plan")
        end)
      end)
    end
  end)
end

local opener = vim.g.is_win and "start" or "open"
local runners = {
  python = { cmd = "python3" },
  javascript = { cmd = "node" },
  lua = { cmd = "lua" },
  go = { cmd = "go run" },
  sh = { cmd = "bash" },
  c = { cmd = "gcc % -o %< && ./%<" },
  cpp = { cmd = "g++ % -o %< && ./%<" },
  autohotkey = { cmd = "start", term = false },
  typst = { cmd = "typst compile", term = false },
  tex = { cmd = "latexmk -pdf -cd -interaction=nonstopmode", term = false }, -- -cd: output next to the .tex file
  tla = { -- tlc model checker (needs a .cfg), generated files go in .tlc/ next to the spec
    cmd = 'java -XX:+UseParallelGC -jar C:/Tools/tla/tla2tools.jar -noGenerateSpecTE -metadir "%:h/.tlc" -teSpecOutDir "%:h/.tlc" %',
    plain = true,
    ft = "tlc",
  },
  markdown = { cmd = "pandoc -V geometry:margin=1in % -o %<.pdf && " .. opener .. " %<.pdf", term = false },
}

-- Stream output into a normal buffer (runners with plain = true: no input or colors).
-- Terminal buffers hard-break long lines, here 'wrap' can be toggled with <M-z>.
local function run_in_buffer(cmd, buf)
  vim.wo.wrap = true
  local function append(data)
    if not vim.api.nvim_buf_is_valid(buf) then
      return
    end
    local last = vim.api.nvim_buf_line_count(buf)
    local lines = vim.tbl_map(function(line)
      return (line:gsub("\r", ""))
    end, data)
    -- the first item continues the last line
    lines[1] = vim.api.nvim_buf_get_lines(buf, -2, -1, false)[1] .. lines[1]
    vim.api.nvim_buf_set_lines(buf, -2, -1, false, lines)
    -- follow the output, unless the cursor was moved up
    for _, win in ipairs(vim.fn.win_findbuf(buf)) do
      if vim.api.nvim_win_get_cursor(win)[1] == last then
        vim.api.nvim_win_set_cursor(win, { vim.api.nvim_buf_line_count(buf), 0 })
      end
    end
  end

  local stopped = false
  local job = vim.fn.jobstart(cmd .. " 2>&1", {
    on_stdout = function(_, data)
      append(data)
    end,
    on_exit = function(_, code)
      if not vim.api.nvim_buf_is_valid(buf) then
        return
      end
      append({ "", stopped and "[Process stopped]" or "[Process exited " .. code .. "]" })
      local hl = stopped and "DiagnosticWarn" or code == 0 and "DiagnosticOk" or "DiagnosticError"
      local row = vim.api.nvim_buf_line_count(buf) - 1
      vim.hl.range(buf, vim.api.nvim_create_namespace("runner"), hl, { row, 0 }, { row, -1 })
    end,
  })
  map("n", "<C-c>", function()
    stopped = true
    vim.fn.jobstop(job)
  end, { buffer = buf, desc = "Stop runner" })
  vim.api.nvim_create_autocmd("BufWipeout", {
    buffer = buf,
    callback = function()
      vim.fn.jobstop(job)
    end,
  })
end

local function run_current_file()
  if vim.bo.filetype == "plan" then
    run_plan()
    return
  end
  -- Executes the current buffer's file using the configured runner.
  local filetype = vim.bo.filetype
  local runner = runners[filetype]

  if not runner then
    vim.notify("no runner configured for filetype: " .. filetype)
    return
  end

  -- default to terminal mode
  if runner.term == nil then
    runner.term = true
  end

  -- use absolute paths and shell escape them for spaces
  local path = vim.fn.expand("%:p")
  local target = vim.fn.expand("%:p:r")
  local escaped_path = vim.fn.shellescape(path)

  local full_cmd = runner.cmd
  if full_cmd:find("%%") then
    full_cmd = full_cmd:gsub("%%:h", function()
      return vim.fs.dirname(path)
    end)
    full_cmd = full_cmd:gsub("%%<", function()
      return target
    end)
    full_cmd = full_cmd:gsub("%%", function()
      return escaped_path
    end)
  else
    full_cmd = full_cmd .. " " .. escaped_path
  end

  if runner.term then
    -- make the terminal window
    vim.cmd("split")
    local function start(cmd)
      local buf = vim.api.nvim_create_buf(false, true)
      vim.api.nvim_set_option_value("bufhidden", "wipe", { buf = buf })
      vim.api.nvim_set_option_value("buflisted", false, { buf = buf })
      vim.api.nvim_win_set_buf(0, buf) -- wipes the previous run, which stops it

      -- run the command
      if runner.plain then
        vim.b[buf].runner_dir = vim.fs.dirname(path)
        vim.bo[buf].filetype = runner.ft or ""
        run_in_buffer(cmd, buf)
      else
        vim.fn.jobstart(cmd, { term = true })
      end

      -- set buffer local keymaps to close/escape to normal mode
      local opts = { buffer = buf, silent = true }
      map("t", "<esc><esc>", [[<C-\><C-n>]], opts)
      map("n", "q", [[<cmd>close<cr>]], opts)
      if filetype == "tla" then
        map("n", "T", function()
          start((full_cmd:gsub(" %-noGenerateSpecTE", "")))
        end, { buffer = buf, desc = "Re-run with trace files" })
      end
    end
    start(full_cmd)
  else
    local task_id = "file_runner"

    Snacks.notify.info("Job started: " .. full_cmd, { id = task_id })

    -- run command in the background non-blockingly if term=false
    vim.fn.jobstart(full_cmd, {

      on_exit = function(_, exit_code)
        if exit_code == 0 then
          Snacks.notify.info("Done!", { id = task_id })
        else
          Snacks.notify.error("Job failed with exit code: " .. exit_code, { id = task_id })
        end
      end,
    })
  end
end

map("n", "R", run_current_file, { desc = "run current file" })
