local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not vim.loop.fs_stat(lazypath) then
  vim.fn.system({ "git", "clone", "--filter=blob:none", "https://github.com/folke/lazy.nvim.git", "--branch=stable", lazypath })
end
vim.opt.rtp:prepend(lazypath)

require("lazy").setup({
  -- =========================
  -- [ 1. UI & COSMETICS ]
  -- =========================
  { 
    "goolord/alpha-nvim", 
    dependencies = { "nvim-tree/nvim-web-devicons" },
    config = function()
      require("config.splash")
    end
  },
  { 
    "nvim-lualine/lualine.nvim", 
    dependencies = { "nvim-tree/nvim-web-devicons" },
    opts = { options = { theme = 'dracula' } } 
  },
  { 
    "akinsho/bufferline.nvim", 
    version = "*", 
    dependencies = 'nvim-tree/nvim-web-devicons',
    config = function()
      require("bufferline").setup({
        options = {
          mode = "buffers",
          offsets = { { filetype = "NvimTree", text = "File Explorer", text_align = "left", separator = true } },
        }
      })
    end
  },
  { 
    "nvim-tree/nvim-tree.lua", 
    dependencies = { "nvim-tree/nvim-web-devicons" },
    config = function()
      require("config.filetree")
    end
  },
  { "akinsho/toggleterm.nvim", version = "*", config = true },

  -- =========================
  -- [ 2. EDITOR FEATURES ]
  -- =========================
  {
    "andweeb/presence.nvim",
    config = function()
      require("presence").setup({
        -- General options
        client_id           = "1466198480199618766", -- Discord application client id
        enable_line_number  = true,
        auto_update         = true,
        neovim_image_text   = "YukiVim", -- Text when hovering the logo
        main_image          = "file",               -- Can be "neovim" or "file"
        
        -- Rich Presence text config
        editing_text        = "Cooking in %s",        -- e.g., "Cooking in theme.lua"
        browsing_text       = "Browsing %s",
        file_explorer_text  = "Exploring %s",      -- e.g., "Exploring nvim-tree"
        git_commit_text     = "Committing changes",
        plugin_manager_text = "Managing plugins",
        reading_text        = "Reading %s",
        workspace_text      = "Working on %s",   -- The project name
        
        -- Override the 'Neovim' name to show your custom setup name
        -- buttons = {
        --   { label = "Get YukiVim", url = "https://github.com/yourusername/yukivim" },
        -- },
      })
    end
  },
  -- [ LATEX SUPPORT ]
  {
    "lervag/vimtex",
    lazy = false, 
    init = function()
      vim.g.vimtex_view_method = "zathura"
      vim.g.vimtex_compiler_method = "latexmk"
      -- Automatically open preview on file open
      vim.g.vimtex_view_automatic = 1
    end
  },
  { 
    "nvim-treesitter/nvim-treesitter", 
    lazy = false,
    build = ":TSUpdate",
    config = function()
      require("nvim-treesitter").setup()
      vim.api.nvim_create_autocmd("FileType", {
        pattern = { "python", "lua", "bash", "sh", "markdown", "vim", "c" },
        callback = function()
          pcall(vim.treesitter.start)
        end,
      })
    end
  },
  { "nvim-telescope/telescope.nvim", dependencies = { "nvim-lua/plenary.nvim" } },
  { "neovim/nvim-lspconfig" },
  { "williamboman/mason.nvim" },
  { "williamboman/mason-lspconfig.nvim" },
  { 
    "hrsh7th/nvim-cmp", 
    dependencies = { 
      "hrsh7th/cmp-nvim-lsp",
      "hrsh7th/cmp-buffer",
      "hrsh7th/cmp-path",
    } 
  },
  { 
    "linux-cultist/venv-selector.nvim", 
    dependencies = { "neovim/nvim-lspconfig", "nvim-telescope/telescope.nvim" },
    opts = { name = { "env", ".venv" }, auto_refresh = false }
  },

  -- =========================
  -- [ 3. AI & AUTOMATION ]
  -- =========================
  { 
    "Showwaiyan/antigravity.nvim",
    dependencies = { "nvim-lua/plenary.nvim" },
    cmd = { "AntigravityAsk", "AntigravitySelect", "AntigravityToggle", "AntigravityClose" },
    config = function()
      require("antigravity").setup({
        cmd = "agy",
        disable_links = false,
        ask = {
          split = "right",
          width = 0.4,
        },
      })
    end,
    keys = {
      { "<leader>aa", "<cmd>AntigravityAsk<cr>", desc = "Antigravity Ask" },
      { "<leader>aa", ":AntigravityAsk ", mode = "v", desc = "Antigravity Ask (Selection)" },
      { "<leader>as", "<cmd>AntigravitySelect<cr>", desc = "Antigravity Preset Action" },
      { "<leader>as", ":AntigravitySelect<cr>", mode = "v", desc = "Antigravity Preset Action (Selection)" },
      { "<leader>at", "<cmd>AntigravityToggle<cr>", desc = "Toggle Antigravity Split" },
    },
  },
}, {
  rocks = { enabled = false },
})
