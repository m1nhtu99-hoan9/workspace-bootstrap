-- Turns one flat palette into a KanagawaConfig, so a custom theme only has to choose colours.

---@class ThemePalette
---@field editor string background of the code
---@field panel string inactive statusline and tab line
---@field float string floating windows and menus
---@field raised string folds, colour column and the filename in the statusline
---@field raised2 string outer sections of the statusline
---@field cursorline string
---@field selection string
---@field border string
---@field indent string indent guides
---@field nontext string
---@field accent string the match or item you are on, and the guide of the current block
---@field on_accent string
---@field match string every other search match
---@field on_match string light, because a selection hides the match fill but keeps this text colour
---@field fg string
---@field fg_dim string
---@field muted string comments and line numbers
---@field variable string
---@field property string fields and table keys
---@field parameter string
---@field self string this, self
---@field keyword string
---@field conditional string if, for, return
---@field import string
---@field modifier string public, static
---@field func string
---@field type string
---@field string string
---@field escape string escapes, regular expressions and links
---@field number string
---@field boolean string
---@field null string nil, null, None
---@field constant string
---@field module string
---@field operator string
---@field bracket string
---@field rainbow string[] four bracket colours, from the outermost pair inwards; they must differ from func and accent
---@field delimiter string
---@field interpolation string ${} in a template string
---@field tag string
---@field attribute string
---@field heading string
---@field strong string
---@field quote string
---@field error string
---@field warning string
---@field info string
---@field hint string
---@field ok string
---@field diff { add: string, delete: string, change: string, text: string } backgrounds
---@field mode { normal: string, insert: string, visual: string, replace: string, command: string, other: string } statusline labels
---@field ansi string[] the 16 terminal colours
---@field italic { comment: boolean, keyword: boolean, parameter: boolean, self: boolean }
---@field extra? table<string, vim.api.keyset.highlight> highlight groups that only this theme needs

