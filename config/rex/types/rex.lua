---@meta
-- Hand-written from https://www.superlogical.com/rex/docs/reference/lua.md
-- (Rex ships no definitions). Extend it when the API grows.

---@class rex.Ctx
---@field session_id? string
---@field block_id? string
---@field client_id? string
---@field origin? "key"|"palette"|"api"|"script"|"cli"|"event"|"timer"
---@field server? string

---@class rex.KeyEvent
---@field keybinding string
---@field prefix? string[]

---@class rex.Binding
---@field key string
---@field mode? string
---@field action? string
---@field fn? fun(ctx: rex.Ctx, ev: rex.KeyEvent): boolean?
---@field args? table
---@field source string

---@class rex.Mode
---@field name string
---@field exclusive boolean
---@field source string

---@alias rex.ArgType "string"|"number"|"integer"|"boolean"|"object"|"array"|"any"|"string?"|"number?"|"integer?"|"boolean?"|"object?"|"array?"|"any?"

---@class rex.ActionSpec
---@field name string Lowercase letters, digits, and underscores.
---@field title string Shown in the command palette.
---@field run fun(ctx: rex.Ctx, args: table): any
---@field description? string
---@field category? string Defaults to `Actions`.
---@field keywords? string
---@field args? table<string, rex.ArgType>|table Argument types, or a JSON Schema.
---@field repeats? boolean Run again while the key is held.

---@alias rex.NoAnswer "cancelled"|"timeout"|"no_client"|"unsupported"|"busy"|"failed"

---@class rex.InputOpts
---@field title string
---@field placeholder? string
---@field value? string
---@field confirm? string
---@field timeout? number Seconds. Defaults to 300, at most 3600.

---@class rex.PickItem
---@field id string
---@field title? string
---@field subtitle? string
---@field icon? string
---@field detail? string
---@field selected? boolean Only with `multiple`.

---@class rex.PickOpts: rex.InputOpts
---@field items (string|rex.PickItem)[] At most 2,000.
---@field multiple? boolean The result is then a list of ids.
---@field allow_other? boolean Typed text comes back as `{ text = "..." }`.

---@class rex.ExecOpts
---@field cwd? string
---@field env? table<string, string|false>
---@field clear_env? boolean
---@field stdin? string
---@field timeout? number Seconds until SIGTERM, then SIGKILL two seconds later.
---@field stdout? boolean `false` discards the stream.
---@field stderr? boolean `false` discards the stream.
---@field text? boolean `false` keeps `\r\n` on Windows.

---@class rex.ExecResult
---@field code integer `-1` if a signal ended the command.
---@field signal? string
---@field stdout string
---@field stderr string
---@field timed_out boolean
---@field ok boolean `true` if `code` is 0 and the command didn't time out.

---@class rex.ExecStartOpts
---@field cwd? string
---@field env? table<string, string|false>
---@field clear_env? boolean
---@field stdin? string|boolean `true` keeps standard input open for `h:write`.
---@field timeout? number
---@field stdout? boolean|fun(chunk: string)
---@field stderr? boolean|fun(chunk: string)
---@field text? boolean
---@field detach? boolean Lets the command outlive the work that started it.

---@class rex.ExecHandle
---@field pid integer
local ExecHandle = {}
---@param seconds? number
---@return rex.ExecResult? result, string? err `nil, "timeout"` if `seconds` pass first.
function ExecHandle:wait(seconds) end
---@param data string
---@return true? ok, string? err
function ExecHandle:write(data) end
function ExecHandle:close_stdin() end
---@param signal? string|integer Defaults to `SIGTERM`.
function ExecHandle:kill(signal) end
---@return boolean
function ExecHandle:running() end

---@class rex.ExecSessionOpts
---@field cwd? string Defaults to the home directory.
---@field block? string|rex.Block Start in that terminal's working directory.
---@field env? table<string, string|false>
---@field interactive? boolean Also read the shell's interactive startup files.
---@field timeout? number Seconds. Defaults to 10.
---@field max_bytes? integer

---@class rex.ExecSessionResult
---@field code integer
---@field output string
---@field timed_out boolean
---@field truncated boolean
---@field ok boolean

