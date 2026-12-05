local M = {}

local block_header = "`Block Preview:`\n\n"
local backlinks_separator = "\n\n`...`\n\n---\n\n# Backlinks\n\n"

-- LSP lines and buffer slice starts are zero-based; stop is exclusive.
local function read_lines(path, start, stop)
  local buf = vim.fn.bufnr(path)
  if buf ~= -1 and vim.api.nvim_buf_is_loaded(buf) then
    return vim.api.nvim_buf_get_lines(buf, start, stop, false)
  end

  local file = io.open(path, "r")
  if not file then
    return {}
  end
  local lines = {}
  for i = 0, stop - 1 do
    local line = file:read("*l")
    if not line then
      break
    end
    if i >= start then
      lines[#lines + 1] = line:gsub("\r$", "")
    end
  end
  file:close()
  return lines
end

function M.hover(context)
  if context.before == 0 and context.after == 0 then
    return vim.lsp.buf.hover()
  end

  local api = vim.api
  local win = api.nvim_get_current_win()
  local buf = api.nvim_get_current_buf()
  local cursor = api.nvim_win_get_cursor(win)
  local tick = api.nvim_buf_get_changedtick(buf)
  local show = require("noice.lsp.hover").on_hover

  local function still_here()
    if api.nvim_get_current_win() ~= win or api.nvim_get_current_buf() ~= buf then
      return false
    end
    local now = api.nvim_win_get_cursor(win)
    return now[1] == cursor[1] and now[2] == cursor[2] and api.nvim_buf_get_changedtick(buf) == tick
  end

  vim.lsp.buf_request(buf, "textDocument/hover", function(client)
    return vim.lsp.util.make_position_params(win, client.offset_encoding)
  end, function(err, result, ctx)
    if not still_here() then
      return
    end
    local client = vim.lsp.get_client_by_id(ctx.client_id)
    local contents = result and result.contents
    local value = type(contents) == "table" and contents.kind == "markdown" and contents.value
    local separator = value and vim.startswith(value, block_header) and value:find(backlinks_separator, 1, true)
    if not (separator and client and client.name == "markdown_oxide") then
      return show(err, result, ctx)
    end

    -- Resolve the same link through the server rather than parsing the wikilink ourselves.
    local sent = client:request("textDocument/definition", ctx.params, function(def_err, locations)
      if not still_here() then
        return
      end
      local target = not def_err and locations and locations[1]
      if target and vim.startswith(target.uri, "file:") then
        local line = target.range.start.line
        local start = math.max(0, line - context.before)
        local lines = read_lines(vim.uri_to_fname(target.uri), start, line + context.after + 1)
        if #lines > line - start then
          contents.value = block_header .. table.concat(lines, "\n") .. value:sub(separator)
        end
      end
      show(err, result, ctx)
    end, buf)
    if not sent then
      show(err, result, ctx)
    end
  end)
end

return M
