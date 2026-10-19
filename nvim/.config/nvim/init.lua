--[[

=====================================================================
==================== READ THIS BEFORE CONTINUING ====================
=====================================================================
========                                    .-----.          ========
========         .----------------------.   | === |          ========
========         |.-""""""""""""""""""-.|   |-----|          ========
========         ||                    ||   | === |          ========
========         ||   KICKSTART.NVIM   ||   |-----|          ========
========         ||                    ||   | === |          ========
========         ||                    ||   |-----|          ========
========         ||:Tutor              ||   |:::::|          ========
========         |'-..................-'|   |____o|          ========
========         `"")----------------(""`   ___________      ========
========        /::::::::::|  |::::::::::\  \ no mouse \     ========
========       /:::========|  |==hjkl==:::\  \ required \    ========
========      '""""""""""""'  '""""""""""""'  '""""""""""'   ========
========                                                     ========
=====================================================================
=====================================================================

What is Kickstart?

  Kickstart.nvim is *not* a distribution.

  Kickstart.nvim is a starting point for your own configuration.
    The goal is that you can read every line of code, top-to-bottom, understand
    what your configuration is doing, and modify it to suit your needs.

    Once you've done that, you can start exploring, configuring and tinkering to
    make Neovim your own! That might mean leaving Kickstart just the way it is for a while
    or immediately breaking it into modular pieces. It's up to you!

    If you don't know anything about Lua, I recommend taking some time to read through
    a guide. One possible example which will only take 10-15 minutes:
      - https://learnxinyminutes.com/docs/lua/

    After understanding a bit more about Lua, you can use `:help lua-guide` as a
    reference for how Neovim integrates Lua.
    - :help lua-guide
    - (or HTML version): https://neovim.io/doc/user/lua-guide.html

Kickstart Guide:

  TODO: The very first thing you should do is to run the command `:Tutor` in Neovim.

    If you don't know what this means, type the following:
      - <escape key>
      - :
      - Tutor
      - <enter key>

    (If you already know the Neovim basics, you can skip this step.)

  Once you've completed that, you can continue working through **AND READING** the rest
  of the kickstart init.lua.

  Next, run AND READ `:help`.
    This will open up a help window with some basic information
    about reading, navigating and searching the builtin help documentation.

    This should be the first place you go to look when you're stuck or confused
    with something. It's one of my favorite Neovim features.

    MOST IMPORTANTLY, we provide a keymap "<space>sh" to [s]earch the [h]elp documentation,
    which is very useful when you're not exactly sure of what you're looking for.

  I have left several `:help X` comments throughout the init.lua
    These are hints about where to find more information about the relevant settings,
    plugins or Neovim features used in Kickstart.

   NOTE: Look for lines like this

    Throughout the file. These are for you, the reader, to help you understand what is happening.
    Feel free to delete them once you know what you're doing, but they should serve as a guide
    for when you are first encountering a few different constructs in your Neovim config.

If you experience any errors while trying to install kickstart, run `:checkhealth` for more info.

I hope you enjoy your Neovim journey,
- TJ

P.S. You can delete this when you're done too. It's your config now! :)
--]]

-- Set <space> as the leader key
-- See `:help mapleader`
--  NOTE: Must happen before plugins are loaded (otherwise wrong leader will be used)
vim.g.mapleader = ' '
vim.g.maplocalleader = ' '

-- Set to true if you have a Nerd Font installed and selected in the terminal
vim.g.have_nerd_font = false

-- No remote-host provider is used; disabling them skips the interpreter probe
-- at startup and the corresponding :checkhealth sections
vim.g.loaded_python3_provider = 0
vim.g.loaded_perl_provider = 0
vim.g.loaded_ruby_provider = 0
vim.g.loaded_node_provider = 0
vim.opt['tabstop'] = 4
vim.opt['shiftwidth'] = 4

-- [[ Setting options ]]
require 'options'

-- [[ Basic Keymaps ]]
require 'keymaps'

-- [[ Install `lazy.nvim` plugin manager ]]
require 'lazy-bootstrap'

-- [[ Configure and install plugins ]]
require 'lazy-plugins'

-- [[ Apply the persisted colorscheme ]]
--  must run after lazy.setup so the theme plugins are on the runtimepath
require('theme').setup()

-- [[ Unity file types and editor socket ]]
require('unity').setup()

-- Enable autoread and set up checking triggers
-- This allows neovim to detect changes in files made by other programs (like git, CLI tools)
-- 'checktime' checks for these changes.
vim.o.autoread = true
-- CursorHoldI is omitted: stat'ing the file every 'updatetime' of idle typing costs more
-- than it buys, and an external write mid-edit is picked up on the next focus or buffer switch.
vim.api.nvim_create_autocmd({ 'FocusGained', 'BufEnter', 'CursorHold' }, {
  group = vim.api.nvim_create_augroup('kickstart-autoread', { clear = true }),
  pattern = '*',
  callback = function()
    if vim.fn.mode() ~= 'c' then
      vim.cmd 'checktime'
    end
  end,
})

-- a clangd that isn't running yet reads the new compile database when it starts
local function restart_clangd()
  if #vim.lsp.get_clients { name = 'clangd' } > 0 then
    vim.cmd 'lsp restart clangd'
  end
end

vim.api.nvim_create_user_command('ClangdFix', function()
  -- clangd never reads a Makefile; bear records its real compile commands, -std included
  if vim.fn.filereadable 'Makefile' == 1 and vim.fn.executable 'bear' == 1 then
    vim.notify 'Running bear -- make -B...'
    -- -B rebuilds up-to-date targets too, so bear sees every compile command
    vim.system({ 'bear', '--', 'make', '-B' }, { text = true }, function(result)
      vim.schedule(function()
        if result.code ~= 0 then
          vim.notify('make failed; compile_commands.json may miss files:\n' .. result.stderr, vim.log.levels.WARN)
        end
        if vim.fn.filereadable 'compile_commands.json' == 1 then
          vim.notify 'Generated compile_commands.json'
          restart_clangd()
        end
      end)
    end)
    return
  end

  local scan = require 'plenary.scandir' -- Requires 'nvim-lua/plenary.nvim'
  local path = require 'plenary.path'

  -- 1. Find all folders containing .h files
  local dirs = scan.scan_dir('.', {
    hidden = false,
    only_dirs = true,
    respect_gitignore = true,
  })

  local flags = { '-Wall', '-Wextra', '-I.' } -- Default flags
  local identified_paths = {}

  -- 2. Add found directories to flags
  for _, dir in pairs(dirs) do
    local has_header = scan.scan_dir(dir, { depth = 1, search_pattern = '.*%.h$' })
    if #has_header > 0 then
      table.insert(flags, '-I' .. dir)
    end
  end

  -- 3. Write to compile_flags.txt
  local file = path:new 'compile_flags.txt'
  file:write(table.concat(flags, '\n'), 'w')

  print('Generated compile_flags.txt with ' .. #flags .. ' flags!')
  restart_clangd()
end, {})

-- The line beneath this is called `modeline`. See `:help modeline`
-- vim: ts=2 sts=2 sw=2 et
