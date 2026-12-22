-- Rex configuration managed by ~/.dotfiles
-- Reload after editing: rex config check && rex config reload

-- Windows are the task unit, moved between with a picker: rw-pick, an fzf
-- picker floating over the current window (see ~/.dotfiles/bin/rw-pick).
-- ~/.dotfiles is a fixed location, and the server's PATH does not include it.
rex.action{
  name = "pick_window",
  title = "Pick Window…",
  category = "Tab",
  keywords = "window tab picker switch jump recent mru rw-pick",
  run = function(ctx)
    local _, err = rex.session.new_layer{
      bounds = { 0.05, 0.1, 0.9, 0.8 },
      focus = true,
      layout = rex.layout.block{
        flavor = "com.superlogical.terminal.shell",
        options = { command = { os.getenv("HOME") .. "/.dotfiles/bin/rw-pick" } },
      },
    }
    if err ~= nil then error(err, 0) end
  end,
}
-- cmd+p is Go to Anything's default, which the Preview channel doesn't ship
rex.bind("cmd+p", "pick_window")

-- Use h/l for adjacent tabs and the picker for longer jumps.
rex.bind("alt+cmd+h", "client.tab.previous")
rex.bind("alt+cmd+l", "client.tab.next")

-- Keep j/k for vertical pane focus and alt+cmd+arrows for all directions.
rex.bind("alt+cmd+j", "pane.focus.down")
rex.bind("alt+cmd+k", "pane.focus.up")

-- Move the focused block itself, mirroring the default alt+shift+cmd+arrows
rex.bind("alt+shift+cmd+h", "pane.move.left")
rex.bind("alt+shift+cmd+j", "pane.move.down")
rex.bind("alt+shift+cmd+k", "pane.move.up")
rex.bind("alt+shift+cmd+l", "pane.move.right")
