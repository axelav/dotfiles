local journal_dir = vim.fs.normalize(vim.env.KAIZEN_REPO or "~/kaizen")
journal_dir = vim.uv.fs_realpath(journal_dir) or journal_dir

local function weather_slot(lines)
  local in_log, log_end
  for i, line in ipairs(lines) do
    if line == "#### Daily Weather" then
      for j = i + 1, #lines do
        local heading = lines[j]:match("^(#+)%s")
        if heading and #heading <= 4 then
          return i, j - 1, { "" }
        end
        if lines[j]:find("%S") then
          return
        end
      end
      return i, #lines, { "" }
    elseif line == "### log" then
      in_log = true
    elseif in_log and not log_end then
      local heading = line:match("^(#+)%s")
      if heading and #heading <= 3 then
        log_end = i - 1
      end
    end
  end

  -- Precreated notes can contain only the date heading.
  local finish = log_end or #lines
  local start = finish
  while start > 0 and not lines[start]:find("%S") do
    start = start - 1
  end
  if in_log then
    return start, finish, { "", "#### Daily Weather", "" }
  end
  return start, finish, { "", "### log", "", "#### Daily Weather", "" }
end

local function is_today(buf)
  return vim.api.nvim_buf_is_loaded(buf)
    and vim.api.nvim_buf_get_name(buf) == vim.fs.joinpath(journal_dir, os.date("%Y-%m-%d") .. ".md")
    and vim.bo[buf].modifiable
    and not vim.bo[buf].readonly
end

vim.api.nvim_create_autocmd("BufReadPost", {
  group = vim.api.nvim_create_augroup("kaizen_weather", { clear = true }),
  pattern = "*.md",
  desc = "Fill today's Kaizen journal weather",
  callback = function(ev)
    local buf = ev.buf
    if not is_today(buf) or not weather_slot(vim.api.nvim_buf_get_lines(buf, 0, -1, false)) then
      return
    end
    local executable = vim.fn.exepath("weather-cli")
    if executable == "" then
      return
    end
    vim.system({ executable }, { text = true, timeout = 8000 }, vim.schedule_wrap(function(result)
      local output = vim.trim(result.stdout or "")
      if result.code ~= 0 or output == "" or not is_today(buf) then
        return
      end

      -- The buffer may have changed while weather-cli was running.
      local lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
      local start, finish, replacement = weather_slot(lines)
      if not start then
        return
      end
      vim.list_extend(replacement, vim.split(output, "\n", { plain = true }))
      if finish < #lines then
        replacement[#replacement + 1] = ""
      end
      vim.api.nvim_buf_set_lines(buf, start, finish, false, replacement)
    end))
  end,
})
