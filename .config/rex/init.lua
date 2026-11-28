-- Rex configuration managed by ~/.dotfiles
-- Reload after editing: rex config check && rex config reload

-- Move focus between blocks with vim keys. The default alt+cmd+arrows
-- stay bound, so both work.
rex.bind("alt+cmd+h", "pane.focus.left")
rex.bind("alt+cmd+j", "pane.focus.down")
rex.bind("alt+cmd+k", "pane.focus.up")
rex.bind("alt+cmd+l", "pane.focus.right")

-- Move the focused block itself, mirroring the default alt+shift+cmd+arrows
rex.bind("alt+shift+cmd+h", "pane.move.left")
rex.bind("alt+shift+cmd+j", "pane.move.down")
rex.bind("alt+shift+cmd+k", "pane.move.up")
rex.bind("alt+shift+cmd+l", "pane.move.right")
