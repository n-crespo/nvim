-- put git's own dir first so vim.system({ "git", ... }) (gitsigns, etc.) resolves
-- git after checking one dir instead of ~50; saves ~5ms of main-thread time per call
local gitdir = vim.fn.expand("~/scoop/apps/git/current/cmd")
if vim.uv.fs_stat(gitdir .. "/git.exe") then
  vim.env.PATH = gitdir .. ";" .. vim.env.PATH
end

require("config.lazy")
