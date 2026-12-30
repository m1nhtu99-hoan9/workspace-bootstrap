-- Breadcrumb in the top row: repository, file, then the function or block around the cursor.
-- A window bar is one row high, so text and line in the same bar would touch. Here the breadcrumb gets the top row, and
-- each window gets a row with only a line. The line runs through the middle of its row, which leaves space on both sides.

local breadcrumb = ''

---Names the repository of a file, or its folder when it is in none.
---@param file string
---@return string
local function repo_name(file) return vim.fs.basename(vim.fs.root(file, '.git') or vim.fs.dirname(file)) end

-- Neovim can call only global functions from 'winbar' and 'tabline'.
---@class TopBar
_G.TopBar = {}

---Draws the line above a window. With splits, it also names the file.
---@return string
function TopBar.line()
  local win = vim.api.nvim_get_current_win()
  if win == tonumber(vim.g.actual_curwin) then
    local text = _G.dropbar()
    if text ~= breadcrumb then
      breadcrumb = text
      vim.schedule(vim.cmd.redrawtabline) -- dropbar redraws only the window bars
    end
  end
  local windows = vim.tbl_filter(
    function(other) return vim.api.nvim_win_get_config(other).relative == '' and vim.bo[vim.api.nvim_win_get_buf(other)].buftype == '' end,
    vim.api.nvim_tabpage_list_wins(0)
  )
  if #windows < 2 then return '' end
  local file = require('config.buffer').path(0)
  local repo = file and vim.bo.buftype == '' and repo_name(file):gsub('%%', '%%%%') .. '/' or ''
  return '── %#TabLine#' .. repo .. '%t%* '
end

---@return string
function TopBar.breadcrumb()
  local win = vim.api.nvim_get_current_win()
  local is_float = vim.api.nvim_win_get_config(win).relative ~= ''
  local has_breadcrumb = is_float or vim.wo[win].winbar ~= '' -- help and terminals have none
  local tabs = vim.fn.tabpagenr '$'
  local tab_count = tabs > 1 and ('%%=tab %d of %d '):format(vim.fn.tabpagenr(), tabs) or ''
  return '%#TabLineFill#' .. (has_breadcrumb and breadcrumb or '') .. tab_count
end

vim.o.showtabline = 2
vim.o.tabline = '%!v:lua.TopBar.breadcrumb()'
vim.opt.fillchars:append 'wbr:─'

---@type LazySpec
return {
  'Bekaboo/dropbar.nvim',
  -- only upgrade to stable versions
  version = '*',
  lazy = false, -- it loads its own parts late
  opts = function()
    local defaults = require('dropbar.configs').opts.bar
    local has_symbols = defaults.enable
    local path = require('dropbar.sources').path
    ---The first and last part of the path: the repository and the file. The status bar shows the folders between them.
    ---@type dropbar_source_t
    local repo_and_file = {
      get_symbols = function(buf, win, cursor)
        local parts = path.get_symbols(buf, win, cursor)
        return #parts > 2 and { parts[1], parts[#parts] } or parts
      end,
    }
    ---@type dropbar_configs_t
    return {
      bar = {
        hover = false, -- it expects the breadcrumb in the window bar
        sources = function(buf, win)
          return vim.tbl_map(function(source) return source == path and repo_and_file or source end, defaults.sources(buf, win))
        end,
        ---Puts the line in place of dropbar's own bar, so it always answers false.
        enable = function(buf, win, info)
          if has_symbols(buf, win, info) then vim.wo[win][0].winbar = '%{%v:lua.TopBar.line()%}' end
          return false
        end,
      },
      sources = {
        path = {
          -- Start at the repository, not at the folder where Neovim started, so the same file always looks the same.
          relative_to = function(buf)
            local file = require('config.buffer').path(buf)
            if not file then return vim.fn.getcwd() end
            return vim.fs.dirname(vim.fs.root(file, '.git') or vim.fs.dirname(file))
          end,
        },
      },
    }
  end,
  keys = {
    { '<leader>;', function() require('dropbar.api').pick() end, desc = 'Breadcrumb: pick a part' },
  },
}
