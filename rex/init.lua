-- iTerm2 key bindings ported to Rex.
-- Source: ~/Library/Preferences/com.googlecode.iterm2.plist
-- Only Keyboard Map entries are migrated; iTerm2 remains unchanged.
-- cmd+k retains Rex's default session picker.

-- Keyboard Map["0x68-0x40000-0x4-0x1"], Action 18.
rex.bind("ctrl+h", "pane.focus", { direction = "left" })
-- Keyboard Map["0x6a-0x40000-0x26-0x1"], Action 21.
rex.bind("ctrl+j", "pane.focus", { direction = "down" })
-- Keyboard Map["0x6b-0x140000-0x28-0x1"], Action 2.
rex.bind("ctrl+cmd+k", "pane.focus_previous")
-- Keyboard Map["0x6b-0x40000-0x28-0x1"], Action 20.
rex.bind("ctrl+k", "pane.focus", { direction = "up" })
-- Keyboard Map["0x6c-0x140000-0x25-0x1"], Action 0.
rex.bind("ctrl+cmd+l", "pane.focus_next")
-- Keyboard Map["0x6c-0x40000-0x25-0x1"], Action 19.
rex.bind("ctrl+l", "pane.focus", { direction = "right" })
-- Keyboard Map["0x7f-0x80000-0x33-0x1"], Action 11, Text "0x17".
rex.bind("alt+backspace", "pane.send_key", { key = "ctrl+w" })

-- Keyboard Map["0x7f-0x100000-0x33-0x1"], Action 11, Text "0x15":
-- cmd+backspace already clears shell input via Rex's default; no duplicate bind.
-- Action 10 escape sequences on alt+left and alt+right are not migrated.
-- Rex's existing word-navigation defaults remain on those keys.
-- Forward Alt+Space to the terminal (Neovim uses <M-Space> to leave terminal mode).
rex.bind("alt+space", "pane.send_key", { key = "alt+space" })

-- Project dashboard and tool launcher (see dashboard.lua).
require("dashboard")
