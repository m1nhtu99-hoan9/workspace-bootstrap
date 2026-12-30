-- Plain Kanagawa wave with my Markdown colours, and the faint lines around the code that palette.lua gives my other themes.
---@type KanagawaConfig
return {
  overrides = function(colors)
    local ui = colors.theme.ui
    local p = colors.palette
    return {
      WinBar = { fg = ui.bg_p2 },
      WinBarNC = { link = 'WinBar' },
      TabLine = { fg = ui.special, bg = ui.bg },
      TabLineFill = { fg = ui.fg_dim, bg = ui.bg },
      SnacksIndent = { fg = ui.bg_p2 },
      SnacksIndentScope = { fg = p.oniViolet },
      SnacksPickerGitStatusUntracked = { fg = ui.special },
      RainbowDelimiterBlue = { fg = p.springBlue },
      RainbowDelimiterRed = { fg = p.sakuraPink },
      RainbowDelimiterOrange = { fg = p.autumnYellow },
      RainbowDelimiterGreen = { fg = p.springGreen },
      ['@markup.link.url.markdown_inline'] = { link = 'Special' }, -- (url)
      ['@markup.link.label.markdown_inline'] = { link = 'WarningMsg' }, -- [label]
      ['@markup.italic.markdown_inline'] = { link = 'Exception' }, -- *italic*
      ['@markup.raw.markdown_inline'] = { link = 'String' }, -- `code`
      ['@markup.list.markdown'] = { link = 'Function' }, -- + list
      ['@markup.quote.markdown'] = { link = 'Error' }, -- > blockquote
      ['@markup.list.checked.markdown'] = { link = 'WarningMsg' }, -- - [X] checked list item
    }
  end,
}
