local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not (vim.uv or vim.loop).fs_stat(lazypath) then
  local lazyrepo = "https://github.com/folke/lazy.nvim.git"
  local out = vim.fn.system({ "git", "clone", "--filter=blob:none", "--branch=stable", lazyrepo, lazypath })
  if vim.v.shell_error ~= 0 then
    vim.api.nvim_echo({
      { "Failed to clone lazy.nvim:\n", "ErrorMsg" },
      { out,                            "WarningMsg" },
      { "\nPress any key to exit..." },
    }, true, {})
    vim.fn.getchar()
    os.exit(1)
  end
end
vim.opt.rtp:prepend(lazypath)

require("lazy").setup({
  spec = {
    -- add LazyVim and import its plugins
    { "LazyVim/LazyVim", import = "lazyvim.plugins" },

    -- Colorscheme
    {
      "catppuccin/nvim",
      name = "catppuccin",
      priority = 1000,
      opts = {
        dim_inactive = {
          enabled = true,
          percentage = 0.15,
        },
        transparent_background = true,
      },
    },
    {
      "LazyVim/LazyVim",
      opts = {
        colorscheme = "catppuccin-frappe",
      },
    },

    -- Plugins
    {
      -- TODO: should this be using blink.cmp instead?
      "hrsh7th/nvim-cmp",
      -- NOTE: this seems useful but ended up being annoying as it overrode other completions
      -- dependencies = {
      --   "f3fora/cmp-spell",
      -- },
      opts = function(_, opts)
        local cmp = require("cmp")
        local compare = require("cmp.config.compare")

        -- Merge with existing opts
        opts.name = "nvim_lsp"
        opts.option = {
          markdown_oxide = {
            keyword_pattern = [[\(\k\| \|\/\|#\)\+]],
          },
        }

        opts.sorting = {
          priority_weight = 2,
          comparators = {
            -- Prioritize in order: event, file, keyword, reference
            function(entry1, entry2)
              local kind1 = entry1:get_kind()
              local kind2 = entry2:get_kind()
              local kinds = cmp.lsp.CompletionItemKind

              -- Define priority order (lower number = higher priority)
              local priority_map = {
                [kinds.Event] = 1, -- 23
                [kinds.File] = 2, -- 17
                [kinds.Keyword] = 3, -- 14
                [kinds.Reference] = 4, -- 18
              }

              local priority1 = priority_map[kind1] or 99
              local priority2 = priority_map[kind2] or 99

              if priority1 ~= priority2 then
                return priority1 < priority2
              end
            end,
            compare.offset,
            compare.exact,
            compare.sort_text,
            compare.score,
            compare.recently_used,
            compare.locality,
            compare.kind,
            compare.length,
            compare.order,
          },
        }

        -- Add spell completion source (disabled - was polluting suggestions)
        -- table.insert(opts.sources, { name = "spell", keyword_length = 3 })

        return opts
      end,
    },

    {
      -- friendly-snippets ships GFM alert snippets (Note/Tip/Important/Warning/Caution)
      -- under single-letter prefixes like "n"/"t"/"w"/"c", which fire constantly while typing.
      "hrsh7th/nvim-cmp",
      opts = function(_, opts)
        for _, source in ipairs(opts.sources) do
          if source.name == "snippets" then
            source.entry_filter = function(entry)
              local body = vim.tbl_get(entry.completion_item, "data", "body")
              return not (body and body:match("^> %[!%u+%]"))
            end
          end
        end
        return opts
      end,
    },

    {
      "nvim-treesitter/nvim-treesitter",
      opts = {
        ensure_installed = {
          "bash",
          "css",
          "gotmpl",
          "helm",
          "html",
          "javascript",
          "json",
          "lua",
          "luadoc",
          "luap",
          "markdown",
          "markdown_inline",
          "python",
          "query",
          "regex",
          "rust",
          "toml",
          "tsx",
          "typescript",
          "vim",
          "vimdoc",
          "yaml",
        },
      },
    },

    {
      "neovim/nvim-lspconfig",
      opts = {
        servers = {
          marksman = false,
          markdown_oxide = {
            -- Pin to the cargo-installed build so a local patched version is picked up
            -- instead of Mason's. Revert this once the upstream fix lands.
            cmd = { vim.fn.expand("~/.cargo/bin/markdown-oxide") },
            keys = {
              {
                "K",
                function()
                  require("config.markdown_oxide_hover").hover({ before = 0, after = 4 })
                end,
                desc = "Hover with block context",
                has = "hover",
              },
            },
            -- Ensure that dynamicRegistration is enabled! This allows the LS to take into account actions like the
            -- Create Unresolved File code action, resolving completions for unindexed code blocks, ...
            capabilities = {
              workspace = {
                didChangeWatchedFiles = {
                  dynamicRegistration = true,
                },
              },
            },
          },
          tsc = {
            mason = false,
          },
        },
      },
    },

    {
      "nvimdev/lspsaga.nvim",
      event = "LspAttach",
      dependencies = {
        "nvim-treesitter/nvim-treesitter",
        "nvim-tree/nvim-web-devicons",
      },
      opts = {
        -- LazyVim already provides these via noice/inc-rename
        lightbulb = { enable = false },
        symbol_in_winbar = { enable = false },
      },
      keys = {
        { "<leader>k", "<cmd>Lspsaga peek_definition<cr>", desc = "Peek definition (Lspsaga)" },
      },
    },

    {
      {
        "mason-org/mason.nvim",
        opts = {
          ensure_installed = {
            "eslint-lsp",
            "json-lsp",
            "lua-language-server",
            "markdown-oxide",
            "markdown-toc",
            "markdownlint-cli2",
            "prettier",
            "shfmt",
            "stylua",
          },
        },
      },
    },

    {
      "folke/noice.nvim",
      event = "VeryLazy",
      opts = {
        presets = {
          lsp_doc_border = true, -- add a border to hover docs and signature help
        },
        routes = {
          {
            filter = {
              event = "notify",
              find = "Conversion failed at step `identify`",
            },
            opts = { skip = true },
          },
        },

        views = {
          cmdline_popup = {
            border = {
              style = "none",
              padding = { 2, 3 },
            },
            filter_options = {},
            win_options = {
              winhighlight = "NormalFloat:NormalFloat,FloatBorder:FloatBorder",
            },
          },
        },
      },
    },

    {
      "folke/flash.nvim",
      event = "VeryLazy",
      ---@type Flash.Config
      opts = {
        modes = {
          search = {
            enabled = true,
            highlight = { backdrop = true },
          },
        },
      },
      keys = {
        -- Use 'f' for flash
        s = false,
        f = true,
        {
          "S",
          mode = { "n", "x", "o" },
          function()
            require("flash").treesitter()
          end,
          desc = "Flash Treesitter",
        },
      },
    },

    {
      "folke/snacks.nvim",
      opts = {
        image = {
          enabled = true,
        },
        terminal = {
          win = {
            height = 0.5, -- 50% of editor height for terminals
          },
        },
        lazygit = {
          win = {
            height = 0.9, -- Restore lazygit to 90% height
            width = 0.9,
          },
        },
        zen = {
          win = {
            width = 150,
          },
          toggles = {
            dim = false,
            git_signs = true,
            wrap = true,
            -- mini_diff_signs = false,
            -- diagnostics = false,
            inlay_hints = true,
          },
          show = {
            statusline = false,
          },
          on_open = function(win)
            -- Zoom inherits the Zen hooks, but already has its own badge.
            if win.opts.width == 0 then
              return
            end
            local text = "▍ zen "
            win.meta.zen_badge = Snacks.win({
              text = text,
              width = vim.api.nvim_strwidth(text),
              height = 1,
              row = 0,
              col = -1,
              zindex = win.opts.zindex + 1,
              border = "none",
              backdrop = false,
              enter = false,
              focusable = false,
              wo = { winhighlight = "NormalFloat:Comment" },
            })
          end,
          on_close = function(win)
            local badge = win.meta.zen_badge
            if badge then
              badge:close()
            end
          end,
        },
      },
    },

    {
      "ibhagwan/fzf-lua",
      opts = {
        defaults = {
          formatter = "path.filename_first",
          actions = {
            ["ctrl-y"] = function(selected)
              local content = selected[1]:match(":%d+:%d+:(.+)$") or selected[1]
              vim.fn.setreg("+", content)
              vim.notify("Yanked: " .. content)
            end,
          },
        },
        lsp = {
          async_or_timeout = 30000, -- 30 seconds timeout for LSP requests (default is 10000)
        },
      },
    },

    {
      "stevearc/oil.nvim",
      opts = {
        view_options = {
          show_hidden = true,
        },
      },
      config = function(_, opts)
        require("oil").setup(opts)

        local augroup = vim.api.nvim_create_augroup("OilOpenPreview", { clear = true })

        vim.api.nvim_create_autocmd("User", {
          pattern = "OilEnter",
          group = augroup,
          callback = function()
            vim.schedule(function()
              require("oil").open_preview()
            end)
          end,
        })
      end,
      dependencies = { { "nvim-mini/mini.icons", opts = {} } },
      lazy = false,
    },

    {
      "lewis6991/gitsigns.nvim",
      opts = {
        current_line_blame = true,
        current_line_blame_opts = {
          virt_text = true,
          virt_text_pos = "eol",
          delay = 500,
        },
      },
    },

    {
      "yorickpeterse/nvim-window",
      keys = {
        { "<leader>wj", "<cmd>lua require('nvim-window').pick()<cr>", desc = "Jump to window" },
      },
      config = true,
    },

    {
      "greggh/claude-code.nvim",
      dependencies = {
        "nvim-lua/plenary.nvim", -- Required for git operations
      },
      config = function()
        require("claude-code").setup()
      end,
    },

    -- Strikethrough (s):
    --   - Visual: Select text, then gsas
    --   - Normal: gsaiws (word), gsas$ (to end of line)
    --
    --   Bold (b):
    --   - Visual: Select text, then gsab
    --   - Normal: gsaiwb (word), gsab$ (to end of line)
    --
    --   Italic (i):
    --   - Visual: Select text, then gsai
    --   - Normal: gsaiwi (word), gsai$ (to end of line)
    --
    -- Wikilink (w):
    --   - Visual: Select text, then gsaw
    --   - Normal: gsaiww (word)
    --
    --   Delete/Replace:
    --   - Delete strikethrough: gsds
    --   - Delete bold: gsdb
    --   - Delete italic: gsdi
    --   - Delete wikilink: gsdw
    --   - Replace: gsrs<new>, gsrb<new>, gsri<new>
    --
    --   Quick reference:
    --   - gsa{motion}{char} - add surrounding
    --   - gsd{char} - delete surrounding
    --   - gsr{old}{new} - replace surrounding

    {
      "nvim-mini/mini.surround",
      opts = {
        custom_surroundings = {
          -- Strikethrough markdown
          s = {
            input = { "~~().-()~~" },
            output = { left = "~~", right = "~~" },
          },
          -- Bold markdown
          b = {
            input = { "%*%*().-()%*%*" },
            output = { left = "**", right = "**" },
          },
          -- Italic markdown
          i = {
            input = { "%_().-()%_" },
            output = { left = "_", right = "_" },
          },
          -- Inline code
          c = {
            input = { "`().-()'" },
            output = { left = "`", right = "`" },
          },

          -- Markdown link
          l = {
            input = { "%[().-()%]%(.-%)%" },
            output = {
              left = "[",
              right = "]()",
            },
          },
          -- Wikilink
          w = {
            input = { "%[%[().-()%]%]" },
            output = { left = "[[", right = "]]" },
          },
        },
      },
    },

    -- import/override with your plugins
    { import = "plugins" },
  },
  defaults = {
    -- By default, only LazyVim plugins will be lazy-loaded. Your custom plugins will load during startup.
    -- If you know what you're doing, you can set this to `true` to have all your custom plugins lazy-loaded by default.
    lazy = false,
    -- It's recommended to leave version=false for now, since a lot the plugin that support versioning,
    -- have outdated releases, which may break your Neovim install.
    version = false, -- always use the latest git commit
    -- version = "*", -- try installing the latest stable version for plugins that support semver
  },
  install = { colorscheme = { "tokyonight", "habamax" } },
  checker = {
    enabled = true, -- check for plugin updates periodically
    notify = false, -- notify on update
  }, -- automatically check for plugin updates
  ui = {
    border = "rounded",
  },
  performance = {
    rtp = {
      -- disable some rtp plugins
      disabled_plugins = {
        "gzip",
        -- "matchit",
        -- "matchparen",
        -- "netrwPlugin",
        "tarPlugin",
        "tohtml",
        "tutor",
        "zipPlugin",
      },
    },
  },
})