---@param p ThemePalette
---@return KanagawaConfig
return function(p)
  local current = { fg = p.on_accent, bg = p.accent, bold = true }
  local match = { fg = p.on_match, bg = p.match }
  ---@param bg string
  ---@return vim.api.keyset.highlight
  local function mode(bg) return { fg = p.on_accent, bg = bg, bold = true } end

  ---@type table<string, vim.api.keyset.highlight>
  local groups = {
    -- Syntax.
    Boolean = { fg = p.boolean, bold = false },
    ['@variable'] = { fg = p.variable },
    ['@variable.member'] = { fg = p.property },
    ['@property'] = { fg = p.property },
    ['@variable.parameter'] = { fg = p.parameter, italic = p.italic.parameter },
    ['@variable.builtin'] = { fg = p.self, italic = p.italic.self },
    ['@constant.builtin'] = { fg = p.null },
    ['@function.builtin'] = { link = 'Function' },
    ['@type.builtin'] = { link = 'Type' },
    ['@constructor'] = { link = 'Type' },
    ['@constructor.lua'] = { fg = p.bracket }, -- table braces
    ['@module'] = { fg = p.module },
    ['@keyword.conditional'] = { fg = p.conditional, italic = p.italic.keyword },
    ['@keyword.repeat'] = { fg = p.conditional, italic = p.italic.keyword },
    ['@keyword.return'] = { fg = p.conditional, italic = p.italic.keyword },
    ['@keyword.exception'] = { fg = p.conditional, italic = p.italic.keyword, bold = false },
    ['@keyword.operator'] = { fg = p.operator, bold = false },
    ['@keyword.modifier'] = { fg = p.modifier, italic = p.italic.keyword },
    ['@attribute'] = { fg = p.attribute },
    ['@string.special.symbol'] = { fg = p.constant },
    ['@punctuation.delimiter'] = { fg = p.delimiter },
    ['@punctuation.special'] = { fg = p.interpolation },
    ['@tag'] = { fg = p.tag },
    ['@tag.attribute'] = { fg = p.attribute },
    ['@tag.delimiter'] = { fg = p.delimiter },

    -- Statusline.
    MiniStatuslineModeNormal = mode(p.mode.normal),
    MiniStatuslineModeInsert = mode(p.mode.insert),
    MiniStatuslineModeVisual = mode(p.mode.visual),
    MiniStatuslineModeReplace = mode(p.mode.replace),
    MiniStatuslineModeCommand = mode(p.mode.command),
    MiniStatuslineModeOther = mode(p.mode.other),
    MiniStatuslineDevinfo = { fg = p.fg, bg = p.raised2 },
    MiniStatuslineFileinfo = { fg = p.fg, bg = p.raised2 },
    MiniStatuslineFilename = { fg = p.fg_dim, bg = p.raised },
    StatusLine = { fg = p.fg_dim, bg = p.raised },
    StatusLineNC = { fg = p.muted, bg = p.panel },

    -- Text highlights. A terminal cannot draw the VSCode match borders, so the fill carries the contrast.
    Search = match,
    CurSearch = current,
    IncSearch = current,
    Substitute = current,
    MatchParen = { fg = p.on_match, bg = p.match, bold = true },
    LspReferenceText = { bg = p.selection, underline = true, sp = p.accent },
    LspReferenceWrite = { link = 'LspReferenceText' },

    -- mini.diff overlay. Text on the red fill is no longer in the file, so it is dimmer than the code around it.
    -- The fills are faint on purpose, so an underline marks the words that changed.
    MiniDiffOverDelete = { fg = p.fg_dim, bg = p.diff.delete },
    MiniDiffOverContext = { link = 'MiniDiffOverDelete' },
    MiniDiffOverChange = { fg = p.fg_dim, bg = p.diff.delete, underline = true, sp = p.error },
    MiniDiffOverChangeBuf = { bg = p.diff.text, underline = true, sp = p.info },

    -- Snacks picker. By default these use the faintest colour, which disappears on the selected row.
    SnacksPickerDir = { fg = p.muted },
    SnacksPickerPathHidden = { fg = p.muted },
    SnacksPickerGitStatusUntracked = { fg = p.muted },
    SnacksPickerBufFlags = { fg = p.muted },
    SnacksPickerTotals = { fg = p.muted },
    SnacksPickerKeymapRhs = { fg = p.muted },

    -- Completion menu.
    PmenuSel = current,
    PmenuKindSel = current,
    PmenuExtraSel = current,
    PmenuMatch = { fg = p.accent, bold = true },
    PmenuMatchSel = { fg = p.on_accent, bg = p.accent, bold = true, underline = true },
    -- blink.cmp. Kanagawa draws the menu border in the colour of a search match and the line in the docs window in the
    -- brightest text colour, so both looked louder than the code. They now look like every other window border.
    BlinkCmpMenuBorder = { link = 'FloatBorder' },
    BlinkCmpDocSeparator = { link = 'FloatBorder' },

    -- Borders, tabs, guides and line numbers.
    WinSeparator = { fg = p.border },
    WinBar = { fg = p.indent }, -- the line below the breadcrumb, faint on purpose, like the indent guides
    WinBarNC = { link = 'WinBar' },
    FloatTitle = { fg = p.accent, bg = p.float, bold = true },
    TabLine = { fg = p.muted, bg = p.editor },
    TabLineSel = { fg = p.fg, bg = p.editor, bold = true, underline = true, sp = p.accent },
    TabLineFill = { fg = p.fg_dim, bg = p.editor },
    SnacksIndent = { fg = p.indent },
    SnacksIndentScope = { fg = p.accent },
    LineNr = { fg = p.muted, bg = p.editor },
    CursorLineNr = { fg = p.accent, bg = p.editor, bold = true },

    -- Brackets by depth. The order is set in lua/plugins/rainbow-delimiters.lua; the names are the plugin's own.
    RainbowDelimiterBlue = { fg = p.rainbow[1] },
    RainbowDelimiterRed = { fg = p.rainbow[2] },
    RainbowDelimiterOrange = { fg = p.rainbow[3] },
    RainbowDelimiterGreen = { fg = p.rainbow[4] },

    -- Markdown.
    ['@markup.heading'] = { fg = p.heading, bold = true },
    ['@markup.strong'] = { fg = p.strong, bold = true },
    ['@markup.link.label.markdown_inline'] = { fg = p.warning },
    ['@markup.link.url.markdown_inline'] = { fg = p.escape },
    ['@markup.italic.markdown_inline'] = { fg = p.strong, italic = true },
    ['@markup.raw.markdown_inline'] = { fg = p.string },
    ['@markup.list.markdown'] = { fg = p.func },
    ['@markup.list.checked.markdown'] = { fg = p.warning },
    ['@markup.quote.markdown'] = { fg = p.quote },
  }

  ---@type KanagawaConfig
  return {
    commentStyle = { italic = p.italic.comment },
    keywordStyle = { italic = p.italic.keyword },
    statementStyle = { bold = false },
    colors = {
      theme = {
        wave = {
          syn = {
            string = p.string,
            number = p.number,
            constant = p.constant,
            identifier = p.property,
            parameter = p.parameter,
            fun = p.func,
            statement = p.keyword,
            keyword = p.keyword,
            operator = p.operator,
            preproc = p.import,
            type = p.type,
            regex = p.escape,
            deprecated = p.muted,
            comment = p.muted,
            punct = p.bracket,
            special1 = p.escape,
            special2 = p.constant,
            special3 = p.conditional,
          },
          diag = { ok = p.ok, error = p.error, warning = p.warning, info = p.info, hint = p.hint },
          vcs = { added = p.ok, removed = p.error, changed = p.info },
          diff = p.diff,
          ui = {
            fg = p.fg,
            fg_dim = p.fg_dim,
            fg_reverse = p.on_accent,
            bg = p.editor,
            bg_gutter = p.editor,
            bg_dim = p.panel,
            bg_m3 = p.panel,
            bg_m2 = p.panel,
            bg_m1 = p.panel,
            bg_p1 = p.raised,
            bg_p2 = p.cursorline,
            bg_visual = p.selection,
            bg_search = p.match,
            special = p.fg_dim,
            nontext = p.nontext,
            whitespace = p.indent,
            float = { fg = p.fg, bg = p.float, fg_border = p.border, bg_border = p.float },
            pmenu = { fg = p.fg, bg = p.float, bg_sbar = p.float, bg_thumb = p.border },
          },
          term = p.ansi,
        },
      },
    },
    overrides = function() return vim.tbl_extend('force', groups, p.extra or {}) end,
  }
end
