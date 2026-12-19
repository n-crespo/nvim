![image](./images/image.png)

My Neovim configuration based on the [LazyVim](https://www.lazyvim.org)
distribution, with custom features to extend or remove functionality.

> [!IMPORTANT]
> See the `min` branch for a more lightweight, plugin-less config with similar
> functionality implemented natively.

## Cool Things

> [!NOTE]
> See all plugin configurations in [`lua/plugins/all.lua`](./lua/plugins/all.lua).

- zoxide integration with snacks.picker
- sensible markdown functionality
- macro, my custom (borrowed/extended) [color scheme](./colors/macro.lua)
- some [keymaps](./lua/config/keymaps.lua)
  - `<C-S-C>`: show word/char count
  - `<CR>`: to follow all kinds of links
  - `B`, `E`: wrap-friendly version of `0` and `$`
- these [auto commands](./lua/config/autocmds.lua)
  - pluginless autosave
  - trim trailing whitespace on save
  - smarter cursorline (in active window only)

## Install

```bash
cargo install bob-nvim
bob install nightly
bob use nightly
```

### Dependencies

- `neovim` (>= 0.11 preferred)
- `ripgrep`/`rg`
- `fd`
- `lazygit`
- `node`/`npm` (for some language servers)
- `wslu` (if using WSL)
- `xsel` (if using WSL)
- `clang`
- `gcc`
- `python`
- `go`

## Usage

Clone the repository and install the plugins:

```bash
# will not override current config
git clone git@github.com:n-crespo/nvim-config ~/.config/n-crespo/nvim-config
#                                              ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
#                    change this path to ~/.config/nvim to override current config
NVIM_APPNAME=n-crespo/nvim-config/ nvim --headless +"Lazy! sync" +qa
```

Open Neovim (if using custom install path):

```bash
NVIM_APPNAME=n-crespo/nvim-config/ nvim
```

## Recommended External Tools

These are not installed by default but are configured to work properly if installed.

- `oxfmt`: replacement to prettier (Mason)
- `doctoc`: auto generate markdown tables of contents (Mason)
  - use command: `!doctoc % --notitle` or just `doctoc .`
- `marksman`: LSP completion/symbols for markdown (Mason)
- `typos-lsp`: LSP for catching/fixing typos. Also available as linter (no auto fix) (Mason)
- `tombi`: TOML support (use instead of TOML LazyExtra, which uses unmaintained `taplo`)

## Per-Machine LazyExtras

Base extras are imported in [`lua/config/lazy.lua`](./lua/config/lazy.lua). Enable others
per machine with `:LazyExtras`, which saves them to `lazyvim.json` (ignored by git).