---@class rex.Exec
---@overload fun(argv: string[], opts?: rex.ExecOpts): rex.ExecResult?, string?
local Exec = {}
--- Starts a command and returns a handle without waiting.
---@param argv string[]
---@param opts? rex.ExecStartOpts
---@return rex.ExecHandle? handle, string? err
function Exec.start(argv, opts) end
--- Runs a command on the session's host, in a terminal Rex creates and closes.
---@param argv string[]
---@param opts? rex.ExecSessionOpts
---@return rex.ExecSessionResult? result, string? err
function Exec.session(argv, opts) end

---@class rex.Layout: table

---@class rex.TerminalOptions
---@field command? string[] Without it, an interactive shell starts.
---@field shell? string `none` starts `command` directly.
---@field cwd? string
---@field initial_input? string
---@field exit? { on_completion: boolean }

---@class rex.LayoutBlockSpec
---@field flavor string Such as `com.superlogical.terminal.shell`.
---@field options? rex.TerminalOptions|table
---@field label? string

---@class rex.Block
---@field id string
---@field session_id string
---@field [string] fun(self: rex.Block, args?: table): table?, string?
local Block = {}
---@param args? table
---@return table? result, string? err
function Block:close(args) end
---@param ev table Such as `{ type = "paste", text = "hi" }`.
---@return boolean? delivered, string? err
function Block:event(ev) end
---@param name string
---@param args? table
---@return table? result, string? err
function Block:call(name, args) end

---@class rex.BlockApi
---@overload fun(target?: string, creator?: string): rex.Block?, string?
local BlockApi = {}
--- Calls a method on a block. `block_id` defaults to the current block.
--- Terminal methods (`com.superlogical.terminal`): format, process, pwd, title,
--- size, write, input, reset, clear, resize, set_theme, program_status, ports, …
---@param creator string
---@param method string
---@param args? table
---@return table? result, string? err
function BlockApi.call(creator, method, args) end

--- Session methods; `session_id` is filled in when left out.
--- `rex api describe session.<method>` shows arguments and results.
---@class rex.Session
---@field view fun(args?: table): table?, string?
---@field list_blocks fun(args?: table): table?, string?
---@field list_clients fun(args?: table): table?, string?
---@field describe_block fun(args: table): table?, string?
---@field new_window fun(args: table): table?, string?
---@field new_split fun(args: table): table?, string?
---@field new_block fun(args: table): table?, string?
---@field new_layer fun(args: table): table?, string?
---@field close_window fun(args: table): table?, string?
---@field close_layer fun(args: table): table?, string?
---@field move_block fun(args: table): table?, string?
---@field swap_blocks fun(args: table): table?, string?
---@field detach_block fun(args: table): table?, string?
---@field float_block fun(args: table): table?, string?
---@field zoom_block fun(args: table): table?, string?
---@field resize_pane fun(args: table): table?, string?
---@field resize_layer fun(args: table): table?, string?
---@field set_layer_state fun(args: table): table?, string?
---@field raise_layer fun(args: table): table?, string?
---@field lower_layer fun(args: table): table?, string?
---@field move_window fun(args: table): table?, string?
---@field focus_block fun(args: table): table?, string?
---@field focus_window fun(args: table): table?, string?
---@field focus_direction fun(args: table): table?, string?
---@field focus_next_pane fun(args?: table): table?, string?
---@field focus_previous_pane fun(args?: table): table?, string?
---@field focus_next_window fun(args?: table): table?, string?
---@field focus_previous_window fun(args?: table): table?, string?
---@field set_label fun(args: table): table?, string?
---@field set_window_label fun(args: table): table?, string?
---@field set_block_label fun(args: table): table?, string?
---@field own_block fun(args: table): table?, string?
---@field disown_block fun(args: table): table?, string?
---@field attach fun(args?: table): table?, string?
---@field detach fun(args?: table): table?, string?
---@field help fun(args?: table): table?, string?
---@field [string] fun(args?: table): table?, string?

--- Client methods such as `perform`, `inspect`, `set_label`.
---@class rex.Client
---@field perform fun(args: { action: string, args?: table, client_id?: string }): table?, string?
---@field [string] fun(args?: table): table?, string?
local Client = {}
--- Asks the client to perform one of its own actions, such as `pane.zoom`.
--- In an action, queued actions run in order after `run` returns.
---@param name string
---@param args? table
function Client.queue(name, args) end

---@class rex.Matcher
---@overload fun(opts?: { prefix?: string }): rex.Matcher

---@class rex.Timer
local Timer = {}
function Timer:cancel() end
---@return boolean
function Timer:active() end

---@class rex.Server
---@field session rex.Session
---@field block rex.BlockApi
---@field call fun(method: string, args?: table): table?, string?

