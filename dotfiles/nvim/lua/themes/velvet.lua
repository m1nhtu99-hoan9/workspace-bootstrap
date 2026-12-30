-- Soft pastels from the dark variant of the Obsidian theme Royal Velvet, on the borders and accent of my VSCode overrides.
local ink, indigo, panel = '#14141A', '#21212C', '#1B171D'
local float, raised, ledge = '#272635', '#2D293B', '#393247'
local cursorline, selection, border = '#302A3B', '#463C57', '#725A90'
local violet, periwinkle, lilac = '#A78BFA', '#C1C6F2', '#BFA0FA'
local butter, ochre, peach = '#F0D890', '#8C6A1C', '#CFA886'
local rose, blush, salmon = '#DCADC2', '#BC92AA', '#E9A297'
local sage, mint, mist = '#ADD0A2', '#98BDB3', '#9AB7DE'
local parchment, linen, ash = '#DCD8D7', '#CBC5CB', '#958D9F'
local slate, guide, shadow = '#ABA3B5', '#3D394B', '#6F677C'

return require 'themes.palette' {
  editor = indigo,
  panel = panel,
  float = float,
  raised = raised,
  raised2 = ledge,
  cursorline = cursorline,
  selection = selection,
  border = border,
  indent = guide,
  nontext = shadow,
  accent = violet,
  on_accent = ink,
  match = ochre,
  on_match = '#FFFFFF',
  fg = parchment,
  fg_dim = linen,
  muted = ash,
  variable = parchment,
  property = lilac,
  parameter = peach,
  self = blush,
  keyword = rose,
  conditional = rose,
  import = blush,
  modifier = blush,
  func = sage,
  type = periwinkle,
  string = butter,
  escape = mint,
  number = mist,
  boolean = blush,
  null = periwinkle,
  constant = mist,
  module = mint,
  operator = slate,
  bracket = slate,
  rainbow = { '#70ACDC', '#D484A6', '#D29864', '#5CB8A0' },
  delimiter = ash,
  interpolation = peach,
  tag = periwinkle,
  attribute = lilac,
  heading = lilac,
  strong = rose,
  quote = mist,
  error = salmon,
  warning = butter,
  info = mist,
  hint = mint,
  ok = sage,
  diff = { add = '#293833', delete = '#3B2C38', change = '#2C3244', text = '#3B3D56' },
  mode = { normal = violet, insert = sage, visual = lilac, replace = salmon, command = butter, other = mist },
  -- stylua: ignore
  ansi = {
    ink, '#BF7F78', '#86A782', '#C3AA67', '#8199BA', '#AD83BF', '#75A69D', linen,
    shadow, salmon, sage, butter, mist, lilac, mint, parchment,
  },
  italic = { comment = true, keyword = false, parameter = true, self = true },
}
