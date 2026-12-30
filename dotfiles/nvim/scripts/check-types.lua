-- Finds named functions without full type comments, which lua-language-server does not report.
-- Usage, from this folder: nvim -l scripts/check-types.lua
-- Exit 0: every named function is typed. Exit 1: the list says what is missing.

local query = assert(vim.treesitter.query.parse(
  'lua',
  [[
  (function_declaration) @fn
  (assignment_statement (expression_list value: (function_definition) @fn))
]]
))
local functions = { function_declaration = true, function_definition = true }

---True when the function itself returns a value, not a function inside it.
---@param node TSNode
---@return boolean
local function returns_value(node)
  for child in node:iter_children() do
    if child:type() == 'return_statement' and child:named_child_count() > 0 then return true end
    if not functions[child:type()] and returns_value(child) then return true end
  end
  return false
end

---The `---` lines directly above a row.
---@param lines string[]
---@param row integer
---@return string
local function docs_above(lines, row)
  local first = row
  while first > 0 and vim.startswith(vim.trim(lines[first]), '---') do
    first = first - 1
  end
  return table.concat(lines, '\n', first + 1, row)
end

local missing = 0
for _, path in ipairs(vim.fn.globpath('.', '**/*.lua', false, true)) do
  local lines = vim.fn.readfile(path)
  local source = table.concat(lines, '\n')
  local trees = assert(vim.treesitter.get_string_parser(source, 'lua'):parse())
  local tree = assert(trees[1])
  for _, node in query:iter_captures(tree:root(), source) do
    local row = node:start()
    local docs = docs_above(lines, row)
    local gaps = {} ---@type string[]
    for param in node:field('parameters')[1]:iter_children() do
      local name = param:named() and vim.treesitter.get_node_text(param, source)
      if name and name ~= 'self' and not docs:find('@param ' .. vim.pesc(name) .. '%f[%s%z?]') then gaps[#gaps + 1] = '@param ' .. name end
    end
    if returns_value(node) and not docs:find '@return ' then gaps[#gaps + 1] = '@return' end
    if #gaps > 0 and not docs:find '@type fun%(' then
      missing = missing + 1
      print(('%s:%d: missing %s'):format(path, row + 1, table.concat(gaps, ', ')))
    end
  end
end
print(missing == 0 and 'every named function is typed' or missing .. ' functions need type comments')
os.exit(missing == 0 and 0 or 1)
