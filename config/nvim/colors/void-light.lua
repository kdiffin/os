-- Plan 9 / Void Linux paper & ink light colorscheme matching Ghostty light.

vim.cmd("highlight clear")
if vim.fn.exists("syntax_on") == 1 then
  vim.cmd("syntax reset")
end

vim.o.background = "light"
vim.g.colors_name = "void-light"

local c = {
  bg = "#efefea",
  surface = "#e2e2dc",
  selection = "#d4d4cc",
  border = "#9a9a94",
  float_border = "#222222",
  muted = "#6e6e68",
  subtle = "#555550",
  fg = "#1a1a1a",
  bright = "#000000",
  sage = "#2b6b47",
  sand = "#8a6a1f",
  red = "#9c3030",
  slate = "#3a5a78",
  diff_add = "#dce8df",
  diff_change = "#dde4eb",
  diff_delete = "#ecdcdc",
  diff_text = "#c8d6e4",
}

local function hl(group, opts)
  vim.api.nvim_set_hl(0, group, opts)
end

-- Core UI
hl("Normal", { fg = c.fg, bg = c.bg })
hl("NormalNC", { fg = c.fg, bg = c.bg })
hl("NormalFloat", { fg = c.fg, bg = c.surface })
hl("FloatBorder", { fg = c.float_border, bg = c.surface })
hl("FloatTitle", { fg = c.bright, bg = c.surface, bold = true })
hl("VoidFloatNormal", { fg = c.fg, bg = c.bg })
hl("VoidFloatBorder", { fg = c.float_border, bg = c.bg })
hl("VoidFloatTitle", { fg = c.bright, bg = c.bg, bold = true })
hl("ColorColumn", { bg = c.surface })
hl("Conceal", { fg = c.muted })
hl("Cursor", { fg = c.bg, bg = c.bright })
hl("lCursor", { fg = c.bg, bg = c.bright })
hl("CursorIM", { fg = c.bg, bg = c.bright })
hl("CursorColumn", { bg = c.surface })
hl("CursorLine", { bg = c.surface })
hl("CursorLineNr", { fg = c.bright, bg = c.surface, bold = true })
hl("LineNr", { fg = c.muted, bg = c.bg })
hl("LineNrAbove", { fg = c.muted, bg = c.bg })
hl("LineNrBelow", { fg = c.muted, bg = c.bg })
hl("SignColumn", { fg = c.muted, bg = c.bg })
hl("FoldColumn", { fg = c.muted, bg = c.bg })
hl("Folded", { fg = c.subtle, bg = c.surface })
hl("EndOfBuffer", { fg = c.bg })
hl("NonText", { fg = c.border })
hl("SpecialKey", { fg = c.border })
hl("Whitespace", { fg = c.border })
hl("WinSeparator", { fg = c.border, bg = c.bg })
hl("VertSplit", { fg = c.border, bg = c.bg })
hl("Visual", { fg = c.bright, bg = c.selection })
hl("VisualNOS", { fg = c.bright, bg = c.selection })
hl("Search", { fg = c.bright, bg = c.selection })
hl("IncSearch", { fg = c.bg, bg = c.bright, bold = true })
hl("CurSearch", { fg = c.bg, bg = c.bright, bold = true })
hl("Substitute", { fg = c.bg, bg = c.sand, bold = true })
hl("MatchParen", { fg = c.bright, bg = c.selection, bold = true })
hl("Directory", { fg = c.bright, bold = true })
hl("Title", { fg = c.bright, bold = true })
hl("ErrorMsg", { fg = c.red, bold = true })
hl("WarningMsg", { fg = c.sand, bold = true })
hl("ModeMsg", { fg = c.bright, bold = true })
hl("MoreMsg", { fg = c.sage })
hl("Question", { fg = c.sage })
hl("QuickFixLine", { fg = c.bright, bg = c.selection, bold = true })

-- Statusline & Tabline
hl("StatusLine", { fg = c.fg, bg = c.surface })
hl("StatusLineNC", { fg = c.muted, bg = c.surface })
hl("StatusLineMode", { fg = c.bg, bg = c.float_border, bold = true })
hl("StatusLineDim", { fg = c.muted, bg = c.surface })
hl("WinBar", { fg = c.fg, bg = c.bg, bold = true })
hl("WinBarNC", { fg = c.muted, bg = c.bg })
hl("TabLine", { fg = c.muted, bg = c.surface })
hl("TabLineFill", { bg = c.surface })
hl("TabLineSel", { fg = c.bright, bg = c.bg, bold = true })

-- Popup & Wildmenu
hl("Pmenu", { fg = c.fg, bg = c.surface })
hl("PmenuSel", { fg = c.bright, bg = c.selection, bold = true })
hl("PmenuSbar", { bg = c.surface })
hl("PmenuThumb", { bg = c.border })
hl("WildMenu", { fg = c.bg, bg = c.bright, bold = true })

