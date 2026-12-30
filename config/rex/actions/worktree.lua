-- Git worktrees, one Rex session each (like Supacode's worktree list).
-- New worktrees go to ~/.worktrees/<repo>/<name>; sessions are labelled <repo>/<name>.
local HOME = assert(os.getenv("HOME"), "HOME is not set")
local WORKTREE_ROOT = HOME .. "/.worktrees"

local function trim(s)
  return (s:gsub("^%s+", ""):gsub("%s+$", ""))
end

local function git(cwd, ...)
  local res, err = rex.exec({ "git", ... }, { cwd = cwd })
  if not res then
    return nil, err
  end
  if not res.ok then
    return nil, trim(res.stderr or "")
  end
  return trim(res.stdout or "")
end

-- The terminal reports its directory as an OSC 7 URL: file://host/percent%20encoded/path
local function block_cwd()
  local res, err = rex.block.call("com.superlogical.terminal", "pwd", {})
  if not res or not res.pwd or res.pwd == "" then
    return nil, err or "the pane has not reported a working directory"
  end
  local path = res.pwd:gsub("^file://[^/]*", "")
  return (path:gsub("%%(%x%x)", function(hex)
    return string.char(tonumber(hex, 16))
  end))
end

-- The main checkout of the focused pane's repo, also when the pane is inside a worktree.
local function current_repo()
  local cwd, err = block_cwd()
  if not cwd then
    error("worktree: " .. err)
  end
  local common = git(cwd, "rev-parse", "--path-format=absolute", "--git-common-dir")
  if not common then
    error("worktree: not a git repository: " .. cwd)
  end
  local root = common:gsub("/%.git$", "")
  return { root = root, name = root:match("([^/]+)$"):gsub("^%.", "") }
end

---@class Worktree
---@field path string
---@field branch? string
---@field name string Branch, or the directory name when detached.
---@field main boolean
---@field locked boolean
---@field lock_reason? string
---@field label string Session label.

---@return Worktree[]
local function list_worktrees(repo)
  local out, err = git(repo.root, "worktree", "list", "--porcelain")
  if not out then
    error("worktree: " .. err)
  end
  local trees, tree = {}, nil
  for line in (out .. "\n"):gmatch("(.-)\n") do
    local key, value = line:match("^(%S+)%s*(.*)$")
    if key == "worktree" then
      tree = { path = value, main = #trees == 0, locked = false }
      trees[#trees + 1] = tree
    elseif tree and key == "branch" then
      tree.branch = value:gsub("^refs/heads/", "")
    elseif tree and key == "locked" then
      tree.locked = true
      -- git quotes a reason that has special characters, C style
      local quoted = value:match('^"(.*)"$')
      tree.lock_reason = quoted and quoted:gsub("\\(.)", "%1") or value
    end
  end
  for _, t in ipairs(trees) do
    t.name = t.branch or t.path:match("([^/]+)$")
    t.label = t.main and repo.name or (repo.name .. "/" .. t.name)
  end
  return trees
end

local function find_session(label)
  local list = rex.call("session.list")
  for _, s in ipairs(list and list.sessions or {}) do
    if s.label == label then
      return s.session_id
    end
  end
end

-- Switch to the worktree's session, creating it when there is none.
local function open_session(tree)
  local session_id = find_session(tree.label)
  if not session_id then
    local session, err = rex.call("session.create", {
      label = tree.label,
      initial_windows = {
        {
          layout = rex.layout.block({
            flavor = "com.superlogical.terminal.shell",
            options = { cwd = tree.path },
          }),
        },
      },
    })
    if not session then
      error("worktree: no session for " .. tree.path .. ": " .. tostring(err))
    end
    session_id = session.session_id
  end
  rex.client.queue("session.select", { session_id = session_id })
  return { path = tree.path, session_id = session_id }
end

local function find_tree(trees, name)
  for _, t in ipairs(trees) do
    if t.name == name or t.path == name then
      return t
    end
  end
  error("worktree: no worktree named " .. name)
end

-- Returns nil when the person cancelled.
local function ask(fn, opts)
  local answer, why, detail = fn(opts)
  if answer == nil and why ~= "cancelled" then
    error("worktree: " .. tostring(why) .. (detail and (": " .. detail) or ""))
  end
  return answer
end

local function pick_tree(title, trees, extra)
  local items = extra or {}
  for _, t in ipairs(trees) do
    local detail = t.main and "main checkout" or (find_session(t.label) and "open" or nil)
    if t.locked then
      detail = (detail and (detail .. " · ") or "") .. "locked"
    end
    items[#items + 1] = {
      id = t.path,
      title = t.name,
      subtitle = (t.path:gsub("^" .. HOME:gsub("%p", "%%%0"), "~")),
      icon = "branch",
      detail = detail,
    }
  end
  return ask(rex.ui.pick, { title = title, items = items })
end

local function create(repo, name)
  name = trim(name)
  if name == "" then
    return
  end
  if not git(repo.root, "check-ref-format", "--branch", name) then
    error("worktree: not a valid branch name: " .. name)
  end
  local path = WORKTREE_ROOT .. "/" .. repo.name .. "/" .. name:gsub("/", "-")
  local ok, err
  if git(repo.root, "rev-parse", "--verify", "--quiet", "refs/heads/" .. name) then
    ok, err = git(repo.root, "worktree", "add", path, name)
  else
    git(repo.root, "fetch", "origin")
    local base = git(repo.root, "symbolic-ref", "--short", "refs/remotes/origin/HEAD")
    -- Tracking makes `git pull` follow the default branch; push.default=current keeps pushes on the branch's own name.
    ok, err = git(repo.root, "worktree", "add", base and "--track" or "--no-track", "-b", name, path, base or "HEAD")
  end
  if not ok then
    error("worktree: " .. err)
  end
  return open_session({ path = path, label = repo.name .. "/" .. name })
end

local function new_worktree(repo, name)
  name = name or ask(rex.ui.input, { title = "New worktree in " .. repo.name, placeholder = "branch name" })
  if name then
    return create(repo, name)
  end
end

rex.action({
  name = "worktree_new",
  title = "New Worktree…",
  description = "Create a git worktree of the current pane's repo and open it in a new session.",
  category = "Git",
  keywords = "git worktree branch session",
  args = { name = "string?" },
  run = function(_, args)
    return new_worktree(current_repo(), args.name)
  end,
})

local NEW = "\0new"

rex.action({
  name = "worktree_open",
  title = "Worktrees…",
  description = "Pick a worktree of the current pane's repo and switch to its session.",
  category = "Git",
  keywords = "git worktree branch session switch picker manager",
  args = { name = "string?" },
  run = function(_, args)
    local repo = current_repo()
    local trees = list_worktrees(repo)
    local choice = args.name
      or pick_tree("Worktrees of " .. repo.name, trees, {
        { id = NEW, title = "New worktree…", icon = "branch" },
      })
    if not choice then
      return
    end
    if choice == NEW then
      return new_worktree(repo)
    end
    return open_session(find_tree(trees, choice))
  end,
})

rex.action({
  name = "worktree_remove",
  title = "Remove Worktree…",
  description = "Remove a worktree of the current pane's repo. Keeps the branch.",
  category = "Git",
  keywords = "git worktree delete remove",
  args = { name = "string?", close_session = "boolean?" },
  run = function(_, args)
    local repo = current_repo()
    local trees = list_worktrees(repo)
    table.remove(trees, 1) -- the main checkout can't be removed

    local choice = args.name or pick_tree("Remove worktree of " .. repo.name, trees)
    if not choice then
      return
    end
    local tree = find_tree(trees, choice)
    local session_id = find_session(tree.label)

    local close = args.close_session
    local verb = tree.locked and "Unlock and remove" or "Remove"
    if not args.name then
      local items = {
        { id = "cancel", title = "Cancel" },
        { id = "remove", title = verb .. " " .. tree.name, subtitle = "The branch is kept." },
      }
      if session_id then
        items[#items + 1] = { id = "close", title = verb .. " " .. tree.name .. " and close its session" }
      end
      local answer = ask(rex.ui.pick, { title = "Remove " .. tree.path .. "?", items = items })
      if not answer or answer == "cancel" then
        return
      end
      close = answer == "close"
    end

    -- No --force, so git still refuses a worktree with uncommitted changes.
    -- A lock is lifted first and put back if the removal is refused.
    if tree.locked then
      local unlocked, why = git(repo.root, "worktree", "unlock", tree.path)
      if not unlocked then
        error("worktree: " .. why)
      end
    end
    local ok, err = git(repo.root, "worktree", "remove", tree.path)
    if not ok then
      if tree.locked then
        local relock = { "worktree", "lock", tree.path }
        if tree.lock_reason ~= "" then
          relock = { "worktree", "lock", "--reason", tree.lock_reason, tree.path }
        end
        git(repo.root, unpack(relock))
      end
      error("worktree: " .. err)
    end
    if close and session_id then
      -- Only a client attached to the session may destroy it: the app is, `rex do` is not.
      local done, why = rex.call("session.destroy", { session_id = session_id, undoable = true })
      if not done then
        error("worktree: removed " .. tree.path .. " but its session is still open: " .. tostring(why))
      end
    end
    return { removed = tree.path, closed_session = close and session_id or nil }
  end,
})
