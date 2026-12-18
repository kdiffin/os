-- Stock, zero-plugin Neovim configuration for Void Linux.

-- Enable Lua bytecode loader cache first for fastest startup.
if vim.loader then
  vim.loader.enable()
end

-- Disable unused language providers.
vim.g.loaded_node_provider = 0
vim.g.loaded_perl_provider = 0
vim.g.loaded_python3_provider = 0
vim.g.loaded_ruby_provider = 0

-- Disable unused built-in plugins (keep netrw for <leader>e).
local disabled_plugins = {
  "gzip",
  "tar",
  "tarPlugin",
  "zip",
  "zipPlugin",
  "nvim_zip_plugin",
  "getscript",
  "getscriptPlugin",
  "vimball",
  "vimballPlugin",
  "2html_plugin",
  "logiPat",
  "rrhelper",
  "tutor_mode_plugin",
  "spellfile_plugin",
  "matchit",
  "remote_plugins",
  "fzf",
}
for _, plugin in ipairs(disabled_plugins) do
  vim.g["loaded_" .. plugin] = 1
end

-- Replace stock synchronous matchparen (which runs twice per scroll on
-- CursorMoved + WinScrolled) with a debounced wrapper around nvim.matchparen.
vim.g.loaded_matchparen = 1
vim.g.matchparen_timeout = 5
vim.g.matchparen_insert_timeout = 5
vim.g.matchparen_disable_cursor_hl = 0

vim.g.mapleader = " "
vim.g.maplocalleader = " "

-- Ensure local colors/ and lua/ load even when invoked with `nvim -u <path>/init.lua`.
local config_dir = vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":p:h")
if not vim.o.rtp:find(config_dir, 1, true) then
  vim.opt.rtp:prepend(config_dir)
end

-- Options
local opt = vim.opt
opt.termguicolors = true
opt.number = true
opt.relativenumber = true
opt.signcolumn = "yes"
opt.cursorline = false
opt.scrolloff = 4
opt.sidescrolloff = 8
opt.smoothscroll = true
opt.wrap = false
opt.linebreak = true
opt.splitkeep = "screen"
opt.synmaxcol = 240
opt.redrawtime = 1500
opt.ttimeoutlen = 10
opt.timeoutlen = 300
opt.updatetime = 200
opt.ignorecase = true
opt.smartcase = true
opt.incsearch = true
opt.hlsearch = true
opt.splitright = true
opt.splitbelow = true
opt.undofile = true
opt.swapfile = false
opt.clipboard = ""
opt.expandtab = true
opt.shiftwidth = 4
opt.tabstop = 4
opt.smartindent = true
opt.grepprg = "rg --vimgrep --smart-case"
opt.grepformat = "%f:%l:%c:%m"
opt.path:append("**")
opt.wildmenu = true
opt.wildignore:append({ "*/.git/*", "*/node_modules/*" })
opt.laststatus = 2
opt.showmode = true
opt.showcmd = false
opt.fillchars = { eob = " " }

-- Pure native C statusline (zero Lua or Vimscript evaluation per cursor move)
opt.statusline = "%#StatusLine# %f %m%r%=%#StatusLineDim#%y %#StatusLine# %l:%c %#StatusLineDim# %p%% "

-- Netrw
vim.g.netrw_banner = 0
vim.g.netrw_liststyle = 0
vim.g.netrw_winsize = 25

-- Colorscheme (reads ~/.config/theme/current, defaults to dark)
local function read_theme()
  local home = vim.env.HOME or ""
  local config_root = vim.env.XDG_CONFIG_HOME or (home .. "/.config")
  local f = io.open(config_root .. "/theme/current", "r")
  if f then
    local line = f:read("*l")
    f:close()
    if line and line:match("^%s*light%s*$") then
      return "light"
    end
  end
  return "dark"
end

vim.cmd.colorscheme(read_theme() == "light" and "void-light" or "void")