-- Standard Syntax
hl("Comment", { fg = c.muted, italic = true })
hl("Constant", { fg = c.sand })
hl("String", { fg = c.sage })
hl("Character", { fg = c.sage })
hl("Number", { fg = c.sand })
hl("Boolean", { fg = c.sand })
hl("Float", { fg = c.sand })
hl("Identifier", { fg = c.fg })
hl("Function", { fg = c.slate })
hl("Statement", { fg = c.bright, bold = true })
hl("Conditional", { fg = c.bright, bold = true })
hl("Repeat", { fg = c.bright, bold = true })
hl("Label", { fg = c.bright })
hl("Operator", { fg = c.fg })
hl("Keyword", { fg = c.bright, bold = true })
hl("Exception", { fg = c.bright, bold = true })
hl("PreProc", { fg = c.subtle })
hl("Include", { fg = c.bright, bold = true })
hl("Define", { fg = c.bright })
hl("Macro", { fg = c.sand })
hl("PreCondit", { fg = c.subtle })
hl("Type", { fg = c.sand })
hl("StorageClass", { fg = c.bright })
hl("Structure", { fg = c.sand })
hl("Typedef", { fg = c.sand })
hl("Special", { fg = c.sand })
hl("SpecialChar", { fg = c.sand })
hl("Tag", { fg = c.slate })
hl("Delimiter", { fg = c.subtle })
hl("SpecialComment", { fg = c.subtle, italic = true })
hl("Debug", { fg = c.red })
hl("Underlined", { fg = c.slate, underline = true })
hl("Ignore", { fg = c.muted })
hl("Error", { fg = c.red, bold = true })
hl("Todo", { fg = c.bg, bg = c.sand, bold = true })

-- Tree-sitter
hl("@comment", { link = "Comment" })
hl("@string", { link = "String" })
hl("@string.escape", { fg = c.sand })
hl("@string.regexp", { fg = c.sand })
hl("@character", { link = "Character" })
hl("@number", { link = "Number" })
hl("@boolean", { link = "Boolean" })
hl("@constant", { link = "Constant" })
hl("@constant.builtin", { fg = c.sand })
hl("@keyword", { link = "Keyword" })
hl("@keyword.function", { link = "Keyword" })
hl("@keyword.return", { link = "Keyword" })
hl("@keyword.operator", { link = "Keyword" })
hl("@function", { link = "Function" })
hl("@function.builtin", { fg = c.slate })
hl("@function.call", { fg = c.slate })
hl("@function.method", { fg = c.slate })
hl("@function.method.call", { fg = c.slate })
hl("@constructor", { fg = c.sand })
hl("@type", { link = "Type" })
hl("@type.builtin", { fg = c.sand })
hl("@variable", { fg = c.fg })
hl("@variable.builtin", { fg = c.bright })
hl("@variable.parameter", { fg = c.fg })
hl("@variable.member", { fg = c.fg })
hl("@property", { fg = c.fg })
hl("@operator", { link = "Operator" })
hl("@punctuation.delimiter", { fg = c.subtle })
hl("@punctuation.bracket", { fg = c.subtle })
hl("@punctuation.special", { fg = c.sand })
hl("@tag", { fg = c.slate })
hl("@tag.attribute", { fg = c.sand })
hl("@tag.delimiter", { fg = c.subtle })
hl("@markup.heading", { fg = c.bright, bold = true })
hl("@markup.strong", { fg = c.bright, bold = true })
hl("@markup.italic", { italic = true })
hl("@markup.raw", { fg = c.sage })
hl("@markup.link", { fg = c.slate, underline = true })
hl("@markup.list", { fg = c.subtle })

-- Diff
hl("DiffAdd", { bg = c.diff_add })
hl("DiffChange", { bg = c.diff_change })
hl("DiffDelete", { fg = c.red, bg = c.diff_delete })
hl("DiffText", { bg = c.diff_text, bold = true })
hl("Added", { fg = c.sage })
hl("Changed", { fg = c.slate })
hl("Removed", { fg = c.red })

-- Diagnostics
hl("DiagnosticError", { fg = c.red })
hl("DiagnosticWarn", { fg = c.sand })
hl("DiagnosticInfo", { fg = c.slate })
hl("DiagnosticHint", { fg = c.sage })
hl("DiagnosticOk", { fg = c.sage })
hl("DiagnosticUnderlineError", { sp = c.red, undercurl = true })
hl("DiagnosticUnderlineWarn", { sp = c.sand, undercurl = true })
hl("DiagnosticUnderlineInfo", { sp = c.slate, undercurl = true })
hl("DiagnosticUnderlineHint", { sp = c.sage, undercurl = true })
hl("DiagnosticVirtualTextError", { fg = c.red, bg = c.bg })
hl("DiagnosticVirtualTextWarn", { fg = c.sand, bg = c.bg })
hl("DiagnosticVirtualTextInfo", { fg = c.slate, bg = c.bg })
hl("DiagnosticVirtualTextHint", { fg = c.sage, bg = c.bg })

-- Spelling
hl("SpellBad", { sp = c.red, undercurl = true })
hl("SpellCap", { sp = c.sand, undercurl = true })
hl("SpellLocal", { sp = c.slate, undercurl = true })
hl("SpellRare", { sp = c.sage, undercurl = true })

-- Netrw
hl("netrwDir", { fg = c.bright, bold = true })
hl("netrwClassify", { fg = c.subtle })
hl("netrwLink", { fg = c.slate })
hl("netrwSymLink", { fg = c.slate })
hl("netrwExe", { fg = c.sage })
hl("netrwMarkFile", { fg = c.bg, bg = c.sand, bold = true })

-- Terminal ANSI colors (matching Ghostty light palette)
vim.g.terminal_color_0 = c.fg
vim.g.terminal_color_1 = c.red
vim.g.terminal_color_2 = c.sage
vim.g.terminal_color_3 = c.sand
vim.g.terminal_color_4 = c.slate
vim.g.terminal_color_5 = "#6b4c7a"
vim.g.terminal_color_6 = "#2e6b6b"
vim.g.terminal_color_7 = "#5a5a54"
vim.g.terminal_color_8 = c.muted
vim.g.terminal_color_9 = "#b03838"
vim.g.terminal_color_10 = "#205939"
vim.g.terminal_color_11 = "#755712"
vim.g.terminal_color_12 = "#2c4966"
vim.g.terminal_color_13 = "#593d68"
vim.g.terminal_color_14 = "#225757"
vim.g.terminal_color_15 = c.bright
