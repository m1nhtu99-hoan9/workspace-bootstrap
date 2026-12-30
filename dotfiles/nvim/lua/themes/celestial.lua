-- Purple keywords and gold functions, from the omp themes "dark-celestial" and "amethyst", on the borders and accent of my VSCode overrides.
local amethyst, orchid, violet = '#BC8EFF', '#D586DE', '#A78BFA'
local gold, champagne, peach = '#F7D259', '#E0CE9F', '#EE9E7E'
local rose, blush, coral = '#F2808F', '#DAA4D2', '#EC98BC'
local cyan, periwinkle, mint = '#7BC8D4', '#9CB8F2', '#8AD2A8'
local quartz, silver, mist = '#DFD8E7', '#AEA2C0', '#9385A6'
local ink = '#14101A'

return require 'themes.palette' {
  editor = '#1C1722',
  panel = ink,
  float = '#16121D',
  raised = '#272031',
  raised2 = '#322940',
  cursorline = '#2D243B',
  selection = '#3E3158',
  border = '#725A90',
  indent = '#352B45',
  nontext = '#5B4E6E',
  accent = violet,
  on_accent = ink,
  match = '#8C6A1C', -- dark gold, so the violet current match stands out from the others
  on_match = '#FFFFFF',

  fg = quartz,
  fg_dim = '#C4B6D1',
  muted = mist,

  variable = quartz,
  property = blush,
  parameter = champagne,
  self = periwinkle,

  keyword = amethyst,
  conditional = orchid,
  import = amethyst,
  modifier = '#A988E8',

  func = gold,
  type = cyan,

  string = peach,
  escape = cyan,
  number = mint,
  boolean = mint,
  null = rose,
  constant = coral,
  module = periwinkle,

  operator = silver,
  bracket = '#B5A8C7',
  -- No gold, because a Clojure bracket sits right before a gold function name. No violet, because that marks the block.
  rainbow = { '#69ADDC', '#D481A2', '#D09265', '#68BD96' },
  delimiter = '#8E80A1',
  interpolation = orchid,

  tag = amethyst,
  attribute = '#E8C26D',

  heading = amethyst,
  strong = gold,
  quote = silver,

  error = '#F07587',
  warning = gold,
  info = periwinkle,
  hint = cyan,
  ok = mint,

  diff = {
    add = '#22332D',
    delete = '#38222C',
    change = '#25293B',
    text = '#323A52',
  },
  mode = {
    normal = violet,
    insert = gold,
    visual = blush,
    replace = rose,
    command = cyan,
    other = peach,
  },
  -- stylua: ignore
  ansi = {
    '#2B2336', '#F07587', mint, gold, periwinkle, amethyst, cyan, quartz,
    '#7E7090', '#F593A1', '#A5E3BE', '#F9E086', '#BACDF7', '#D5B3FF', '#9CDCE6', '#F7F2FA',
  },
  italic = { comment = true, keyword = false, parameter = true, self = true },
}
