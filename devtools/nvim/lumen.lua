-- Lumen Teal colorscheme for Neovim (light paper-cut theme with teal + coral accents).
vim.cmd("highlight clear")
if vim.fn.exists("syntax_on") == 1 then vim.cmd("syntax reset") end
vim.o.background = "light"
vim.o.termguicolors = true
vim.g.colors_name = "lumen"

local c = {
  bg = "#faf6ee", bg_alt = "#f2ede4", surface = "#fffcf8", sel = "#fcebe3",
  fg = "#17251f", fg_soft = "#3e4e47", muted = "#5b6a63", line = "#e3dbce",
  coral = "#b94325", coral_bright = "#e75b3a", teal = "#0f766e", teal_bright = "#2a9d94",
  teal_soft = "#d8f0ec", green = "#2f7c57", yellow = "#a56a16", blue = "#3b6e8f",
  purple = "#8b4e70", red = "#b44328", white = "#fffaf5",
}

local function hi(group, opts)
  vim.api.nvim_set_hl(0, group, opts)
end

-- Base editor chrome
hi("Normal", { fg = c.fg, bg = c.surface })
hi("NormalFloat", { fg = c.fg, bg = c.surface })
hi("FloatBorder", { fg = c.line, bg = c.surface })
hi("FloatTitle", { fg = c.coral, bg = c.surface, bold = true })
hi("Cursor", { fg = c.surface, bg = c.coral_bright })
hi("CursorLine", { bg = "#f8f3ea" })
hi("CursorColumn", { bg = "#f8f3ea" })
hi("ColorColumn", { bg = c.bg_alt })
hi("Visual", { bg = c.sel })
hi("VisualNOS", { bg = c.sel })
hi("Search", { fg = c.fg, bg = "#ffd0be" })
hi("IncSearch", { fg = c.white, bg = c.coral_bright })
hi("CurSearch", { fg = c.white, bg = c.coral_bright })
hi("MatchParen", { fg = c.teal, bg = c.teal_soft, bold = true })
hi("LineNr", { fg = "#7b8a83" })
hi("CursorLineNr", { fg = c.coral, bold = true })
hi("SignColumn", { fg = c.muted, bg = c.surface })
hi("FoldColumn", { fg = c.muted, bg = c.surface })
hi("Folded", { fg = c.muted, bg = c.bg_alt })
hi("VertSplit", { fg = c.line, bg = c.surface })
hi("WinSeparator", { fg = c.line, bg = c.surface })
hi("StatusLine", { fg = c.white, bg = "#143a33" })
hi("StatusLineNC", { fg = "#b7d6cf", bg = "#1d4a42" })
hi("TabLine", { fg = c.muted, bg = c.bg_alt })
hi("TabLineSel", { fg = c.fg, bg = c.surface, bold = true, sp = c.coral_bright })
hi("TabLineFill", { bg = c.bg_alt })
hi("Pmenu", { fg = c.fg, bg = c.surface })
hi("PmenuSel", { fg = c.fg, bg = c.sel, bold = true })
hi("PmenuSbar", { bg = c.bg_alt })
hi("PmenuThumb", { bg = c.coral_bright })
hi("WildMenu", { fg = c.white, bg = c.coral_bright })
hi("Directory", { fg = c.teal, bold = true })
hi("Title", { fg = c.coral, bold = true })
hi("NonText", { fg = "#cfc5b6" })
hi("SpecialKey", { fg = "#cfc5b6" })
hi("Whitespace", { fg = "#e3dbce" })
hi("Conceal", { fg = c.muted })
hi("HelpExample", { fg = c.teal })
hi("QuickFixLine", { bg = c.sel })

-- Syntax
hi("Comment", { fg = c.muted, italic = true })
hi("Constant", { fg = c.yellow })
hi("String", { fg = c.green })
hi("Character", { fg = c.green })
hi("Number", { fg = c.yellow })
hi("Boolean", { fg = c.coral })
hi("Float", { fg = c.yellow })
hi("Identifier", { fg = c.fg })
hi("Function", { fg = c.teal, bold = true })
hi("Statement", { fg = c.coral })
hi("Conditional", { fg = c.coral })
hi("Repeat", { fg = c.coral })
hi("Label", { fg = c.coral })
hi("Operator", { fg = c.fg_soft })
hi("Keyword", { fg = c.coral, bold = true })
hi("Exception", { fg = c.coral })
hi("PreProc", { fg = c.teal })
hi("Include", { fg = c.teal })
hi("Define", { fg = c.teal })
hi("Macro", { fg = c.purple })
hi("PreCondit", { fg = c.teal })
hi("Type", { fg = c.teal, bold = true })
hi("StorageClass", { fg = c.coral })
hi("Structure", { fg = c.teal })
hi("Typedef", { fg = c.teal })
hi("Special", { fg = c.purple })
hi("SpecialChar", { fg = c.yellow })
hi("Tag", { fg = c.coral })
hi("Delimiter", { fg = c.fg_soft })
hi("SpecialComment", { fg = c.muted, italic = true })
hi("Debug", { fg = c.red })
hi("Underlined", { fg = c.teal, underline = true })
hi("Ignore", { fg = c.muted })
hi("Error", { fg = c.red, bg = c.sel, bold = true })
hi("Todo", { fg = c.white, bg = c.coral_bright, bold = true })

