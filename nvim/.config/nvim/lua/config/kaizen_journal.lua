local journal_dir = vim.fs.normalize(vim.env.KAIZEN_REPO or "~/kaizen")
journal_dir = vim.uv.fs_realpath(journal_dir) or journal_dir

local function has_content(lines, first, last)
  for i = first, last do
    if lines[i]:find("%S") then
      return true
    end
  end
  return false
end

local function sections(lines)
  local first = 1
  if lines[1] == "---" then
    first = 2
    while lines[first] and lines[first] ~= "---" and lines[first] ~= "..." do
      first = first + 1
    end
    if not lines[first] then
      return
    end
    first = first + 1
  end

  local root = { level = 0, finish = #lines, children = {} }
  local stack, fence = { root }, nil
  for i = first, #lines do
    local line = lines[i]
    local marks, suffix = line:match("^ ? ? ?(```+)(.*)$")
    if not marks then
      marks, suffix = line:match("^ ? ? ?(~~~+)(.*)$")
    end
    if fence then
      if marks and marks:sub(1, 1) == fence:sub(1, 1) and #marks >= #fence and not suffix:find("%S") then
        fence = nil
      end
    elseif marks and (marks:sub(1, 1) == "~" or not suffix:find("`", 1, true)) then
      fence = marks
    else
      local hashes, title = line:match("^ ? ? ?(#+)[ \t]+(.-)[ \t]*$")
      if hashes and #hashes <= 6 then
        local level = #hashes
        while stack[#stack].level >= level do
          local section = table.remove(stack)
          section.finish = i - 1
        end
        local children = stack[#stack].children
        local heading = hashes .. " " .. title:gsub("[ \t]+#+$", "")
        local section = { level = level, heading = heading, line = i, finish = #lines, children = {} }
        children[#children + 1] = section
        stack[#stack + 1] = section
      end
    end
  end
  if not fence then
    return root
  end
end

local function child(parent, heading)
  for _, section in ipairs(parent.children) do
    if section.heading == heading then
      return section
    end
  end
end

local function journal_section(lines, day)
  local root = sections(lines)
  return root and child(root, "## " .. day)
end

local function missing_sections(template, note, insertions)
  local row = note.finish
  for i = #template.children, 1, -1 do
    local wanted = template.children[i]
    local existing = child(note, wanted.heading)
    if existing then
      row = existing.line - 1
      missing_sections(wanted, existing, insertions)
    else
      local at_row = insertions[row]
      if not at_row then
        at_row = {}
        insertions[row] = at_row
      end
      at_row[#at_row + 1] = wanted
    end
  end
end

local function apply_template(buf, day)
  local lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
  local empty = not has_content(lines, 1, #lines)
  local note = not empty and journal_section(lines, day)
  if not empty and not note then
    return
  end
  local ok, template = pcall(vim.fn.readfile, vim.fs.joinpath(journal_dir, "templates", "note.md"))
  local outline = ok and sections(template)
  if not outline or #outline.children == 0 then
    return
  end

  if empty then
    local created = os.date("!%Y-%m-%dT%H:%M:%SZ")
    local initial = { "---", "title: " .. day, "date: " .. created, "---", "", "## " .. day, "" }
    vim.list_extend(initial, template)
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, initial)
    -- Neovim otherwise marks changes made by its file-open hooks as unmodified.
    vim.bo[buf].modified = true
    return
  end

  local insertions = {}
  missing_sections(outline, note, insertions)
  -- Insert from the bottom so every row still refers to the original buffer.
  local rows = vim.tbl_keys(insertions)
  table.sort(rows, function(a, b)
    return a > b
  end)
  for _, row in ipairs(rows) do
    local additions, pending = {}, insertions[row]
    if lines[row] and lines[row]:find("%S") then
      additions[1] = ""
    end
    for i = #pending, 1, -1 do
      local section = pending[i]
      local finish = section.finish
      while finish > section.line and not template[finish]:find("%S") do
        finish = finish - 1
      end
      if i < #pending then
        additions[#additions + 1] = ""
      end
      vim.list_extend(additions, template, section.line, finish)
    end
    if lines[row + 1] and lines[row + 1]:find("%S") then
      additions[#additions + 1] = ""
    end
    vim.api.nvim_buf_set_lines(buf, row, row, false, additions)
  end
  if #rows > 0 then
    vim.bo[buf].modified = true
  end
end

local function journal_day(buf)
  local path = vim.api.nvim_buf_get_name(buf)
  if vim.fs.dirname(path) ~= journal_dir or not vim.bo[buf].modifiable or vim.bo[buf].readonly then
    return
  end
  local day = vim.fs.basename(path):match("^(%d%d%d%d%-%d%d%-%d%d)%.md$")
  if day then
    local stamp = os.time({
      year = tonumber(day:sub(1, 4)),
      month = tonumber(day:sub(6, 7)),
      day = tonumber(day:sub(9)),
    })
    if stamp and os.date("%Y-%m-%d", stamp) == day then
      return day
    end
  end
end

local function weather_slot(lines, day)
  local note = journal_section(lines, day)
  local log = note and child(note, "### log")
  local weather = log and child(log, "#### Daily Weather")
  if weather and not has_content(lines, weather.line + 1, weather.finish) then
    return weather
  end
end

local function fill_weather(buf, day)
  if day ~= os.date("%Y-%m-%d") or not weather_slot(vim.api.nvim_buf_get_lines(buf, 0, -1, false), day) then
    return
  end
  local executable = vim.fn.exepath("weather-cli")
  if executable == "" then
    return
  end
  local function insert_forecast(result)
    local output = vim.trim(result.stdout or "")
    if
      result.code ~= 0
      or output == ""
      or not vim.api.nvim_buf_is_loaded(buf)
      or day ~= os.date("%Y-%m-%d")
      or day ~= journal_day(buf)
    then
      return
    end

    -- The buffer may have changed while weather-cli was running.
    local lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
    local slot = weather_slot(lines, day)
    if not slot then
      return
    end
    local replacement = { "" }
    vim.list_extend(replacement, vim.split(output, "\n", { plain = true }))
    if slot.finish < #lines then
      replacement[#replacement + 1] = ""
    end
    vim.api.nvim_buf_set_lines(buf, slot.line, slot.finish, false, replacement)
  end
  vim.system({ executable }, { text = true, timeout = 8000 }, vim.schedule_wrap(insert_forecast))
end

vim.api.nvim_create_autocmd({ "BufNewFile", "BufReadPost" }, {
  group = vim.api.nvim_create_augroup("kaizen_journal", { clear = true }),
  pattern = "*.md",
  desc = "Apply the Kaizen journal template, then fill today's weather",
  callback = function(ev)
    local day = journal_day(ev.buf)
    if day then
      apply_template(ev.buf, day)
      fill_weather(ev.buf, day)
    end
  end,
})