---@class rex.HostSpec
---@field label string
---@field endpoints? string[]
---@field endpoint? string
---@field id? string
---@field icon? string

---@class rexlib
---@field session rex.Session
---@field client rex.Client
---@field block rex.BlockApi
---@field exec rex.Exec
---@field args table Scripts only.
---@field session_id string Scripts only.
---@field block_id? string Scripts only.
---@field client_id? string Scripts only.
rex = {}

--- Binds a key to an action by name, or to a function called as `fn(ctx, ev)`.
---@param key string A key, a sequence written with `>`, or either prefixed with `mode/`.
---@param action string|fun(ctx: rex.Ctx, ev: rex.KeyEvent): boolean?
---@param args? table
function rex.bind(key, action, args) end

--- Removes bindings of a key, a whole mode (`{ mode = name }`), or one binding.
---@param key string|rex.Binding|{ mode: string }
---@param target? string|function
---@return integer removed
function rex.unbind(key, target) end

---@param name string
---@param options? { exclusive?: boolean }
function rex.mode(name, options) end

---@param filter? { key?: string, mode?: string, action?: string }
---@return rex.Binding[]
function rex.bindings(filter) end

---@return rex.Mode[]
function rex.modes() end

--- Defines an action.
---@param spec rex.ActionSpec
function rex.action(spec) end

--- Runs an action and returns its result.
---@param name string
---@param args? table
---@return any result, string? err
function rex.invoke(name, args) end

rex.ui = {}

--- Asks for a line of text in the command palette. Only inside an action's `run`.
---@param opts rex.InputOpts
---@return string? text, rex.NoAnswer? reason, string? detail
function rex.ui.input(opts) end

--- Shows a list in the command palette and returns the chosen item's `id`.
---@param opts rex.PickOpts
---@return (string|string[]|{ text: string })? choice, rex.NoAnswer? reason, string? detail
function rex.ui.pick(opts) end

--- Calls any server method by its full name. Fills in no IDs.
---@param method string
---@param args? table
---@return table? result, string? err
function rex.call(method, args) end

rex.layout = {}

---@param spec rex.LayoutBlockSpec
---@return rex.Layout
function rex.layout.block(spec) end

---@param ratio number The share given to `a`, from 0 to 1.
---@param a rex.Layout
---@param b rex.Layout
---@return rex.Layout
function rex.layout.horizontal(ratio, a, b) end

---@param ratio number
---@param a rex.Layout
---@param b rex.Layout
---@return rex.Layout
function rex.layout.vertical(ratio, a, b) end

--- Scripts only.
---@param event string
---@param fn fun(ctx: rex.Ctx, ev: table)
function rex.on(event, fn) end

--- Scripts only.
---@param event string
---@param filter? table|fun(ev: table, ctx: rex.Ctx): boolean
---@param timeout? number
---@return table? ev, (rex.Ctx|string)? ctx_or_reason
function rex.wait(event, filter, timeout) end

--- Scripts only.
---@param seconds number
function rex.sleep(seconds) end

--- Scripts only.
---@param code? integer
function rex.stop(code) end

--- Declares another Rex server. Configuration file only.
---@param spec rex.HostSpec
function rex.host(spec) end

---@return string[]
function rex.servers() end

---@param label string
---@return rex.Server
function rex.server(label) end

--- Sets a dotted setting, such as `resume.trust.claude.dir`. Only at load.
---@param key string
---@param value boolean|number|string|table
function rex.set(key, value) end

rex.match = {}
---@type rex.Matcher
rex.match.uuid = nil
---@type rex.Matcher
rex.match.id = nil
---@type rex.Matcher
rex.match.name = nil
---@type rex.Matcher
rex.match.any = nil
---@param dir string
---@return rex.Matcher
function rex.match.under(dir) end

--- Scripts only.
---@param seconds number
---@param fn fun(ctx: rex.Ctx)
---@return rex.Timer
function rex.after(seconds, fn) end

--- Scripts only.
---@param seconds number
---@param fn fun(ctx: rex.Ctx)
---@return rex.Timer
function rex.every(seconds, fn) end

rex.json = {}

---@param value any
---@param opts? { indent?: boolean }
---@return string? text, string? err
function rex.json.encode(value, opts) end

---@param text string
---@return any value, string? err
function rex.json.decode(text) end

---@overload fun(message: string)
---@param level "debug"|"info"|"warn"|"error"
---@param message string
function rex.log(level, message) end