-- Explicit clipboard provider (wl-copy/wl-paste on Wayland, xclip on X11)
-- opt.clipboard stays "" so dd/x/c/p remain pure in-memory with zero lag.
if vim.env.WAYLAND_DISPLAY and vim.env.WAYLAND_DISPLAY ~= "" then
  if vim.fn.executable("wl-copy") == 1 and vim.fn.executable("wl-paste") == 1 then
    vim.g.clipboard = {
      name = "wl-clipboard",
      copy = {
        ["+"] = { "wl-copy", "--type", "text/plain" },
        ["*"] = { "wl-copy", "--primary", "--type", "text/plain" },
      },
      paste = {
        ["+"] = { "wl-paste", "--no-newline" },
        ["*"] = { "wl-paste", "--no-newline", "--primary" },
      },
      cache_enabled = 0,
    }
  end
elseif vim.env.DISPLAY and vim.env.DISPLAY ~= "" then
  if vim.fn.executable("xclip") == 1 then
    vim.g.clipboard = {
      name = "xclip",
      copy = {
        ["+"] = { "xclip", "-quiet", "-i", "-selection", "clipboard" },
        ["*"] = { "xclip", "-quiet", "-i", "-selection", "primary" },
      },
      paste = {
        ["+"] = { "xclip", "-o", "-selection", "clipboard" },
        ["*"] = { "xclip", "-o", "-selection", "primary" },
      },
      cache_enabled = 0,
    }
  end
end

-- Non-blocking Wayland/X11 clipboard sync on yank only (keeps dd/x/c/p pure in-memory)
local clip_cmd = nil -- false when unavailable, command table when resolved
local clip_timer = nil
local clip_job = nil

local function resolve_clip_cmd()
  if clip_cmd ~= nil then
    return clip_cmd or nil
  end
  if vim.env.WAYLAND_DISPLAY and vim.env.WAYLAND_DISPLAY ~= "" and vim.fn.executable("wl-copy") == 1 then
    clip_cmd = { "wl-copy", "--type", "text/plain" }
  elseif vim.env.DISPLAY and vim.env.DISPLAY ~= "" and vim.fn.executable("xclip") == 1 then
    clip_cmd = { "xclip", "-quiet", "-i", "-selection", "clipboard" }
  else
    clip_cmd = false
  end
  return clip_cmd or nil
end

local function copy_to_clipboard_async(text)
  local cmd = resolve_clip_cmd()
  if not cmd then
    return
  end
  if not clip_timer then
    clip_timer = vim.uv.new_timer()
    if clip_timer then
      clip_timer:unref()
    end
  end
  if not clip_timer then
    return
  end
  clip_timer:stop()
  clip_timer:start(15, 0, vim.schedule_wrap(function()
    if clip_job and clip_job > 0 then
      pcall(vim.fn.jobstop, clip_job)
    end
    local j = vim.fn.jobstart(cmd, {
      detach = true,
      cwd = "/",
    })
    if j > 0 then
      vim.fn.chansend(j, text)
      vim.fn.chanclose(j, "stdin")
      vim.fn.chanclose(j, "stdout")
      clip_job = j
    end
  end))
end

-- Autocmds
local augroup = vim.api.nvim_create_augroup("void_config", { clear = true })

-- Debounced built-in matchparen (zero work during sustained 40 Hz scrolling)
do
  local mp = require("nvim.matchparen")
  local mp_group = vim.api.nvim_create_augroup("matchparen", { clear = true })
  local mp_timer = vim.uv.new_timer()
  local mp_enabled = true

  if mp_timer then
    mp_timer:unref()
  end

  local function clear_match()
    if vim.w.paren_hl_on == 1 then
      mp.remove_matches()
    end
  end

  local run_match = vim.schedule_wrap(function()
    if mp_enabled then
      pcall(mp.highlight_matching_pair)
    end
  end)

  local function schedule_match()
    clear_match()
    if mp_enabled and mp_timer then
      mp_timer:stop()
      mp_timer:start(45, 0, run_match)
    end
  end

  local function setup_matchparen_autocmds()
    vim.api.nvim_clear_autocmds({ group = mp_group })
    vim.api.nvim_create_autocmd(
      { "CursorMoved", "CursorMovedI", "WinScrolled", "TextChanged", "TextChangedI" },
      { group = mp_group, callback = schedule_match }
    )
    vim.api.nvim_create_autocmd({ "BufWinEnter", "WinEnter" }, {
      group = mp_group,
      callback = schedule_match,
    })
    vim.api.nvim_create_autocmd({ "WinLeave", "BufLeave", "TextChangedP" }, {
      group = mp_group,
      callback = function()
        if mp_timer then
          mp_timer:stop()
        end
        clear_match()
      end,
    })
  end

  setup_matchparen_autocmds()

  vim.api.nvim_create_user_command("NoMatchParen", function()
    mp_enabled = false
    if mp_timer then
      mp_timer:stop()
    end
    vim.api.nvim_clear_autocmds({ group = mp_group })
    for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
      mp.remove_matches(win)
    end
  end, { force = true })

  vim.api.nvim_create_user_command("DoMatchParen", function()
    mp_enabled = true
    setup_matchparen_autocmds()
    schedule_match()
  end, { force = true })
