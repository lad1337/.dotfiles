-- Session picker with the previously used session on top, so cmd+k, enter
-- toggles between two sessions.
--
-- "Previous" is remembered here, from switches made through this picker. Rex's
-- focus_history API is not used: stepping through it moves focus, which left
-- copy, paste and copy mode acting on the wrong pane.

local previous -- session we last switched away from
local landed -- session we last switched to

rex.action({
  name = "session_pick",
  title = "Change Session (Previous First)…",
  category = "Session",
  keywords = "session switch picker previous last toggle",
  run = function(ctx)
    local current = ctx.session_id
    -- Switched some other way since the last pick: the session we knew is the best guess.
    if landed and landed ~= current then
      previous = landed
    end
    landed = current

    local list, err = rex.call("session.list")
    if not list then
      error("session_pick: " .. tostring(err))
    end

    local first, rest, last = {}, {}, {}
    for _, s in ipairs(list.sessions or {}) do
      local item = { id = s.session_id, title = s.label, icon = "terminal" }
      if s.session_id == current then
        item.detail = "current"
        last[#last + 1] = item
      elseif s.session_id == previous then
        item.detail = "previous"
        first[#first + 1] = item
      else
        rest[#rest + 1] = item
      end
    end
    local items = first
    for _, group in ipairs({ rest, last }) do
      for _, item in ipairs(group) do
        items[#items + 1] = item
      end
    end

    local choice, why, detail = rex.ui.pick({ title = "Change session", items = items })
    if not choice then
      if why == "cancelled" then
        return
      end
      error("session_pick: " .. tostring(why) .. (detail and (": " .. detail) or ""))
    end
    if choice ~= current then
      previous, landed = current, choice
      rex.client.queue("session.select", { session_id = choice })
    end
  end,
})