-- Diagnostics & diffs
hi("DiagnosticError", { fg = c.red })
hi("DiagnosticWarn", { fg = c.yellow })
hi("DiagnosticInfo", { fg = c.teal })
hi("DiagnosticHint", { fg = c.green })
hi("DiagnosticVirtualTextError", { fg = c.red, bg = "#fcebe3" })
hi("DiagnosticVirtualTextWarn", { fg = c.yellow, bg = "#fbf3df" })
hi("DiagnosticVirtualTextInfo", { fg = c.teal, bg = c.teal_soft })
hi("DiagnosticVirtualTextHint", { fg = c.green, bg = "#e6f3ea" })
hi("DiagnosticUnderlineError", { sp = c.red, undercurl = true })
hi("DiagnosticUnderlineWarn", { sp = c.yellow, undercurl = true })
hi("DiagnosticUnderlineInfo", { sp = c.teal, undercurl = true })
hi("DiagnosticUnderlineHint", { sp = c.green, undercurl = true })
hi("DiffAdd", { fg = c.green, bg = "#e6f3ea" })
hi("DiffChange", { fg = c.yellow, bg = "#fbf3df" })
hi("DiffDelete", { fg = c.red, bg = "#fcebe3" })
hi("DiffText", { fg = c.fg, bg = "#f7d9a1" })

-- Treesitter / LSP semantic groups
local ts = {
  ["@variable"] = { fg = c.fg }, ["@variable.builtin"] = { fg = c.purple, italic = true },
  ["@variable.parameter"] = { fg = c.fg_soft }, ["@variable.member"] = { fg = c.purple },
  ["@property"] = { fg = c.purple }, ["@field"] = { fg = c.purple },
  ["@constant"] = { fg = c.yellow }, ["@constant.builtin"] = { fg = c.coral },
  ["@constant.macro"] = { fg = c.purple }, ["@module"] = { fg = c.teal },
  ["@label"] = { fg = c.coral }, ["@string"] = { fg = c.green },
  ["@string.escape"] = { fg = c.yellow }, ["@string.special"] = { fg = c.yellow },
  ["@character"] = { fg = c.green }, ["@number"] = { fg = c.yellow },
  ["@boolean"] = { fg = c.coral }, ["@function"] = { fg = c.teal, bold = true },
  ["@function.builtin"] = { fg = c.teal }, ["@function.call"] = { fg = c.teal },
  ["@function.macro"] = { fg = c.purple }, ["@constructor"] = { fg = c.teal },
  ["@keyword"] = { fg = c.coral, bold = true }, ["@keyword.function"] = { fg = c.coral, bold = true },
  ["@keyword.operator"] = { fg = c.fg_soft }, ["@keyword.conditional"] = { fg = c.coral },
  ["@keyword.repeat"] = { fg = c.coral }, ["@keyword.return"] = { fg = c.coral },
  ["@operator"] = { fg = c.fg_soft }, ["@type"] = { fg = c.teal, bold = true },
  ["@type.builtin"] = { fg = c.teal }, ["@type.definition"] = { fg = c.teal },
  ["@attribute"] = { fg = c.purple }, ["@comment"] = { fg = c.muted, italic = true },
  ["@comment.documentation"] = { fg = c.muted, italic = true },
  ["@punctuation"] = { fg = c.fg_soft }, ["@punctuation.bracket"] = { fg = c.fg_soft },
  ["@punctuation.delimiter"] = { fg = c.fg_soft }, ["@tag"] = { fg = c.coral },
  ["@tag.attribute"] = { fg = c.teal }, ["@tag.delimiter"] = { fg = c.fg_soft },
  ["@markup.heading"] = { fg = c.coral, bold = true }, ["@markup.link"] = { fg = c.teal, underline = true },
  ["@markup.code"] = { fg = c.green }, ["@markup.raw"] = { fg = c.green },
}
for group, opts in pairs(ts) do hi(group, opts) end

-- Plugins
hi("TelescopeNormal", { fg = c.fg, bg = c.surface })
hi("TelescopeBorder", { fg = c.line, bg = c.surface })
hi("TelescopeTitle", { fg = c.coral, bold = true })
hi("TelescopeSelection", { fg = c.fg, bg = c.sel, bold = true })
hi("TelescopeMatching", { fg = c.teal, bold = true })
hi("GitSignsAdd", { fg = c.green })
hi("GitSignsChange", { fg = c.yellow })
hi("GitSignsDelete", { fg = c.red })
hi("NvimTreeNormal", { fg = c.fg, bg = c.bg })
hi("NvimTreeRootFolder", { fg = c.coral, bold = true })
hi("NvimTreeFolderIcon", { fg = c.teal })
hi("NvimTreeOpenedFolderName", { fg = c.teal, bold = true })
hi("WhichKey", { fg = c.coral, bold = true })
hi("WhichKeyGroup", { fg = c.teal })
hi("WhichKeyDesc", { fg = c.fg })
hi("IndentBlanklineChar", { fg = "#ede6db" })
hi("IndentBlanklineContextChar", { fg = c.coral_bright })

-- Terminal colors inside Neovim
vim.g.terminal_color_0 = "#17251f"
vim.g.terminal_color_1 = "#e75b3a"
vim.g.terminal_color_2 = "#5cc8ad"
vim.g.terminal_color_3 = "#e6c07b"
vim.g.terminal_color_4 = "#6fb4c9"
vim.g.terminal_color_5 = "#c07a9e"
vim.g.terminal_color_6 = "#2a9d94"
vim.g.terminal_color_7 = "#d8e6e1"
vim.g.terminal_color_8 = "#5b6a63"
vim.g.terminal_color_9 = "#ff8b69"
vim.g.terminal_color_10 = "#8fe3cf"
vim.g.terminal_color_11 = "#f7d9a1"
vim.g.terminal_color_12 = "#9dd7e8"
vim.g.terminal_color_13 = "#e0a1c1"
vim.g.terminal_color_14 = "#62d4c7"
vim.g.terminal_color_15 = "#ffffff"
