-- Mayukai Mirage Gruvbox Darktooth plus my VSCode overrides, softened toward violet and gold.
-- Stock theme: https://github.com/GulajavaMinistudio/Mayukai-Theme/blob/c8c915909550d74770848969c46d3931afbc9ed6/themes/Mayukai-mirage-gruvbox-color-theme.json
local coral, gold, amber, orange = '#EE6A5F', '#FABD2F', '#D79921', '#F28C3E'
local olive, aqua, lilac, blue = '#A9B665', '#8EC07C', '#A89CB2', '#7DA7B8'
local pink, lavender, cream, sand = '#D3869B', '#C7B3F5', '#EBDBB2', '#D5C4A1'
local violet, plum, ink, stone = '#A78BFA', '#725A90', '#1D2021', '#998B7B'

return require 'themes.palette' {
  editor = '#242124',
  panel = '#1B171D',
  float = '#1E1A21',
  raised = '#342D3A',
  raised2 = '#433959',
  cursorline = '#2F2934',
  selection = '#433959',
  border = plum,
  indent = '#38323D',
  nontext = '#6E6370',
  accent = violet,
  on_accent = ink,
  match = '#8C6A1C', -- other matches gold, the current one violet
  on_match = '#FFFFFF',
  fg = cream,
  fg_dim = '#BDAE93',
  muted = stone,
  variable = cream,
  property = lavender,
  parameter = blue,
  self = amber,
  keyword = coral,
  conditional = coral,
  import = coral,
  modifier = amber,
  func = gold,
  type = orange,
  string = olive,
  escape = aqua,
  number = pink,
  boolean = pink,
  null = pink,
  constant = pink,
  module = aqua,
  operator = lilac,
  bracket = sand,
  rainbow = { '#6AAAD0', '#D27E9F', '#D28E60', '#6CB992' },
  delimiter = stone,
  interpolation = orange,
  tag = aqua,
  attribute = gold,
  heading = aqua,
  strong = pink,
  quote = blue,
  error = coral,
  warning = gold,
  info = blue,
  hint = aqua,
  ok = olive,
  diff = { add = '#33382C', delete = '#43302F', change = '#2E3236', text = '#38403F' },
  mode = { normal = violet, insert = olive, visual = blue, replace = pink, command = aqua, other = orange },
  -- stylua: ignore
  ansi = {
    ink, coral, olive, gold, blue, violet, aqua, cream,
    '#686868', coral, olive, gold, blue, lavender, aqua, '#FBF1C7',
  },
  italic = { comment = true, keyword = false, parameter = true, self = true },
  extra = {
    -- The stock theme shows def and function in aqua italic.
    ['@keyword.function.typescript'] = { fg = aqua, italic = true },
    ['@keyword.function.python'] = { fg = aqua, italic = true },
    -- The stock theme shows new as a keyword and the ternary as an operator.
    ['@keyword.operator.typescript'] = { fg = coral },
    ['@keyword.conditional.ternary'] = { fg = lilac },
    -- Clojure keywords are map keys.
    ['@string.special.symbol.clojure'] = { fg = lavender },
    -- Markdown as in the stock theme.
    ['@markup.raw.markdown_inline'] = { fg = orange },
    ['@markup.link.label.markdown_inline'] = { fg = aqua },
    ['@markup.list.checked.markdown'] = { fg = aqua },
    ['@markup.quote.markdown'] = { fg = blue, italic = true },
    ['@markup.raw.block.markdown'] = { fg = stone },
    ['@label.markdown'] = { fg = cream },
  },
}