end

vim.api.nvim_create_autocmd({ "BufRead", "BufNewFile" }, {
  group = augroup,
  pattern = { "*.gohtml", "*.tmpl" },
  callback = function()
    vim.bo.filetype = "html"
  end,
})

vim.api.nvim_create_autocmd("FileType", {
  group = augroup,
  pattern = { "text", "plaintex", "typst", "gitcommit", "markdown" },
  callback = function()
    vim.opt_local.wrap = true
  end,
})

vim.api.nvim_create_autocmd("QuickFixCmdPost", {
  group = augroup,
  pattern = "[^l]*",
  command = "cwindow",
})

vim.api.nvim_create_autocmd("TextYankPost", {
  group = augroup,
  callback = function()
    vim.hl.hl_op({ timeout = 150 })
    local ev = vim.v.event
    if ev.operator == "y" and ev.regname == "" then
      local text = table.concat(ev.regcontents, "\n")
      if ev.regtype == "V" then
        text = text .. "\n"
      end
      copy_to_clipboard_async(text)
    end
  end,
})

-- Lazy-load native 0.13 LSP only for supported filetypes
vim.api.nvim_create_autocmd("FileType", {
  group = augroup,
  pattern = {
    "go",
    "gomod",
    "gowork",
    "gotmpl",
    "c",
    "cpp",
    "objc",
    "objcpp",
    "python",
    "yaml",
    "yaml.docker-compose",
    "markdown",
    "sh",
    "bash",
    "lua",
  },
  callback = function(args)
    require("lsp").ensure_ft(args.match)
  end,
})

-- Keymaps
local map = vim.keymap.set

-- Better up/down on wrapped lines (LazyVim behavior)
map({ "n", "x" }, "j", "v:count == 0 ? 'gj' : 'j'", { desc = "Down", expr = true, silent = true })
map({ "n", "x" }, "<Down>", "v:count == 0 ? 'gj' : 'j'", { desc = "Down", expr = true, silent = true })
map({ "n", "x" }, "k", "v:count == 0 ? 'gk' : 'k'", { desc = "Up", expr = true, silent = true })
map({ "n", "x" }, "<Up>", "v:count == 0 ? 'gk' : 'k'", { desc = "Up", expr = true, silent = true })

-- Window navigation
map("n", "<C-h>", "<C-w>h", { desc = "Move to left window" })
map("n", "<C-j>", "<C-w>j", { desc = "Move to lower window" })
map("n", "<C-k>", "<C-w>k", { desc = "Move to upper window" })
map("n", "<C-l>", "<C-w>l", { desc = "Move to right window" })

-- Explicit system clipboard yank and paste
map({ "n", "v" }, "<leader>y", '"+y', { desc = "Yank to system clipboard" })
map("n", "<leader>Y", '"+Y', { desc = "Yank line to system clipboard" })
map({ "n", "v" }, "<leader>p", '"+p', { desc = "Paste from system clipboard" })
map({ "n", "v" }, "<leader>P", '"+P', { desc = "Paste before from system clipboard" })

-- Toggle netrw
map("n", "<leader>e", function()
  if vim.bo.filetype == "netrw" then
    if not pcall(vim.cmd, "Rexplore") then
      pcall(vim.cmd, "b#")
    end
  else
    vim.cmd("Explore")
  end
end, { desc = "Toggle file explorer" })

-- Save, quit, clear search highlight
map("n", "<leader>w", "<cmd>write<CR>", { desc = "Save buffer" })
map({ "n", "i", "v" }, "<C-s>", "<cmd>write<CR>", { desc = "Save buffer" })
map("n", "<leader>q", "<cmd>quit<CR>", { desc = "Quit window" })
map("n", "<Esc>", "<cmd>nohlsearch<CR>", { desc = "Clear search highlight" })

