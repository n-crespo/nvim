local supported = {
  "astro",
  "css",
  "graphql",
  "handlebars",
  "html",
  "javascript",
  "javascriptreact",
  "json",
  "jsonc",
  "less",
  "markdown",
  "markdown.mdx",
  "scss",
  "svelte",
  "typescript",
  "typescriptreact",
  "vue",
  "yaml",
}

-- files on the command line: load after first paint (VeryLazy)
-- empty start (dashboard): wait until a real file is opened (LazyFile)
local defer_ev = vim.fn.argc(-1) > 0 and "VeryLazy" or "LazyFile"

return {

  -- NOTE: search for a plugin's config with <leader>fP (or just browse this file)
  --
  -- Use `zMzr` to fold this file into more manageable chunks (this works well
  -- with the nvim-origami plugin installed). My config is in one file because
  -- file reads are SO SLOW on windows that having a scattered config slowed
  -- down my startup.
  --

  -- UI --
  { -- set my custom colorscheme (../../colors/macro.lua)
    "LazyVim/LazyVim",
    opts = { colorscheme = "macro" },
  },
  { -- lualine.nvim (statusbar)
    "nvim-lualine/lualine.nvim",
    dependencies = { "nvim-mini/mini.icons" },
    init = function()
      vim.g.trouble_lualine = false
      vim.g.lualine_laststatus = 3
    end,
    opts = function()
      local icons = LazyVim.config.icons
      local opts = {
        options = {
          padding = 0,
          theme = "minimal", -- use my theme in ../lualine/themes/minimal.lua
          always_divide_middle = true,
          section_separators = { left = "", right = "" },
          component_separators = { left = "", right = "" },
          disabled_filetypes = { statusline = { "snacks_dashboard" } },
        },
        sections = {
          lualine_a = {},
          lualine_b = {
            -- stylua: ignore start
            { function() return " " end, },
            ---@diagnostic disable-next-line: assign-type-mismatch
            LazyVim.lualine.root_dir({ cwd = true }),
            { function() return "  " end, },
            -- stylua: ignore stop
            {
              "branch",
              padding = { left = 0, right = 2 },
              draw_empty = false,
              icon = { "" },
              color = { gui = 'bold' }
            },
          },
          lualine_c = {
            {
              "filetype",
              icon_only = true,
              padding = { left = 0, right = 0 },
              colored = true,
              draw_empty = true,
            },
            {
              LazyVim.lualine.pretty_path(),
              padding = { left = 0, right = 1 },
              draw_empty = false,
            },
            -- stylua: ignore
            {
              function() return "  " .. require("dap").status() end,
              cond = function() return package.loaded["dap"] and require("dap").status() ~= "" end,
              color = function() return { fg = Snacks.util.color("Debug") } end,
            },
            {
              "diagnostics",
              symbols = {
                error = icons.diagnostics.Error,
                warn = icons.diagnostics.Warn,
                info = icons.diagnostics.Info,
                hint = icons.diagnostics.Hint,
              },
              padding = { left = 1 },
            },
            -- {
            --   require("lualine_require").require("lazy.status").updates,
            --   cond = require("lualine_require").require("lazy.status").has_updates,
            --   color = "Special",
            --   padding = { left = 1 },
            -- },
            -- stylua: ignore
            {
              -- this is for showing when a macro is recording
              function() return require("lualine_require").require("noice").api.status.mode.get() end,
              cond = function() return package.loaded["noice"] and
                require("lualine_require").require("noice").api.status.mode.has() end,
              color = "WarningMsg",
              padding = { left = 1 },
            },
          },
          ------- RIGHT SIDE of statusline -----
          lualine_x = {},
          lualine_y = {
            {
              "location",
              cond = function()
                return not string.find(vim.fn.mode():lower(), "[v]")
              end,
              padding = 1,
            },
            {
              "selectioncount",
              padding = 1,
              fmt = function(str)
                if str == "" then
                  return
                end
                local total_width = 6
                local str_len = #str
                if str_len < total_width and str_len ~= "" then
                  local padding = total_width - str_len
                  local right_pad = math.floor(padding / 2)
                  local left_pad = padding - right_pad
                  return string.rep(" ", left_pad) .. str .. string.rep(" ", right_pad)
                else
                  return str
                end
              end,
            },
            { "progress", padding = 1 },
            {
              function()
                return "󰖳"
              end,
              cond = function()
                return vim.g.is_win
              end,
              padding = { left = 1, right = 0 },
              color = nil,
            },
            {
              "hostname",
              padding = 1,
              color = nil,
            },
          },
          lualine_z = {
            {
              function()
                return ""
              end,
              padding = 1,
              color = {
                fg = Snacks.util.color("String"),
              },
            },
          },
        },
      }
      return opts
    end,
  },
  { -- bufferline.nvim (tab bar)
    "akinsho/bufferline.nvim",
    event = function()
      return "LazyFile"
    end,
    opts = function()
      local ignored_bt = { prompt = true, nofile = true, terminal = true, quickfix = true }
      vim.api.nvim_create_user_command("BufferLineRename", function(opts)
        local key = "BufferLineCustomName" .. vim.api.nvim_get_current_tabpage()
        vim.g[key] = opts.args ~= "" and opts.args or nil
        vim.api.nvim_exec_autocmds("User", { pattern = "BufferLineRenamed" })
      end, { nargs = "?", desc = "Rename the current tab" })

      vim.api.nvim_create_autocmd("TabClosed", {
        desc = "Clear custom tabnames on tab close",
        callback = function(args)
          vim.g["BufferLineCustomName" .. args.file] = nil
        end,
      })
      return {
        options = {
          style_preset = require("bufferline").style_preset.no_italic,
          mode = "tabs",
          tab_size = 22,
          enforce_regular_tabs = false,
          truncate_names = false,
          always_show_bufferline = true,
          show_duplicate_prefix = false,
          show_close_icon = false,
          name_formatter = function(buf)
            local name = vim.g["BufferLineCustomName" .. buf.tabnr]
            if name and name ~= "" then
              return name
            elseif vim.bo[buf.bufnr].filetype == "checkhealth" then
              return ":checkhealth"
            end
            return buf.name
          end,
          custom_filter = function(buf_number)
            local ft = vim.api.nvim_get_option_value("filetype", { buf = buf_number })
            local bt = vim.api.nvim_get_option_value("buftype", { buf = buf_number })
            local bh = vim.api.nvim_get_option_value("bufhidden", { buf = buf_number })
            return ft == "checkhealth" or (not ignored_bt[bt] and bh == "")
          end,
        },
      }
    end,
    keys = {
      { "<leader>bl", false },
      { "<leader>br", false },
      { "<leader>bp", false },
      { "<leader>bP", false },
      { "<leader>bj", false },
      { "<C-CR>", "<cmd>tabedit<cr>", { desc = "New Tab" } },
      { "<C-Space>", "<cmd>tabedit<cr>", { desc = "New Tab" } },
      {
        "<leader>r",
        function()
          vim.ui.input({ prompt = "Rename tab to: " }, function(input)
            if input then
              vim.cmd("BufferLineRename " .. input)
            end
          end)
        end,
        desc = "Rename Tab",
      },

      {
        "<A-,>",
        function()
          vim.cmd(vim.fn.tabpagenr() == 1 and "tabmove" or "-tabmove")
        end,
        desc = "Move Tab Left",
      },
      {
        "<A-;>",
        function()
          vim.cmd(vim.fn.tabpagenr() == vim.fn.tabpagenr("$") and "0tabmove" or "+tabmove")
        end,
        desc = "Move Tab Right",
      },
    },
  },
  { -- noice.nvim (cmdline, other UI)
    "folke/noice.nvim",
    opts = {
      presets = { lsp_doc_border = true },
      -- cmdline = { view = "cmdline" },
      notify = { enabled = false },
      views = {
        mini = { win_options = { winblend = 0 } }, -- transparent lsp progress window
      },
      lsp = {
        progress = {
          format = {
            "({data.progress.percentage}%) ",
            { "{spinner} ", hl_group = "NoiceLspProgressSpinner" },
            { "{data.progress.title} ", hl_group = "NoiceLspProgressTitle" },
            { "{data.progress.client} ", hl_group = "NoiceLspProgressClient" },
          },
          format_done = {
            { "✔  ", hl_group = "NoiceLspProgressSpinner" },
            { "{data.progress.title} ", hl_group = "NoiceLspProgressTitle" },
            { "{data.progress.client} ", hl_group = "NoiceLspProgressClient" },
          },
        },
        hover = { enabled = true, silent = true },
        signature = { enabled = false },
        documentation = {
          opts = {
            win_options = { wrap = true },
            position = { row = 2 },
          },
        },
      },
    },
    config = function(_, opts)
      if vim.o.filetype == "lazy" then -- same as LazyVim's config
        vim.cmd([[messages clear]])
      end
      require("noice").setup(opts)

      -- FIX: on nvim >= 0.11 noice stashes `msg_show.confirm` messages and
      -- shows them on the *next* cmdline_show. If a confirm never gets its
      -- prompt cmdline, the stale message pops up as an empty "Confirm" box
      -- (title squashed to "C…") the next time `:` or `/` is pressed.
      -- A real confirm prompt has an empty firstc, so drop the stash otherwise.
      local Cmdline = require("noice.ui.cmdline")
      local on_show = Cmdline.on_show
      Cmdline.on_show = function(event, content, pos, firstc, ...)
        if firstc ~= nil and firstc ~= "" then
          Cmdline.confirm_message = nil
        end
        return on_show(event, content, pos, firstc, ...)
      end
    end,
    keys = {
      { "<leader>snt", false },
      { "<leader>sna", false },
      { "<leader>snh", false },
      { "<leader>snl", false },
      { "<leader>sn", false },
      { "<leader>snd", false },
      {
        "<leader>n",
        function()
          require("noice").cmd("all")
        end,
        desc = "Noice/Messages",
      },
    },
  },
  { -- which-key.nvim (keymap help)
    "folke/which-key.nvim",
    opts = {
      filter = function(mapping) -- exclude mappings without a description
        return mapping.desc ~= "" and mapping.desc
      end,
      show_help = false,
      plugins = {
        marks = true,
        spelling = false,
        presets = { motions = true, operators = true },
      },
      win = {
        no_overlap = false,
        border = "rounded",
      },
      spec = {
        {
          mode = { "n", "v" },
          { "<R>", group = "run", icon = "" },
          { "<leader>q", group = "Close Window" },
          { "<leader>a", group = "+ai" },
        },
      },
    },
    keys = {
      { "<leader>K", nil },
      { "<leader><Tab><Tab>", nil },
      { "<leader><Tab>]", nil },
      { "<leader><Tab>[", nil },
      { "<leader><Tab>f", nil },
      { "<leader><Tab>d", nil },
      { "<leader><Tab>l", nil },
      { "<leader><Tab>l", nil },
      { "<leader>-", nil },
      { "<leader>w-", nil },
      { "<leader>w|", nil },
      { "<leader>|", nil },
      { "<leader>bb", nil },
      { "<leader>bD", nil },
      { "<leader>qq", nil },
    },
  },
  { -- gitsigns (git in statuscolumn)
    "gitsigns.nvim",
    event = false, -- disable lazyvim load event
    opts = {
      preview_config = {
        border = "rounded",
      },
    },
  },
  { "gitsigns.nvim", event = defer_ev }, -- lazy load gitsigns
  { -- mini.files (file explorer)
    "nvim-mini/mini.files",
    keys = {
      -- open mini.files in current buffer's directory, if error is thrown fallback to cwd
      {
        "<leader>e",
        function()
          require("mini.files").open(require("custom.utils").get_dir_with_fallback(vim.fn.expand("%:t")))
        end,
        desc = "Explore",
      },
    },
    init = function()
      vim.api.nvim_create_autocmd("BufEnter", {
        desc = "Load mini.files on first directory buffer",
        callback = function(args)
          if package.loaded["mini.files"] then
            return true
          end
          local stat = vim.uv.fs_stat(vim.api.nvim_buf_get_name(args.buf))
          if not (stat and stat.type == "directory") then
            return
          end
          -- replay BufEnter so mini.files' own directory handling takes over
          local function load()
            require("mini.files")
            vim.api.nvim_exec_autocmds("BufEnter", { group = "MiniFiles", buffer = args.buf })
          end
          if vim.v.vim_did_enter == 1 then
            load()
          else
            -- wait for UIEnter so snacks has replaced vim.ui.select first;
            -- otherwise mini.files saves the builtin and restores it on close
            vim.api.nvim_create_autocmd("UIEnter", { once = true, callback = load })
          end
          return true
        end,
      })
    end,
    config = function(_, opts)
      local mini_files = require("mini.files")
      local show_dotfiles = true
      ---@diagnostic disable-next-line: unused-local
      local filter_show = function(fs_entry)
        return true
      end
      local filter_hide = function(fs_entry)
        return not vim.startswith(fs_entry.name, ".")
          and not vim.endswith(fs_entry.name, ".jprf")
          and not vim.endswith(fs_entry.name, ".prf")
          and not vim.endswith(fs_entry.name, ".prf~")
          and not vim.endswith(fs_entry.name, ".jprf")
      end

      local files_set_cwd = function()
        local cur_entry_path = MiniFiles.get_fs_entry().path
        local cur_directory = vim.fs.dirname(cur_entry_path)
        if cur_directory ~= nil then
          vim.fn.chdir(cur_directory)
        end
        vim.notify(vim.fn.fnamemodify(vim.fn.getcwd(), ":~"), vim.log.levels.INFO, {})
      end

      local toggle_dotfiles = function()
        show_dotfiles = not show_dotfiles
        local new_filter = show_dotfiles and filter_show or filter_hide
        mini_files.refresh({ content = { filter = new_filter } })
      end

      -- open file in new tab
      local map_tab = function(buf_id, lhs)
        local rhs = function()
          local cur_entry_path = MiniFiles.get_fs_entry().path

          -- ignore if directory
          local stat = vim.loop.fs_stat(cur_entry_path)
          if stat and stat.type == "directory" then
            return
          end

          if cur_entry_path ~= nil then
            mini_files.close()
            -- create new tab and capture its window id
            vim.cmd("tabedit " .. cur_entry_path)
          end
        end

        local desc = "Open in new tab"
        vim.keymap.set("n", lhs, rhs, { buffer = buf_id, desc = desc })
      end

      -- for setting up mappings to open file in split
      local map_split = function(buf_id, lhs, direction, close_on_file)
        local rhs = function()
          local new_target_window
          local cur_target_window = mini_files.get_explorer_state().target_window
          if cur_target_window ~= nil then
            vim.api.nvim_win_call(cur_target_window, function()
              vim.cmd("belowright " .. direction .. " split")
              new_target_window = vim.api.nvim_get_current_win()
            end)

            mini_files.set_target_window(new_target_window)
            mini_files.go_in({ close_on_file = close_on_file })
          end
        end

        local desc = "Open in " .. direction .. " split"
        if close_on_file then
          desc = desc .. " and close"
        end
        vim.keymap.set("n", lhs, rhs, { buffer = buf_id, desc = desc })
      end

      vim.api.nvim_create_autocmd("User", {
        pattern = "MiniFilesActionRename",
        callback = function(event)
          Snacks.rename.on_rename_file(event.data.from, event.data.to)
        end,
      })

      mini_files.setup({
        options = {
          permanent_delete = false,
          use_as_default_explorer = true,
        },
        windows = {
          max_number = math.huge,
          preview = true,
          width_focus = 30,
          width_preview = 30,
        },
        mappings = {
          go_in_plus = "<CR>",
          go_out_plus = "",
          go_in_horizontal_plus = "_",
          go_in_vertical_plus = "|",
          go_home = "gh",
          go_here = "gH",
          go_config = "gc",
        },
      })

      -- setting up keymaps
      vim.api.nvim_create_autocmd("User", {
        pattern = "MiniFilesBufferCreate",
        group = vim.api.nvim_create_augroup("mini-file-buffer", { clear = true }),
        callback = function(args)
          local b = args.data.buf_id

          local map = function(lhs, rhs, desc)
            vim.keymap.set("n", lhs, rhs, { buffer = b, desc = desc, remap = false })
          end

          map(opts.mappings and opts.mappings.toggle_hidden or "g.", toggle_dotfiles, "Toggle hidden files")
          map(opts.mappings and opts.mappings.go_here or "gH", files_set_cwd, "Go here (cwd)")
          map(opts.mappings and opts.mappings.go_config or "gd", function()
            mini_files.open(vim.api.nvim_get_runtime_file("", true)[1])
          end, "Go to config directory")
          map(opts.mappings and opts.mappings.go_home or "gh", function()
            MiniFiles.open(vim.fn.expand("~"))
          end, "Go to home directory")

          -- don't center motions
          vim.keymap.set("n", "<C-d>", "<C-d>", { remap = false, buffer = b })
          vim.keymap.set("n", "<C-u>", "<C-u>", { remap = false, buffer = b })

          -- split keymaps
          map_split(b, "_", "horizontal", false)
          map_split(b, "|", "vertical", false)
          map_tab(b, "<S-CR>")
          map_tab(b, "<C-CR>")
        end,
      })
    end,
  },
  { -- mini.hipatterns (highlighting colors in code)
    "nvim-mini/mini.hipatterns",
    opts = function(_, opts)
      local hipatterns = require("mini.hipatterns")

      -- Returns hex color group for matching rgb() color.
      --
      ---@param match string
      ---@return string|nil
      local rgb_color = function(_, match)
        local style = "bg" -- 'fg' or 'bg', for extmark_opts_inline use 'fg'
        local red, green, blue = match:match("rgb%((%d+), ?(%d+), ?(%d+)%)")
        local hex = string.format("#%02x%02x%02x", red, green, blue)
        return hipatterns.compute_hex_color_group(hex, style)
      end

      -- Returns hex color group for matching rgba() color
      -- or false if alpha is nil or out of range.
      -- The use of the alpha value refers to a black background.
      --
      ---@param match string
      ---@return string|nil
      local rgba_color = function(_, match)
        local style = "bg" -- 'fg' or 'bg', for extmark_opts_inline use 'fg'
        local red, green, blue, alpha = match:match("rgba%((%d+), ?(%d+), ?(%d+), ?(%d*%.?%d*)%)")
        alpha = tonumber(alpha)
        if alpha == nil or alpha < 0 or alpha > 1 then
          return false
        end
        local hex = string.format("#%02x%02x%02x", red * alpha, green * alpha, blue * alpha)
        return hipatterns.compute_hex_color_group(hex, style)
      end

      -- add support for rgb/rgba color highlights
      -- `rgb(r, g, b)`
      opts.highlighters.rgb_color = {
        pattern = "rgb%(%d+, ?%d+, ?%d+%)",
        group = rgb_color,
        extmark_opts = { priority = 2000 },
      }
      -- `rgba(r, g, b, a)`
      opts.highlighters.rgba_color = {
        pattern = "rgba%(%d+, ?%d+, ?%d+, ?%d*%.?%d*%)",
        group = rgba_color,
        extmark_opts = { priority = 2000 },
      }
      return opts
    end,
  },
  { -- match paren (highlight matching paren)
    "monkoose/matchparen.nvim",
    event = "LazyFile",
    opts = {},
  },
  { -- scrollEOF (don't scroll to bottom)
    "Aasim-A/scrollEOF.nvim",
    event = "VeryLazy",
    opts = {
      pattern = "*",
      disabled_filetypes = {
        "minifiles",
        "minifiles-help",
        "snacks_terminal",
        "crunner",
      },
    },
  },
  { -- todo comments (highlight todo comments)
    "folke/todo-comments.nvim",
    vscode = true,
    opts = {
      highlight = {
        comments_only = false,
        multiline = true,
      },
      keywords = {
        TODO = {
          color = "#8A9A7B",
        },
      },
    },
    keys = {
      {
        "<leader>st",
        function()
          ---@diagnostic disable-next-line: undefined-field
          Snacks.picker.todo_comments({
            cwd = LazyVim.root.get({ normalize = true }),
          })
        end,
        desc = "Todo",
      },
      {
        "<leader>sT",
        function()
          Snacks.picker.todo_comments({
            keywords = { "TODO", "FIX", "FIXME" },
            cwd = LazyVim.root.get({ normalize = true }),
          })
        end,
        desc = "Todo/Fix/Fixme",
      },
    },
  },

  -- SNACKS UI -
  { -- snacks (general)
    "folke/snacks.nvim", -- general
    opts = {
      words = { enabled = false },
      scroll = { enabled = false },
      animate = { enabled = true },
      quickfile = { enabled = true },
      statuscolumn = { enabled = true },
      input = { enabled = true },
      rename = { enabled = true },
      git = { enabled = true },
      scope = { enabled = true },
      notifier = { enabled = true },
      gitbrowse = { enabled = true },
      scratch = { ft = "markdown" },
      styles = {
        scratch = { wo = { number = false, cursorline = false, statuscolumn = " ", wrap = true } },
        terminal = { wo = { winbar = "" } },
        lazygit = { width = 0, height = 0 }, -- 0 = full editor size
        notification = { wo = { winblend = 0 } },
        border = "rounded",
      },
      lazygit = {
        config = {
          gui = {
            -- snacks' theme overrides lazygit/config.yml's
            theme = {
              cherryPickedCommitFgColor = { "blue", "reverse", "bold" },
              cherryPickedCommitBgColor = { "default" },
            },
          },
          os = {
            -- required since we override `q` to close window and nvim-remote preset sends `q`
            editPreset = vim.g.is_win and "nvim" or "",
            edit = vim.g.is_win and ""
              or '[ -z "$NVIM" ] && (nvim -- {{filename}}) || (nvim --server "$NVIM" --remote-send "<cmd>wincmd c<cr>" && nvim --server "$NVIM" --remote-tab {{filename}})',
            editAtLine = vim.g.is_win and ""
              or '[ -z "$NVIM" ] && (nvim +{{line}} -- {{filename}}) || (nvim --server "$NVIM" --remote-send "<cmd>wincmd c<cr>" &&  nvim --server "$NVIM" --remote-tab {{filename}} && nvim --server "$NVIM" --remote-send ":{{line}}<CR>")',
            editAtLineAndWaitTemplate = "nvim +{{line}} {{filename}}",
            openDirInEditor = vim.g.is_win and ""
              or '[ -z "$NVIM" ] && (nvim -- {{dir}}) || (nvim --server "$NVIM" --remote-send "<cmd>wincmd c<cr>" && nvim --server "$NVIM" --remote-tab {{dir}})',
            editInTerminal = true,
          },
        },
      },
    },
    keys = {
      { "<leader>dpp", nil },
      { "<leader>dph", nil },
      { "<leader>dps", nil },
      { "<leader>S", nil },
      { "<leader>n", nil },
      {
        "<leader>un",
        function()
          Snacks.notifier.hide()
        end,
        desc = "Dismiss All Notifications",
      },
    },
  },
  { -- snacks (dashboard)
    "folke/snacks.nvim", -- dashboard
    opts = {
      dashboard = {
        width = 50,
        preset = {
          header = "NVIM",
          keys = {
            { icon = " ", key = "e", desc = "Explore", action = "<leader>e" },
            { icon = " ", key = "o", desc = "Open a File", action = ":lua LazyVim.pick('oldfiles')()" },
            {
              icon = " ",
              key = "c",
              desc = "Config",
              action = ":lua LazyVim.pick.config_files()()",
            },
            { icon = "󰑓 ", key = "s", desc = "Restore Session", section = "session" },
            { icon = "󰒲 ", key = "l", desc = "Lazy", action = ":Lazy", enabled = package.loaded.lazy ~= nil },
            { icon = " ", key = "q", desc = "Quit", action = ":qa" },
          },
        },
        sections = {
          { section = "header", padding = 1 },
          { section = "keys", gap = 1, padding = 2 },
          -- { pane = 2, section = "projects", height = 5 },
          { section = "startup" },
        },
      },
    },
  },
  { -- snacks (input UI)
    "folke/snacks.nvim", -- input
    opts = {
      ---@type table<string, snacks.win.Config>
      styles = {
        above_cursor = {
          backdrop = false,
          position = "float",
          title_pos = "left",
          height = 1,
          noautocmd = true,
          width = 40,
          relative = "cursor",
          row = -3,
          col = 0,
          wo = {
            cursorline = false,
          },
          bo = {
            filetype = "snacksinput",
            buftype = "prompt",
          },
          --- buffer local variables
          b = {
            completion = false, -- disable blink completions in input
          },
        },
      },
      input = {
        enabled = true,
        win = {
          style = "above_cursor",
        },
      },
    },
  },
  { -- snacks (zen mode)
    "folke/snacks.nvim", -- zen
    opts = {
      styles = {
        quiet = {
          enter = true,
          fixbuf = false,
          minimal = false,
          width = 120,
          height = 0,
          backdrop = { transparent = true, blend = 0 },
          keys = { q = false },
          zindex = 40,
          wo = {
            winhighlight = "NormalFloat:Normal",
            statuscolumn = " ",
            number = false,
            cul = false,
          },
          w = {
            snacks_main = true,
          },
        },
      },
      zen = {
        enabled = true,
        backdrop = { transparent = true, blend = 0 },
        toggles = { dim = false },
        zoom = { win = { style = "zen" } },
        win = { style = "quiet" },
        on_close = function()
          vim.cmd([[set stal=2]])
        end,
        on_open = function()
          vim.cmd([[set stal=0]]) -- hide tabline/bufferline
          vim.cmd([[norm zz]]) -- center the cursor
        end,
      },
    },
    keys = {
      {
        "<leader>Z",
        function()
          Snacks.zen()
        end,
        desc = "Toggle Zen Mode",
      },
      {
        "<leader>z",
        function()
          Snacks.zen.zoom()
        end,
        desc = "Toggle Zoom",
      },
    },
  },
  { -- snacks (images)
    -- this doesn't work in windows terminal but sixel does (used in yazi)
    "folke/snacks.nvim", -- image
    ---@type snacks.Config
    opts = {
      image = {
        enabled = false,
        math = {
          enabled = true,
          latex = {
            font_size = "large",
          },
        },
      },
    },
  },
  { -- snacks (indent guides)
    "folke/snacks.nvim", -- indent
    opts = {
      indent = {
        enabled = true,
        indent = { enabled = true },
        scope = { enabled = true },
        animate = { enabled = false },
      },
    },
  },

  -- ICONS --
  { -- mini.icons (some overrides)
    "nvim-mini/mini.icons",
    lazy = true,
    opts = {
      default = {
        file = { glyph = "󰈤" },
      },
      extension = {
        h = { glyph = "", hl = "MiniIconsPurple" },
        hpp = { glyph = "", hl = "MiniIconsPurple" },
        pvs = { glyph = "", hl = "PVSBlue" },
        prf = { glyph = "󱇚", hl = "MiniIconsGrey" },
        prl = { glyph = "󱇚", hl = "MiniIconsGrey" },
      },
      filetype = {
        cf = { glyph = "", hl = "MiniIconsBlue" },
        mermaid = { glyph = " ", hl = "MiniIconsBlue" },
        Rmd = { glyph = "", hl = "MiniIconsBlue" },
        rmd = { glyph = "", hl = "MiniIconsBlue" },
        autohotkey = { glyph = "", hl = "MiniIconsGreen" },
        minifiles = { glyph = "", hl = "MiniIconsYellow" },
        objdump = { glyph = "󰘨" },
        matlab = { glyph = "", hl = "MiniIconsRed" },
        c = { glyph = "", hl = "MiniIconsBlue" },
        plan = { glyph = "", hl = "MiniIconsRed" },
        qml = { glyph = "", hl = "MiniIconsGreen" }, -- U+F375 (same as lazygit)
        tla = { glyph = "󱇯", hl = "MiniIconsAzure" }, -- U+F11EF (state machine)
      },
    },
  },
  { -- (more icon overrides)
    "LazyVim/LazyVim",
    opts = {
      icons = {
        kinds = {
          Text = "󰉿 ",
          Variable = " ",
        },
      },
    },
  },

  -- CORE FUNCTIONS --
  { -- flatten.nvim (merge instances)
    "willothy/flatten.nvim",
    cond = vim.g.is_win,
    lazy = false,
    config = true,
    opts = {
      window = { open = "tab" },
      hooks = {
        pre_open = function()
          -- if file was opened from a terminal, close that terminal
          if vim.bo.buftype == "terminal" then
            vim.api.nvim_win_close(0, false)
          end
        end,
      },
    },
  },
  { -- persistence.nvim (sessions)
    "folke/persistence.nvim",
    event = "VeryLazy",
    opts = function(_, opts)
      -- properly set titlestring when persistence is loaded
      vim.api.nvim_create_autocmd("User", {
        desc = "set titlestring on persistence.nvim restore",
        pattern = "PersistenceLoadPost",
        callback = function()
          require("custom.utils").set_titlestring()
        end,
      })
      return {}
    end,
    keys = {
      { "<leader>qs", nil },
      { "<leader>ql", nil },
      { "<leader>qd", nil },
      { "<leader>qS", nil },
    },
  },
  { -- nvim-origami (folds)
    "chrisgrieser/nvim-origami",
    event = "LazyFile",
    opts = {
      pauseFoldsOnSearch = false,
      foldtext = {
        lineCount = {
          template = " %d",
        },
      },
    },
  },
  { -- flash.nvim (navigation)
    "folke/flash.nvim",
    dependencies = {
      {
        "folke/which-key.nvim",
        opts = {
          spec = {
            { "<BS>", desc = "Decrement Selection", mode = "x" },
            { "<CR>", desc = "Increment Selection", mode = { "x", "n" } },
          },
        },
      },
    },
    event = function()
      return {}
    end,
    opts = {
      search = {
        mode = "fuzzy",
        multi_window = false,
      },
      label = {
        uppercase = false,
        style = "inline",
        exclude = "cdoy",
      },
      jump = {
        nohlsearch = true, -- clear highlight after jump
        autojump = false, -- automatically jump when there is only one match
      },
      highlight = {
        backdrop = false, -- do not dim the background
      },
      modes = {
        -- `f`, `F`, `t`, `T`, `;` and `,` motions
        char = { enabled = false },
        search = { enabled = false },
      },
      prompt = {
        win_config = {
          border = "none",
        },
      },
    },
    keys = {
      -- Simulate nvim-treesitter incremental selection
      {
        "v<cr>",
        mode = { "n", "o" },
        function()
          require("flash").treesitter({
            actions = {
              ["<CR>"] = "next",
              ["<BS>"] = "prev",
            },
          })
        end,
        desc = "Treesitter Incremental Selection",
      },
      {
        "<C-space>",
        mode = { "n", "o", "x" },
        false,
      },
    },
  },
  { -- nvim-spider (navigation)
    "chrisgrieser/nvim-spider",
    vscode = true,
    keys = {
      {
        "e",
        function()
          require("spider").motion("e")
        end,
        mode = { "n", "o", "x" },
      },
      {
        "w",
        function()
          require("spider").motion("w")
        end,
        mode = { "n", "o", "x" },
      },
      {
        "e",
        function()
          require("spider").motion("e")
        end,
        mode = { "n", "o", "x" },
      },
      {
        "b",
        function()
          require("spider").motion("b")
        end,
        mode = { "n", "o", "x" },
      },
      {
        "ge",
        function()
          require("spider").motion("ge")
        end,
        mode = { "n", "o", "x" },
      },
    },
  },
  { -- snacks (terminal)
    "folke/snacks.nvim", -- terminal
    opts = function(_, opts)
      if vim.g.is_win then
        LazyVim.terminal.setup("pwsh")
      end
      opts.terminal = {
        enabled = true,
        win = { keys = { nav_l = "<C-l>", nav_j = "<C-j>", nav_k = "<C-k>" } },
      }
      return opts
    end,
    keys = {
      -- note: this assumes your terminal can recognize the <C-/> and <C-S-/> keys
      { "<C-S-_>", nil },
      { "<C-_>", nil },
      { "<leader>ft", nil },
      { "<leader>fT", nil },
      {
        "<C-q>",
        function()
          require("snacks.terminal").focus(nil, {
            win = { position = "bottom" },
            env = { SNACKS_TERM_ID = "bottom_terminal" },
          })
        end,
        desc = "Toggle bottom terminal",
        mode = { "n", "t" },
      },
      {
        "<C-s-/>",
        function()
          require("snacks.terminal").focus(nil, {
            win = { position = "float", border = "rounded" },
            env = { SNACKS_TERM_ID = "floating_terminal" },
          })
        end,
        desc = "Toggle floating terminal",
        mode = { "n", "t" },
      },
      {
        "<C-?>",
        function()
          require("snacks.terminal").focus(nil, {
            win = { position = "float", border = "rounded" },
            env = { SNACKS_TERM_ID = "floating_terminal" },
          })
        end,
        desc = "Toggle floating terminal",
        mode = { "n", "t" },
      },
    },
  },
  { -- snacks (picker)
    "folke/snacks.nvim", -- picker
    opts = {
      picker = {
        layout = {
          cycle = true,
          preset = function()
            if vim.o.lines <= 23 and vim.o.columns <= 22 then
              return "small"
            elseif vim.o.columns <= 116 then
              return "vertical"
            else
              return "default"
            end
          end,
        },
        layouts = {
          vscode = {
            layout = {
              preview = false,
              backdrop = false,
              row = 2,
              width = 64,
              min_width = 64,
              height = 0.45,
              border = "none",
              box = "vertical",
              {
                win = "input",
                height = 1,
                border = "rounded",
                title = "{title} {live} {flags}",
                title_pos = "center",
              },
              { win = "list", border = "rounded" },
              { win = "preview", title = "{preview}", border = "rounded" },
            },
          },
          -- this is just vertical but without a preview
          small = {
            layout = {
              box = "horizontal",
              width = 0.8,
              min_width = 60,
              height = 0.8,
              {
                box = "vertical",
                border = "rounded",
                title = "{title} {live} {flags}",
                { win = "input", height = 1, border = "bottom" },
                { win = "list", border = "none" },
              },
            },
          },
          vertical = {
            layout = {
              box = "vertical",
              width = 0.8,
              min_width = 40,
              height = 0.8,
              min_height = 20,
              {
                box = "vertical",
                border = "rounded",
                title = "{title} {live} {flags}",
                { win = "input", height = 1, border = "bottom" },
                { win = "list", border = "none" },
              },
              { win = "preview", title = "{preview}", height = 0.45, border = "rounded" },
            },
          },
          default = {
            layout = {
              box = "horizontal",
              width = 0.85,
              min_width = 80,
              height = 0.8,
              {
                box = "vertical",
                border = "rounded",
                title = "{title} {live} {flags}",
                { win = "input", height = 1, border = "bottom" },
                { win = "list", border = "none" },
              },
              { win = "preview", title = "{preview}", border = "rounded", width = 0.5 },
            },
          },
        },
        db = {
          sqlite3_path = "/lib/x86_64-linux-gnu/libsqlite3.so.0.8.6",
        },
        sources = { files = { hidden = true, ignored = false } },
        formatters = {
          file = {
            filename_first = true, -- display filename before the file path
            truncate = "center", -- truncate center of long paths
          },
        },
        ---@class snacks.picker.previewers.Config
        previewers = {
          diff = { style = "terminal" },
        },
        matcher = {
          frecency = true,
          cwd_bonus = true,
          history_bonus = true,
        },
        win = {
          -- input window
          input = {
            keys = {
              -- custom
              ["<C-a>"] = { nil, mode = { "i", "n" } },
              ["<Tab>"] = { "cycle_win", mode = { "i", "n" } },
              ["<S-CR>"] = { "tab", mode = { "i", "n" } },
              ["<C-CR>"] = { "tab", mode = { "i", "n" } },
              ["<C-BS>"] = { "<c-s-w>", mode = { "i" }, expr = true, desc = "delete word" },

              ["<C-p>"] = { "history_back", mode = { "i", "n" } },
              ["<C-n>"] = { "history_forward", mode = { "i", "n" } },

              -- <C-/> conflicts with commenting keymap
              ["<c-s-/>"] = { "toggle_help", mode = { "i", "n" } },
              ["<c-/>"] = { "toggle_help", mode = { "i", "n" } },

              -- exit when exiting insert mode
              ["<Esc>"] = { "cancel", mode = { "n", "i" } },

              -- misc
              ["<S-Tab>"] = { "cycle_win", mode = { "i", "n" } },
              ["<C-Space>"] = { "toggle_live", mode = { "i", "n" } },
              ["<c-s>"] = { "edit_split", mode = { "i", "n" } },
              ["<c-t>"] = { "trouble_open", mode = { "i", "n" } },

              -- scrolling
              ["<c-f>"] = { "preview_scroll_down", mode = { "i", "n" } },
              ["<c-b>"] = { "preview_scroll_up", mode = { "i", "n" } },
              ["<c-d>"] = { "preview_scroll_down", mode = { "i", "n" } },
              ["<c-u>"] = { "preview_scroll_up", mode = { "i", "n" } },

              -- what does this do??
              ["<c-g>"] = { "toggle_live", mode = { "i", "n" } },
              ["<a-y>"] = { "toggle_follow", mode = { "i", "n" } },

              -- alt mappings
              ["<a-o>"] = { "toggle_maximize", mode = { "i", "n" } },
              ["<D-o>"] = { "toggle_maximize", mode = { "i", "n" } },
              ["<a-i>"] = { "toggle_ignored", mode = { "i", "n" } },
              ["<D-i>"] = { "toggle_ignored", mode = { "i", "n" } },
              ["<a-.>"] = { "toggle_hidden", mode = { "i", "n" } },
              ["<D-.>"] = { "toggle_hidden", mode = { "i", "n" } },
              ["<a-p>"] = { "toggle_preview", mode = { "i", "n" } },
              ["<D-p>"] = { "toggle_preview", mode = { "i", "n" } },
            },
            b = {
              minipairs_disable = true,
            },
          },
          list = {
            keys = {
              ["<Tab>"] = { "focus_input", mode = { "i", "n" } },
              ["<S-Tab>"] = { "", mode = { "i", "n" } },
            },
          },
          -- preview window
          preview = {
            keys = {
              ["<a-o>"] = { "toggle_maximize", mode = { "i", "n" } },
              ["<S-Tab>"] = { "focus_input" },
              ["<Tab>"] = { "focus_input" },
              ["<Esc>"] = "close",
              ["i"] = "focus_input",
            },
            -- wo = { number = false, statuscolumn = " " },
          },
        },
      },
    },
    keys = {
      -- stylua: ignore start
      { "<leader>sg", nil },
      { "<leader>fb", nil },
      { "<leader>fB", nil },
      { "<leader>fr", nil },
      { "<leader>ff", nil },
      { "<leader>sc", nil },
      { "<leader>sC", nil },
      { "<leader>sG", nil },
      { "<leader>sl", nil },
      { '<leader>s"', nil },
      { "<leader>sd", nil },
      { "<leader>sD", nil },
      { "<leader>s/", nil },
      { "<leader>qp", nil },
      { "<leader>sB", nil },
      { "<leader>fF", nil },
      { "<leader>fg", nil },
      { "<leader>fR", nil },
      { "<leader>sw", nil },
      { "<leader>sW", nil },
      { "<leader>sM", nil },
      { "<leader>sm", nil },
      { "<leader>sb", nil },
      { "<leader>sj", nil },
      { "<leader>:", nil },
      { "<leader>sR", nil },
      { "<leader>sq", nil }, -- quickfix list
      { "<leader>gG", nil }, -- lazygit cwd
      { "<leader>/", function() Snacks.picker.grep({ cwd = LazyVim.root.get({ normalize = true }) }) end, desc = "Grep", },
      { "<leader>fo", function() Snacks.picker.recent() end, desc = "Pick Files (old)", },
      { "<M-o>",      function() Snacks.picker.smart() end, desc = "Pick Files (smart)", },
      { "<leader>fO", function() Snacks.picker.smart() end, desc = "Pick Files (smart)", },
      { "<leader>fp", function() Snacks.picker.files({ cwd = require("lazy.core.config").options.root, title = "Plugin Files" }) end, desc = "Plugin Files", },
      { "<leader>fP", function() Snacks.picker.lazy({ title = "Plugin Configs" }) end, desc = "Plugin Configs", },
      { "<leader>sp", function() Snacks.picker.pickers() end, desc = "Pickers", },
      { "<leader>cl", function() Snacks.picker.lsp_config() end, desc = "Lsp Info", },
      { "<leader>sr", function() Snacks.picker.resume() end, desc = "Resume", },
      { "<leader>s;", function() Snacks.picker.commands({ layout = "vscode", title = "Commands" }) end, desc = "Commands", },
      { "<leader>g/", function() Snacks.picker.grep_word({ layout = "vertical", cwd = LazyVim.root.get({ normalize = true }) }) end, desc = "Grep (current word)", },
      { "<leader>gL", function() Snacks.picker.git_log_line() end, desc = "Git Log Line" },
      { "<leader>gs", function() Snacks.picker.git_status({cwd = LazyVim.root.get({ normalize = true })}) end, desc = "Git Status" },
      { "<M-P>",       function() Snacks.picker.files({ cwd = vim.fn.getcwd(), title = "Pick Files (cwd)" }) end, desc = "Pick Files (cwd)", },
      { "<M-p>",      function() Snacks.picker.files({ cwd = LazyVim.root.get({ normalize = true }), title = "Pick Files" }) end, desc = "Pick Files", },
      { "<leader><space>", function() Snacks.picker.files({ cwd = LazyVim.root.get({ normalize = true }), title = "Pick Files" }) end, desc = "Pick Files", },
      { "<S-Tab>", "<C-w><C-p>", }, -- this fixes <tab> in preview window
      { "<M-O>", ":find ", desc = "Files (find)", },
      -- stylua: ignore end
      -- Snacks.picker.smart()
      {
        "<leader>F",
        function()
          if vim.fn.executable("zoxide") ~= 1 then
            return vim.notify("Zoxide is not installed", vim.log.levels.WARN)
          end
          Snacks.picker.zoxide({
            title = "Projects",
            confirm = function(picker, item)
              if item then
                vim.fn.chdir(item._path)
                local session = Snacks.dashboard.sections.session()
                if session then
                  vim.cmd(session.action:sub(2))
                  vim.notify("Loading Session at: " .. vim.fn.fnamemodify(item._path, ":~"), "info")
                end
              end
              picker:close()
            end,
          })
        end,
        desc = "Projects",
      },
      {
        "<leader>j",
        function()
          if vim.fn.executable("zoxide") ~= 1 then
            return vim.notify("Zoxide is not installed", vim.log.levels.WARN)
          end
          Snacks.picker.zoxide({
            title = "Jump picker to",
            confirm = function(picker, item)
              if item then
                Snacks.picker.files({
                  cwd = item._path,
                  title = vim.fn.fnamemodify(item._path, ":~"),
                  hidden = true,
                })
              end
              picker:close()
            end,
          })
        end,
        desc = "Jump with Zoxide",
      },
    },
  },
  { -- trouble.nvim (fancy qflist)
    "folke/trouble.nvim",
    keys = {
      { "<leader>xL", false },
      { "<leader>xl", false },
      { "<leader>xt", false },
      { "<leader>xT", false },
      { "<leader>xq", false },
      { "<leader>xQ", false },
      { "<leader>cS", false },
      {
        "<S-CR>",
        "o",
        desc = "Select and Close",
        remap = true,
        ft = "trouble",
        buffer = true,
      },
      {
        "<leader>cs",
        "<cmd>Trouble symbols toggle<CR>",
        desc = "Code Symbols",
      },
    },
  },

  -- LANGUAGE SUPPORT --
  { -- nvim-treesitter (syntax highlighting)
    "nvim-treesitter/nvim-treesitter",
    opts = {
      indent = { enable = true },
      ensure_installed = {
        "comment",
        "css",
        "csv",
        "editorconfig",
        "git_config",
        "ssh_config",
        "todotxt",
        "markdown",
        "zsh",
        "make",
        "cmake",
        -- "objdump",
        -- "latex",
        -- "erlang",
        -- "fish",
      },
    },
  },
  { -- treesitter-context (sticky scroll)
    "nvim-treesitter/nvim-treesitter-context",
    optional = true, -- only enable if enabled by :LazyExtras
    opts = {
      -- multiwindow = true, -- Enable multiwindow support.
      highlight = {
        enable = true, -- false will disable the whole extension
        disable = { "snacks_terminal" }, -- list of language that will be disabled
      },
    },
  },
  { -- (lazy load clangd extensions)
    "p00f/clangd_extensions.nvim",
    optional = true, -- enabled with :LazyExtras
    ft = { "c", "cpp", "objc", "objcpp", "cuda", "proto" },
  },
  { -- typst preview (fix for windows tinymist path)
    "chomosuke/typst-preview.nvim",
    optional = true,
    opts = {
      follow_cursor = true,
      dependencies_bin = { tinymist = vim.g.is_win and "tinymist.cmd" or "tinymist" },
    },
  },
  {
    "neovim/nvim-lspconfig",
    event = false,
    opts = {
      servers = {
        marksman = {
          settings = {
            markdown = {
              code_action = {
                toc = false, -- use doctoc instead!
              },
            },
          },
        },
        tinymist = {
          settings = {
            formatterMode = "prettypst",
          },
        },
      },
    },
  },

  -- LSP/LINT/FORMATTING --
  { -- lspconfig (general)
    "neovim/nvim-lspconfig",
    event = defer_ev,
    opts = {
      inlay_hints = { enabled = false },
      diagnostics = {
        float = {
          border = "rounded", -- rounded border around <leader>cd
        },
      },
      servers = { -- disabling lsp keymaps
        ["*"] = {
          keys = {
            -- disable <C-k> insert mode keymap for focusing signature help window
            { "<C-K>", false, mode = "i" },
            { "<leader>cA", false, mode = "n" },
            { "<leader>cc", false, mode = "n" },
            { "<leader>cC", false, mode = "n" },
            { "<M-n>", false, mode = "n" },
            { "<M-p>", false, mode = "n" },
            -- { "<leader>cR", false, mode = "n" }, -- file rename
            -- { "]]", false, mode = "n" },
            -- { "[[", false, mode = "n" },
          },
        },
        clangd = {
          cmd = {
            "clangd",
            "--background-index",
            "--clang-tidy",
            "--header-insertion=iwyu",
            "--query-driver=/usr/bin/gcc",
          },
        },
        lua_ls = { enabled = false }, -- TEMP: flip to true to re-enable lua_ls
        -- some python things
        -- ruff = { enabled = false },
        -- basedpyright = {
        --   settings = {
        --     basedpyright = {
        --       analysis = {
        --         typeCheckingMode = "standard",
        --       },
        --     },
        --   },
        -- },
      },
    },
  },
  { -- lspconfig (virtual text)
    "neovim/nvim-lspconfig",
    opts = function(_, opts)
      -- adds padding after dot in virt text diagnostic works. well with no in
      -- bg diagnostic virtual text hl (DiagnosticVirtualText{Error/Warn/Hint/Info})
      opts.diagnostics.virtual_text.prefix = opts.diagnostics.virtual_text.prefix .. " "
      return opts
    end,
  },
  { -- mason.nvim (package manager)
    "mason-org/mason.nvim",
    opts = {
      ui = {
        border = "rounded",
        width = 0.8,
        height = 0.8,
      },
      ensure_installed = {},
    },
  },
  { -- conform.nvim (formatters)
    "stevearc/conform.nvim",
    opts = {
      formatters_by_ft = {
        ["asm"] = { "asmfmt" },
        ["json"] = { "jq" },
        ["typst"] = { "prettypst" },
        ["c"] = { "clang-format" },
        ["cpp"] = { "clang-format" },
        ["tex"] = { "tex-fmt" },
        ["make"] = { "mbake" },
        ["tla"] = { "tlafmt" }, -- cargo install tlafmt
        -- ["python"] = { "black" },
        -- ["zsh"] = { "beautysh" },
      },
      formatters = {
        tlafmt = { command = "tlafmt", args = { "--stdin" } },
        beautysh = {
          append_args = { "--indent-size", "2" },
        },
      },
    },
  },
  { -- nvim-lint (linters)
    "mfussenegger/nvim-lint",
    event = "LazyFile",
    opts = function(_, opts)
      opts.linters_by_ft = opts.linters_by_ft or {}
      opts.linters_by_ft.tla = { "sany" }
      opts.linters = opts.linters or {}
      opts.linters.sany = require("custom.sany")
    end,
  },

  -- TEXT EDITING --
  { -- blink.cmp (completion menu)
    "saghen/blink.cmp",
    event = { "InsertEnter", "CmdlineEnter" },
    -- build = "cargo build --release",
    opts = {
      cmdline = {
        enabled = true,
        keymap = {
          ["<C-j>"] = {
            "select_next",
            function()
              vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes("<Down>", true, true, true), "n", true)
            end,
          },
          ["<C-k>"] = {
            "select_prev",
            function()
              vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes("<Up>", true, true, true), "n", true)
            end,
          },
          ["<C-n>"] = {
            function()
              vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes("<Down>", true, true, true), "n", true)
            end,
          },
          ["<C-p>"] = {
            function()
              vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes("<Up>", true, true, true), "n", true)
            end,
          },
          ["<C-space>"] = { "show", "hide" }, -- used by neocodeium
          ["<Tab>"] = { "select_and_accept" },
        },
        completion = { menu = { auto_show = true } },
        sources = function()
          local type = vim.fn.getcmdtype()
          if type == "/" or type == "?" then
            return { "buffer" }
          end
          if type == ":" or type == "@" then
            return { "cmdline" }
          end
          return {}
        end,
      },
      fuzzy = { sorts = { "exact", "score", "sort_text" } }, -- prioritize exact matches
      sources = {
        providers = {
          snippets = {
            should_show_items = function(ctx)
              return ctx.trigger.initial_kind ~= "trigger_character"
            end,
          },
          markdown = {
            name = "RenderMarkdown",
            module = "render-markdown.integ.blink",
            fallbacks = { "lsp" },
          },
          buffer = {
            opts = {
              -- get words from all active buffers for cmp list
              get_bufnrs = function()
                return vim.tbl_filter(function(bufnr)
                  return vim.bo[bufnr].buftype == ""
                end, vim.api.nvim_list_bufs())
              end,
            },
          },
          lsp = {
            enabled = function()
              local node = vim.treesitter.get_node()
              if node then
                local node_type = node:type()
                if vim.tbl_contains({ "comment", "line_comment", "block_comment" }, node_type) then
                  return false
                end
              end
              return true
            end,
          },
          path = { opts = { show_hidden_files_by_default = true } },
        },
      },
      completion = {
        list = {
          selection = {
            preselect = true,
            auto_insert = true,
          },
        },
        documentation = {
          window = {
            border = "rounded",
            winhighlight = "FloatBorder:FloatBorder",
          },
        },
      },
      signature = {
        enabled = true,
        trigger = {
          show_on_insert = false,
          show_on_insert_on_trigger_character = true,
        },
        window = {
          show_documentation = true,
          border = "rounded",
          winhighlight = "FloatBorder:FloatBorder",
        },
      },
      keymap = {
        ["<C-n>"] = {},
        ["<C-p>"] = {},
        ["<S-CR>"] = {},
        ["<CR>"] = {},
        ["<C-space>"] = { "show", "hide" },
        ["<C-j>"] = { "select_next", "fallback" },
        ["<C-k>"] = { "select_prev", "fallback" },
        ["<C-CR>"] = { "select_and_accept", "fallback" }, -- for accepting from blink
        ["<C-s>"] = { "show_signature", "hide_signature", "fallback" },
        ["<Tab>"] = {
          function(cmp)
            if cmp.is_visible() then
              return cmp.select_and_accept()
            elseif cmp.snippet_active() then
              return cmp.snippet_forward()
            end
          end,
          "fallback_to_mappings",
        },
        ["<S-Tab>"] = {
          function(cmp)
            if cmp.snippet_active() then
              return cmp.snippet_backward()
            end
          end,
          "fallback_to_mappings",
        },
      },
    },
  },
  { -- mini.pairs (auto quote/bracket/paren)
    "nvim-mini/mini.pairs",
    event = function()
      return { "InsertEnter", "CmdlineEnter" }
    end,
  },
  { -- mini.move (move text)
    "nvim-mini/mini.move",
    vscode = true,
    opts = {
      mappings = {
        -- visual mode mappings
        left = "<M-[>",
        right = "<M-]>",

        -- normal mode mappings
        line_left = "<M-[>",
        line_right = "<M-]>",
        line_down = "<C-N>",
        line_up = "<C-P>",
      },
      options = {
        reindent_linewise = false,
      },
    },
    keys = {
      {
        "<C-P>",
        mode = "n",
        desc = "Move line up",
      },
      {
        "<C-N>",
        mode = "n",
        desc = "Move line down",
      },
      {
        "<C-p>",
        function()
          if vim.fn.mode() == "v" then
            vim.cmd([[norm! V]])
          end
          require("mini.move").move_selection("up")
        end,
        remap = false,
        mode = { "x" },
        desc = "Move line up",
      },
      {
        "<C-n>",
        function()
          if vim.fn.mode() == "v" then
            vim.cmd([[norm! V]])
          end
          require("mini.move").move_selection("down")
        end,
        mode = { "x" },
        desc = "Move line down",
      },
      {
        "<M-]>",
        function()
          require("mini.move").move_line("right")
        end,
        mode = { "n", "i", "v" },
        desc = "Indent line",
      },
      {
        "<M-[>",
        function()
          require("mini.move").move_line("left")
        end,
        mode = { "n", "i", "v" },
        desc = "Un-indent line",
      },
    },
  },
  { -- mini.comment (commenting)
    "nvim-mini/mini.comment",
    event = function()
      return {}
    end,
    keys = {
      {
        "<C-/>",
        "gcc",
        mode = "n",
        remap = true,
        desc = "Toggle Comment Line",
      },
      {
        "<C-/>",
        "gcgv",
        mode = "v",
        remap = true,
        desc = "Toggle Comment Line",
      },
      {
        "gcA",
        function()
          local line = vim.api.nvim_get_current_line()
          local cs = require("mini.comment").get_commentstring({ vim.fn.line("."), math.max(#line, 1) })
          local pre, suf = cs:match("^(.-)%s*%%s%s*(.-)$")
          if not pre then
            return ""
          end
          local space = line:match("%S$") and " " or ""
          -- for comments with an end marker, put the cursor before it
          local close = suf ~= "" and " " .. suf .. vim.keycode("<Left>"):rep(vim.fn.strchars(suf) + 1) or ""
          return "A" .. space .. pre .. " " .. close
        end,
        expr = true,
        replace_keycodes = false,
        desc = "Add Comment at End of Line",
      },
      {
        "<C-/>",
        function()
          local api = vim.api
          local cursor = api.nvim_win_get_cursor(0)
          local row, col = cursor[1], cursor[2]
          local line = api.nvim_get_current_line()

          -- get commentstring components
          local cs = require("mini.comment").get_commentstring({ row, col + 1 })
          if cs == "" or not cs:find("%%s") then
            return
          end

          local prefix, suffix = cs:match("^(.-)%%s(.-)$")
          local trim_pre = prefix:gsub("%s+$", "") -- prefix without trailing space
          local trim_suf = suffix:gsub("^%s+", "") -- suffix without leading space

          -- capture leading whitespace and everything else
          local indent, content = line:match("^(%s*)(.*)")

          -- handle line that is either empty OR only contains the comment markers
          -- we use vim.pesc to treat markers as literal strings in the regex
          local pattern = "^" .. vim.pesc(prefix) .. vim.pesc(suffix) .. "$"
          local pattern_trimmed = "^" .. vim.pesc(trim_pre) .. vim.pesc(trim_suf) .. "$"

          if content == "" or content:match(pattern) or content:match(pattern_trimmed) then
            if content == "" then
              -- case: empty line -> add comment, keep indent
              api.nvim_set_current_line(indent .. prefix .. suffix)
              api.nvim_win_set_cursor(0, { row, #indent + #prefix })
            else
              -- case: only comment markers exist -> remove markers, keep indent
              api.nvim_set_current_line(indent)
              api.nvim_win_set_cursor(0, { row, #indent })
            end
            return
          end

          -- standard toggle logic for lines with actual content
          local is_commented = content:sub(1, #trim_pre) == trim_pre
          local offset = 0
          if is_commented then
            local space_match = content:match("^" .. vim.pesc(trim_pre) .. "(%s?)") or ""
            offset = -(#trim_pre + #space_match)
          else
            local padding = prefix:find("%s$") and 1 or 0
            offset = #trim_pre + padding
          end

          require("mini.comment").toggle_lines(row, row, { ref_position = { row, col + 1 } })
          api.nvim_win_set_cursor(0, { row, math.max(0, col + offset) })
        end,
        mode = "i",
        desc = "Toggle Comment Line",
      },
    },
  },
  { -- ts-autotag (auto close html tags)
    "windwp/nvim-ts-autotag",
    event = function()
      return {}
    end,
    optional = true,
    ft = {
      "astro",
      "typescriptreact",
      "dot",
      "glimmer",
      "handlebars",
      "html",
      "javascript",
      "jsx",
      "liquid",
      "vento",
      "markdown",
      "php",
      "rescript",
      "svelte",
      "tsx",
      "twig",
      "typescript",
      "vue",
      "xml",
    },
  },
  {
    "nvim-mini/mini.ai",
    event = "LazyFile",
    keys = {
      -- markdown cell actions (scuffed)
      { "cic", "ci|", desc = "Change inside cell", mode = "n", remap = true },
      { "cac", "ca|", desc = "Change around cell", mode = "n", remap = true },
      { "yic", "yi|", desc = "Yank inside cell", mode = "n", remap = true },
      { "dic", "di|", desc = "Delete inside cell", mode = "n", remap = true },
    },
  },
  { -- ts-node-action (fancy treesitter things)
    "ckolkey/ts-node-action",
    vscode = true,
    keys = {
      {
        "m",
        function()
          local save_cursor = vim.fn.getpos(".")
          pcall(function()
            require("ts-node-action").node_action()
          end)
          vim.fn.setpos(".", save_cursor)
        end,
        { desc = "Node Action" },
      },
    },
  },

  -- MARKDOWN SUPPORT --
  { -- markdown-plus.nvim (better editing)
    "n-crespo/markdown-plus.nvim",
    ft = { "markdown", "text", "txt" },
    opts = {
      filetypes = { "markdown", "text", "txt" },
      keymaps = { enabled = false }, -- don't initialize default keymaps
    },
    keys = {
      -- stylua: ignore start
      { "O", function() require("markdown-plus").list.handle_normal_O() end, buffer = true, ft = "markdown", mode = "n" },
      { "o", function() require("markdown-plus").list.handle_normal_o() end, buffer = true, ft = "markdown", mode = "n" },
      { "<CR>", function() require("markdown-plus").list.handle_enter() end, buffer = true, ft = "markdown", mode = "i" },
      { "<BS>", function() require("markdown-plus").list.handle_backspace() end, buffer = true, ft = "markdown", mode = "i" },
      { "<M-]>", function() require("markdown-plus").list.handle_tab() end, buffer = true, ft = "markdown", mode = "i", desc = "(markdown) Indent" },
      { "<M-[>", function() require("markdown-plus").list.handle_shift_tab() end, buffer = true, ft = "markdown", mode = "i", desc = "(markdown) Un-Indent" },
      { "<C-c>", function() require("markdown-plus").list.toggle_checkbox_insert() end, buffer = true, ft = "markdown", desc = "Toggle Checkbox" },
      { "<C-i>", function() require("markdown-plus").format.toggle_format("italic") end, buffer = true, ft = "markdown", mode = { "v" }, desc = "(markdown) Toggle Italicize" },
      { "<C-b>", function() require("markdown-plus").format.toggle_format("bold") end, buffer = true, ft = "markdown", mode = "v", desc = "(markdown) Toggle Bold"  },
      { "<C-x>", function() require("markdown-plus").format.toggle_format("strikethrough") end, buffer = true, ft = "markdown", mode = "v", desc = "(markdown) Toggle Strikethrough"  },
      { "<C-b>", function() require("markdown-plus").format.toggle_format_word("bold") end, buffer = true, ft = "markdown", mode = "n", desc = "(markdown) Toggle Bold" },
      { "<C-x>", function() require("markdown-plus").format.toggle_format_word("strikethrough") end, buffer = true, ft = "markdown", mode = "n", desc = "(markdown) Toggle Strikethrough" },
      { "<C-\\>", function() require("markdown-plus").format.clear_formatting_word() end, buffer = true, ft = "markdown", mode = "n", desc = "Clear Formatting"},
      { "<C-\\>", function() require("markdown-plus").format.clear_formatting() end, buffer = true, ft = "markdown", mode = "v", desc = "Clear Formatting" },
      {
        "<S-Tab>",
        function()
          -- this can replace blink's mapping, so handle snippets here too
          local cmp = require("blink.cmp")
          if cmp.snippet_active({ direction = -1 }) then
            cmp.snippet_backward()
            return ""
          elseif require("markdown-plus").in_list_context("indent") then
            return "<Plug>(MarkdownPlusListOutdent)"
          end
          return "<S-Tab>"
        end,
        expr = true,
        remap = true, -- needed for <Plug> to expand
        buffer = true,
        ft = "markdown",
        mode = "i",
        desc = "(markdown) Un-Indent",
      },
      {
        "<Tab>",
        function()
          -- blink only applies its <Tab> once per buffer; if FileType re-fires afterwards, this
          -- mapping replaces blink's completely, so i have to handle completion/snippets here too
          local cmp = require("blink.cmp")
          if cmp.is_visible() then
            cmp.select_and_accept()
            return ""
          elseif cmp.snippet_active({ direction = 1 }) then
            cmp.snippet_forward()
            return ""
          elseif require("markdown-plus").in_list_context("indent") then -- false inside code fences
            return "<Plug>(MarkdownPlusListIndent)"
          end
          -- rhs starting with the lhs isn't remapped, so this is a literal tab despite remap = true
          return "<Tab>"
        end,
        expr = true,
        remap = true, -- needed for <Plug> to expand
        buffer = true,
        ft = "markdown",
        mode = "i",
        desc = "(markdown) Indent"
      },
      -- { "<C-S-U>", function() require("markdown-plus").format.toggle_format("underline") end, buffer = true, ft = "markdown", mode = { "n", "v" } },
      -- { "<C-S-U>", function() require("markdown-plus").format.toggle_format("underline") end, buffer = true, ft = "markdown", mode = { "n", "v" } },
      -- stylua: ignore end
    },
  },
  { -- render-markdown.nvim (editor preview)
    "MeanderingProgrammer/render-markdown.nvim",
    dependencies = { "nvim-treesitter/nvim-treesitter", "nvim-mini/mini.icons" }, -- if you use standalone mini plugins
    ft = { "markdown", "norg", "rmd", "org", "codecompanion" },
    opts = {
      render_modes = { "n", "c", "i", "\x16", "t", "no", "V", "nov", "noV", "vs", "v" },
      on = {
        -- stylua: ignore start
        render = function() vim.wo.conceallevel = 3 end,
        clear = function() vim.wo.conceallevel = 0 end,
        -- stylua: ignore end
      },
      file_types = { "markdown", "norg", "rmd", "org", "codecompanion" },
      latex = { enabled = false },
      code = {
        width = "block",
        position = "right",
        border = "thick",
        right_pad = 1,
        left_pad = 1,
      },
      heading = {
        setext = false,
        sign = false,
        width = "block",
        left_pad = 1,
        right_pad = 1,
        icons = {},
      },
      bullet = {
        icons = { "⦁", "⚬", "⬥", "⬦" }, -- between default ● ○ ◆ ◇ and • ◦ ▪ ▫
      },
      checkbox = {
        checked = { icon = "", highlight = "Comment", scope_highlight = "BlinkCmpItemAbbrDeprecated" },
        unchecked = { icon = "", highlight = "Todo" },
        custom = {
          todo = { raw = "[-]", rendered = "", highlight = "RenderMarkdownTodo", scope_highlight = "DiagnosticWarn" },
        },
      },
      pipe_table = {
        enabled = true,
        border_virtual = true,
      },
      completions = {
        lsp = { enabled = true },
        blink = { enabled = true },
      },
    },
    config = function(_, opts)
      require("render-markdown").setup(opts)
      Snacks.toggle({
        name = "Render Markdown",
        get = require("render-markdown").get,
        set = require("render-markdown").set,
        ft = "markdown",
      }):map("<leader>um")
    end,
  },

  {
    "sammaji/markdown-preview.nvim",
    ft = "markdown",
    init = function()
      vim.cmd([[
  function OpenMarkdownPreview (url)
    " NOTE: this depends on having chrome.exe in your path
    execute "silent ! chrome.exe --new-window " . a:url
  endfunction
  let g:mkdp_browserfunc = 'OpenMarkdownPreview'
      ]])
    end,
    opts = {
      auto_close = false,
    },
    keys = {
      {
        "<leader>cp",
        ft = "markdown",
        "<cmd>MarkdownPreviewToggle<cr>",
        desc = "Markdown Preview",
      },
    },
  },
  { -- vimtex (latex)
    "lervag/vimtex",
    optional = true,
    init = function()
      vim.g.vimtex_quickfix_open_on_warning = 0 -- only open qflist on errors, not warnings
      vim.g.vimtex_view_automatic = 0 -- don't open the pdf viewer after the first compile
      vim.g.vimtex_mappings_enabled = 0 -- no default mappings, only the ones below
      vim.g.vimtex_imaps_enabled = 0 -- no insert mode `-prefixed shortcuts
    end,
    keys = {
      { "<localLeader>l", false, ft = "tex" }, -- empty +vimtex group from the lazyvim extra
      {
        "<leader>cp",
        function() -- single compile, then open the viewer once it succeeds
          if vim.fn.eval("b:vimtex.compiler.is_running()") == 1 then
            return vim.cmd("VimtexView") -- continuous compile (R) already keeps the pdf fresh
          end
          local group = vim.api.nvim_create_augroup("vimtex_compile_then_view", { clear = true })
          vim.api.nvim_create_autocmd("User", {
            group = group,
            pattern = "VimtexEventCompileSuccess",
            once = true,
            callback = function()
              vim.api.nvim_del_augroup_by_id(group)
              vim.cmd("VimtexView")
            end,
          })
          vim.api.nvim_create_autocmd("User", {
            group = group,
            pattern = "VimtexEventCompileFailed",
            once = true,
            callback = function()
              vim.api.nvim_del_augroup_by_id(group)
            end,
          })
          vim.cmd("VimtexCompileSS")
        end,
        ft = "tex",
        desc = "LaTeX Compile + Preview",
      },
      { "R", "<cmd>VimtexCompile<cr>", ft = "tex", desc = "Toggle continuous compile" },
      { "]]", "<plug>(vimtex-]])", ft = "tex", mode = { "n", "x", "o" }, remap = true, desc = "Next section" },
      { "[[", "<plug>(vimtex-[[)", ft = "tex", mode = { "n", "x", "o" }, remap = true, desc = "Prev section" },
    },
  },

  -- AI --
  { -- codecompanion.nvim (kinda meh)
    "olimorris/codecompanion.nvim",
    dependencies = { "saghen/blink.cmp" },
    cmd = "CodeCompanion", -- allow the abbreviation :cc to load the plugin
    cond = false,
    opts = {
      display = {
        chat = {
          intro_message = "  What can I help with? (Press ? for options)",
          show_references = true,
          show_header_separator = false,
          show_settings = true,
          window = {
            width = 0.4,
            opts = {
              relativenumber = false,
              number = false,
              statuscolumn = "  ",
            },
          },
        },
      },

      strategies = {
        chat = {
          adapter = "copilot",
          tools = {
            opts = {
              auto_submit_errors = true,
              auto_submit_success = true,
            },
          },
          slash_commands = {
            ["buffer"] = {
              keymaps = {
                modes = {
                  i = "<C-b>",
                  n = { "<C-b>" },
                },
              },
            },
            ["file"] = {
              keymaps = {
                modes = {
                  i = "<C-f>",
                  n = { "<C-f>" },
                },
              },
            },
          },
        },
        inline = { adapter = "copilot" },
        cmd = { adapter = "copilot" },
      },
    },
    config = function(_, opts)
      require("codecompanion").setup(opts)

      -- vim.cmd([[cab cc CodeCompanion]]) -- works in visual mode too!
      -- vim.cmd([[cab cmd CodeCompanionCmd]])

      -- https://github.com/olimorris/codecompanion.nvim/discussions/813#discussioncomment-13081665
      local spinner = { "⠋", "⠙", "⠹", "⠸", "⠼", "⠴", "⠦", "⠧", "⠇", "⠏" }
      local group = vim.api.nvim_create_augroup("CodeCompanionFidgetHooks", { clear = true })
      vim.api.nvim_create_autocmd({ "User" }, {
        pattern = "CodeCompanion*",
        group = group,
        callback = function(request)
          if
            request.match == "CodeCompanionChatSubmitted"
            or request.match == "CodeCompanionContextChanged"
            or request.match == "CodeCompanionChatCreated"
            or request.match == "CodeCompanionChatOpened"
            or request.match == "CodeCompanionChatModel"
            or request.match == "CodeCompanionChatAdapter"
            or request.match == "CodeCompanionChatClosed"
            or request.match == "CodeCompanionChatHidden"
          then
            return
          end
          local msg
          msg = "[CodeCompanion] " .. request.match:gsub("CodeCompanion", "")
          vim.notify(msg, "info", {
            timeout = 1000,
            keep = function()
              return not vim
                .iter({ "Finished", "Opened", "Hidden", "Closed", "Cleared", "Created" })
                :fold(false, function(acc, cond)
                  return acc or vim.endswith(request.match, cond)
                end)
            end,
            id = "code_companion_status",
            title = "Code Companion Status",
            opts = function(notif)
              notif.icon = ""
              if vim.endswith(request.match, "Started") then
                ---@diagnostic disable-next-line: undefined-field
                notif.icon = spinner[math.floor(vim.uv.hrtime() / (1e6 * 80)) % #spinner + 1]
              elseif vim.endswith(request.match, "Finished") then
                notif.icon = " "
              end
            end,
          })
        end,
      })
      vim.api.nvim_create_autocmd({ "User" }, {
        pattern = "CodeCompanionInlineFinished",
        group = group,
        callback = function(request)
          vim.lsp.buf.format({ bufnr = request.buf })
        end,
      })
    end,
    keys = {
      {
        "<leader>k",
        ":CodeCompanion<cr>",
        desc = "Prompt AI",
        mode = { "n", "x" },
      },
      {
        "<leader>a",
        function()
          require("codecompanion").chat()
        end,
        desc = "AI Chat",
        mode = "n",
      },
      {
        "<leader>a",
        function()
          require("codecompanion").chat()
          vim.cmd([[normal! o]])
          vim.cmd([[normal! o]])
        end,
        desc = "Add to New AI Chat",
        mode = "v",
      },
      {
        "<C-l>",
        function()
          ---@diagnostic disable-next-line: missing-parameter
          require("codecompanion").add()
        end,
        mode = "v",
        desc = "Add to Existing AI Chat",
      },
    },
  },

  --  DISABLED PLUGINS --
  { -- search and replace i don't use
    "MagicDuck/grug-far.nvim",
    cond = false,
  },
  { -- tree style file explorer (ew)
    "nvim-neo-tree/neo-tree.nvim", -- mini files better
    cond = false,
  },
  { -- unused colorscheme
    "folke/tokyonight.nvim",
    cond = false,
  },
  { -- unused colorscheme
    "catppuccin",
    cond = false,
  },

  -- oxfmt
  {
    "mason-org/mason.nvim",
    opts = { ensure_installed = { "oxfmt" } },
  },
  {
    "neovim/nvim-lspconfig",
    opts = {
      servers = {
        ---@type lspconfig.settings.oxlint
        oxlint = {
          settings = {
            fixKind = "all",
          },
        },
        --- disable the oxfmt lsp server since we use conform for formatting
        oxfmt = { enabled = false },
      },
    },
  },

  -- conform
  {
    "stevearc/conform.nvim",
    optional = true,
    opts = function(_, opts)
      opts.formatters_by_ft = opts.formatters_by_ft or {}
      for _, ft in ipairs(supported) do
        opts.formatters_by_ft[ft] = opts.formatters_by_ft[ft] or {}
        table.insert(opts.formatters_by_ft[ft], "oxfmt")
      end
    end,
  },

  {
    "b0o/incline.nvim",
    enabled = true,
    event = "LazyFile",
    dependencies = {
      { "nvim-mini/mini.icons" },
      {
        "folke/snacks.nvim",
        opts = {
          zen = {
            on_close = function()
              require("incline").enable()
            end,
            on_open = function()
              require("incline").disable()
            end,
          },
        },
      },
    },
    opts = {
      debounce_threshold = { falling = 20, rising = 0 },
      window = {
        zindex = 30,
        options = { buftype = "nofile", wrap = false, buflisted = false },
        margin = { horizontal = 0, vertical = 1 },
        overlap = { tabline = false, winbar = false },
        width = "fit",
        winhighlight = { Normal = "Visual" },
      },
      hide = {
        cursorline = "focused_win",
        only_win = false,
      },
      render = function(props)
        local filename = vim.fn.fnamemodify(vim.api.nvim_buf_get_name(props.buf), ":t")
        if filename == "" then
          filename = "[No Name]"
        end

        local ft_icon, ft_color = require("mini.icons").get("file", filename)
        local modified = vim.bo[props.buf].modified
        return {
          ft_icon and { (ft_icon or "") .. " ", group = ft_color, guibg = "none" } or "",
          { filename, gui = modified and "bold" or "none" },
          { modified and " " or "" },
        }
      end,
    },
  },
  {
    "stevearc/aerial.nvim",
    optional = true,
    event = false,
    keys = {
      { "<leader>cs", false },
      {
        "<leader>ss",
        function()
          require("aerial").snacks_picker()
        end,
        desc = "Search Symbols (Treesitter)",
      },
    },
  },
}
