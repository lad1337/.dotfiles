-- Ghostty
rex.bind("alt+cmd+h", "pane.focus", { direction = "left" })
rex.bind("alt+cmd+j", "pane.focus", { direction = "down" })
rex.bind("alt+cmd+k", "pane.focus", { direction = "up" })
rex.bind("alt+cmd+l", "pane.focus", { direction = "right" })
rex.bind("cmd+r", "com.superlogical.terminal.clear")

-- iTerm2
rex.bind("cmd+right", "pane.focus_next")
rex.bind("cmd+left", "pane.focus_previous")
rex.bind("shift+cmd+right", "client.tab.move", { direction = "forward" })
rex.bind("shift+cmd+left", "client.tab.move", { direction = "backward" })

require("actions.worktree")
require("actions.session_pick")

rex.bind("shift+cmd+n", "worktree_new")
rex.bind("cmd+k", "session_pick")
rex.bind("shift+cmd+k", "session.switch")
rex.bind("cmd+`", "client.quick_terminal.toggle")