-- Find & grep
map("n", "<leader>f", ":find ", { desc = "Find file" })
map("n", "<leader>g", ":grep ", { desc = "Grep with ripgrep" })

-- Move selected lines in visual mode
map("v", "J", ":m '>+1<CR>gv=gv", { silent = true, desc = "Move selection down" })
map("v", "K", ":m '<-2<CR>gv=gv", { silent = true, desc = "Move selection up" })

-- Keep cursor centered on search and half-page jumps
map("n", "n", "nzzzv", { desc = "Next search result centered" })
map("n", "N", "Nzzzv", { desc = "Previous search result centered" })
map("n", "<C-d>", "<C-d>zz", { desc = "Half-page down centered" })
map("n", "<C-u>", "<C-u>zz", { desc = "Half-page up centered" })

-- Buffer navigation
map("n", "<leader>bn", "<cmd>bnext<CR>", { desc = "Next buffer" })
map("n", "<leader>bp", "<cmd>bprevious<CR>", { desc = "Previous buffer" })
map("n", "<leader>bd", "<cmd>bdelete<CR>", { desc = "Delete buffer" })

-- Floating UI helpers (Void sharp borders)
local function open_float(buf, opts)
  opts = opts or {}
  local width = math.max(40, math.floor(vim.o.columns * (opts.width or 0.85)))
  local height = math.max(12, math.floor((vim.o.lines - vim.o.cmdheight) * (opts.height or 0.75)))
  local row = math.max(0, math.floor((vim.o.lines - vim.o.cmdheight - height) / 2))
  local col = math.max(0, math.floor((vim.o.columns - width) / 2))

  local win = vim.api.nvim_open_win(buf, true, {
    relative = "editor",
    width = width,
    height = height,
    row = row,
    col = col,
    style = "minimal",
    border = "single",
    title = opts.title and (" " .. opts.title .. " ") or nil,
    title_pos = opts.title and "left" or nil,
  })
  vim.wo[win].winhighlight = "Normal:VoidFloatNormal,FloatBorder:VoidFloatBorder,FloatTitle:VoidFloatTitle"
  return win
end

local function get_fzf_theme()
  if vim.o.background == "light" then
    return table.concat({
      "--layout=reverse",
      "--border=none",
      "--color=bg:#efefea,bg+:#d4d4cc,fg:#1a1a1a,fg+:#000000,hl:#2b6b47,hl+:#000000,info:#6e6e68,prompt:#000000,pointer:#000000,marker:#2b6b47,spinner:#2b6b47,border:#9a9a94,gutter:#efefea",
    }, " ")
  end
  return table.concat({
    "--layout=reverse",
    "--border=none",
    "--color=bg:#242424,bg+:#3a3a3a,fg:#e6e6e6,fg+:#ffffff,hl:#78a88c,hl+:#ffffff,info:#8a8a8a,prompt:#ffffff,pointer:#ffffff,marker:#78a88c,spinner:#78a88c,border:#4a4a4a,gutter:#242424",
  }, " ")
end

local function run_fzf_picker(cmd_builder, title, on_select)
  local prev_win = vim.api.nvim_get_current_win()
  local tmp = vim.fn.tempname()
  local buf = vim.api.nvim_create_buf(false, true)
  vim.bo[buf].bufhidden = "wipe"
  vim.bo[buf].buflisted = false

  local win = open_float(buf, { width = 0.88, height = 0.80, title = title })
  local shell_cmd = cmd_builder(vim.fn.shellescape(tmp))

  vim.fn.jobstart({ "sh", "-c", shell_cmd }, {
    term = true,
    on_exit = function()
      vim.schedule(function()
        if vim.api.nvim_win_is_valid(win) then
          if vim.api.nvim_get_current_win() == win then
            vim.cmd("stopinsert")
          end
          vim.api.nvim_win_close(win, true)
        end
        if vim.api.nvim_buf_is_valid(buf) then
          pcall(vim.api.nvim_buf_delete, buf, { force = true })
        end

        local selected = nil
        if vim.fn.filereadable(tmp) == 1 then
          local lines = vim.fn.readfile(tmp)
          if #lines > 0 and lines[1] ~= "" then
            selected = lines[1]:gsub("\27%[[0-9;]*m", "")
          end
        end
        pcall(vim.fn.delete, tmp)

        if vim.api.nvim_win_is_valid(prev_win) then
          vim.api.nvim_set_current_win(prev_win)
        end
        if selected then
          on_select(selected)
        end
      end)
    end,
  })

  vim.cmd("startinsert")
