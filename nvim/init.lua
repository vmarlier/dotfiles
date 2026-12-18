-----------------------------------
-- Maintainer: Valentin Marlier  --
-----------------------------------

require("config.bootstrap")

vim.g.mapleader = "," -- set leader key
vim.g.loaded_python3_provider = 0
vim.g.loaded_ruby_provider = 0
vim.g.loaded_node_provider = 0
vim.g.loaded_perl_provider = 0

-- require sub-modules - require order is important !
require('utils.index')
require('config.index')

require("utils.tab_title").setup()
require("utils.tabline").setup()
