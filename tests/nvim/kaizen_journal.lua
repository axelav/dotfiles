-- From the repo root: nvim --headless --clean -l tests/nvim/kaizen_journal.lua
local repo = vim.fs.dirname(vim.fs.dirname(vim.fs.dirname(vim.fs.abspath(arg[0]))))
local vault = vim.fn.tempname()
local template = { "### agenda", "", "### listening", "", "### log", "", "#### Daily Weather" }
vim.fn.mkdir(vault .. "/templates", "p")
vim.fn.writefile(template, vault .. "/templates/note.md")
vim.env.KAIZEN_REPO = vault
vim.opt.rtp:prepend(vim.fs.joinpath(repo, "nvim", ".config", "nvim"))
require("config.kaizen_journal")

local function open(day, contents)
  local path = vault .. "/" .. day .. ".md"
  if contents then
    vim.fn.writefile(contents, path)
  end
  vim.cmd.edit({ args = { path }, bang = true })
  return vim.api.nvim_buf_get_lines(0, 0, -1, false), path
end

local written = { "## 2001-01-01", "", "### listening", "", "- An entry" }
local opened = open("2001-01-01", written)
assert(vim.deep_equal(opened, written) and not vim.bo.modified, "restored a deliberately omitted heading")
print("Written note with no agenda: unchanged")

local layout = { "## 2001-01-02", "", "### listening" }
opened = open("2001-01-02", layout)
assert(vim.deep_equal(opened, layout) and not vim.bo.modified, "overrode a customized layout")
print("Note with an empty custom section: unchanged")

local stub = { "---", "title: 2001-01-03", "date: 2000-12-31T12:00:00Z", "---", "", "## 2001-01-03" }
local stub_path
opened, stub_path = open("2001-01-03", stub)
local expected = vim.list_extend(vim.list_extend(vim.deepcopy(stub), { "" }), template)
assert(vim.deep_equal(opened, expected) and vim.bo.modified, "did not seed the month stub")
assert(vim.deep_equal(vim.fn.readfile(stub_path), stub), "saved the template automatically")
vim.cmd.write()
opened = open("2001-01-03")
assert(vim.deep_equal(opened, expected) and not vim.bo.modified, "changed a templated note on reopen")
print("Month stub: filled once, original frontmatter preserved")

local new_path
opened, new_path = open("2001-01-04")
assert(opened[2] == "title: 2001-01-04" and opened[3]:match("^date: .+Z$"), "missing new journal frontmatter")
assert(vim.deep_equal(vim.list_slice(opened, 8), template) and vim.bo.modified, "did not seed a new journal")
assert(vim.fn.filereadable(new_path) == 0, "wrote a new journal without saving")
print("New journal: initialized in memory")

vim.cmd.bwipeout({ bang = true })
vim.fn.delete(vault, "rf")