end

-- <leader><space>: Find files (fd + fzf + bat preview)
map("n", "<leader><space>", function()
  run_fzf_picker(function(out)
    return string.format(
      [[fd --type f --hidden --exclude .git | fzf %s --preview 'bat --style=numbers --color=always --line-range :120 {} 2>/dev/null || head -n 120 {}' --preview-window 'right:55%%,border-left' > %s]],
      get_fzf_theme(),
      out
    )
  end, "Find Files", function(path)
    vim.cmd("edit " .. vim.fn.fnameescape(path))
  end)
end, { desc = "Find files (fzf)" })

-- <leader>/: Live grep (rg + fzf + bat preview)
map("n", "<leader>/", function()
  run_fzf_picker(function(out)
    return string.format(
      [[fzf --disabled --ansi %s --bind 'change:reload:rg --column --line-number --no-heading --color=always --smart-case -- {q} || true' --delimiter : --preview 'bat --style=numbers --color=always --highlight-line {2} {1} 2>/dev/null || head -n 120 {1}' --preview-window 'right:55%%,+{2}/2,border-left' > %s]],
      get_fzf_theme(),
      out
    )
  end, "Live Grep", function(line)
    local file, lnum, col = line:match("^(.-):(%d+):(%d+):")
    if not file then
      return
    end
    vim.cmd("edit " .. vim.fn.fnameescape(file))
    local row = math.min(tonumber(lnum) or 1, vim.api.nvim_buf_line_count(0))
    local c = math.max(0, (tonumber(col) or 1) - 1)
    vim.api.nvim_win_set_cursor(0, { row, c })
    vim.cmd("normal! zz")
  end)
end, { desc = "Live grep (rg + fzf)" })

-- <C-/> and <C-_>: Persistent floating bash terminal
local term_state = { buf = nil, win = nil, job = nil }

local function toggle_terminal()
  if term_state.win and vim.api.nvim_win_is_valid(term_state.win) then
    vim.cmd("stopinsert")
    vim.api.nvim_win_close(term_state.win, true)
    term_state.win = nil
    return
  end

  local alive = term_state.buf
    and vim.api.nvim_buf_is_valid(term_state.buf)
    and term_state.job
    and vim.fn.jobwait({ term_state.job }, 0)[1] == -1

  if not alive then
    if term_state.buf and vim.api.nvim_buf_is_valid(term_state.buf) then
      pcall(vim.api.nvim_buf_delete, term_state.buf, { force = true })
    end
    term_state.buf = vim.api.nvim_create_buf(false, true)
    vim.bo[term_state.buf].bufhidden = "hide"
    vim.bo[term_state.buf].buflisted = false
    term_state.win = open_float(term_state.buf, { width = 0.85, height = 0.75, title = "Terminal" })
    term_state.job = vim.fn.jobstart({ "bash" }, {
      term = true,
      on_exit = function()
        vim.schedule(function()
          if term_state.win and vim.api.nvim_win_is_valid(term_state.win) then
            if vim.api.nvim_get_current_win() == term_state.win then
              vim.cmd("stopinsert")
            end
            vim.api.nvim_win_close(term_state.win, true)
          end
          if term_state.buf and vim.api.nvim_buf_is_valid(term_state.buf) then
            pcall(vim.api.nvim_buf_delete, term_state.buf, { force = true })
          end
          term_state.win = nil
          term_state.buf = nil
          term_state.job = nil
        end)
      end,
    })
  else
    term_state.win = open_float(term_state.buf, { width = 0.85, height = 0.75, title = "Terminal" })
  end

  vim.cmd("startinsert")
end

map({ "n", "t" }, "<C-/>", toggle_terminal, { desc = "Toggle floating terminal" })
map({ "n", "t" }, "<C-_>", toggle_terminal, { desc = "Toggle floating terminal" })
