-- Rex config, migrated from iTerm2 (Herdr and Ghostty had no key bindings to migrate).

-- iTerm2: profile Keyboard Map (overrides the GlobalKeyMap entries on the same keys)
rex.bind("cmd+left", "pane.send_key", { key = "ctrl+a" })        -- 0xf702-0x300000 hex 0x1
rex.bind("cmd+right", "pane.send_key", { key = "ctrl+e" })       -- 0xf703-0x300000 hex 0x5
rex.bind("delete", "pane.send_key", { key = "ctrl+d" })          -- 0xf728-0x0 hex 0x4
rex.bind("alt+backspace", "pane.send_key", { key = "alt+backspace" }) -- 0x7f-0x80000 hex 0x1b 0x7f
rex.bind("cmd+backspace", "pane.send_key", { key = "ctrl+u" })   -- 0x7f-0x100000 hex 0x15

-- iTerm2: GlobalKeyMap
rex.bind("shift+cmd+left", "client.tab.move", { direction = "backward" }) -- 0xf702-0x320000 action 33
rex.bind("shift+cmd+right", "client.tab.move", { direction = "forward" }) -- 0xf703-0x320000 action 34
