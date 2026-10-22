local source_dir = love.filesystem.getSource():gsub('\\', '/')
if not source_dir:match('^/') and not source_dir:match('^%a:') then
    source_dir = love.filesystem.getWorkingDirectory():gsub('\\', '/') .. '/' .. source_dir
end
local repo_root = source_dir:gsub('/host/?$', '')
local demo_path = repo_root .. '/demos/demo.lua'
local base_path = repo_root .. '/demos/base.lua'
local graphics_build_path = repo_root .. '/build/breitbandgraphics-amalgamated.lua'
local ugui_build_path = repo_root .. '/build/ugui-amalgamated.lua'
local amalgamation_sources = {
    'src/BreitbandGraphics/breitbandgraphics.lua',
    'src/BreitbandGraphics/types.lua',
    'src/BreitbandGraphics/internal.lua',
    'src/BreitbandGraphics/core.lua',
    'src/BreitbandGraphics/epilogue.lua',
    'src/ugui/ugui.lua',
    'src/ugui/render.lua',
    'src/ugui/core.lua',
    'src/ugui/layout.lua',
    'src/ugui/flex.lua',
    'src/ugui/internal.lua',
    'src/ugui/helpers.lua',
    'src/ugui/validation.lua',
    'src/ugui/transitions.lua',
    'src/ugui/debug.lua',
    'src/ugui/controls/control.lua',
    'src/ugui/controls/panel.lua',
    'src/ugui/controls/label.lua',
    'src/ugui/controls/button.lua',
    'src/ugui/controls/toggle_button.lua',
    'src/ugui/controls/carrousel_button.lua',
    'src/ugui/controls/scrollbar.lua',
    'src/ugui/controls/listbox.lua',
    'src/ugui/controls/textbox.lua',
    'src/ugui/controls/combobox.lua',
    'src/ugui/controls/joystick.lua',
    'src/ugui/controls/colorpicker.lua',
    'src/ugui/controls/trackbar.lua',
    'src/ugui/controls/menu.lua',
    'src/ugui/controls/tabcontrol.lua',
    'src/ugui/controls/numberbox.lua',
    'src/ugui/controls/spinner.lua',
    'src/ugui/controls/window.lua',
    'src/ugui/controls/checkbox.lua',
    'src/ugui/epilogue.lua',
}
local hot_reload_poll_interval = 0.5
local hot_reload_stable_polls = 3
local PainterHost = dofile(source_dir .. '/painter.lua')
local profiler = dofile(source_dir .. '/profiler.lua').new()
local pending_profile_report
local profile_key_down = false
local host_title = 'ugui standalone host'
local callbacks = {paint = {}, key = {}, mouse = {}}
local callback_error = false
local reload_files
local keys_down = {}
local mouse_x, mouse_y = 0, 0
local current_window = {width = 960, height = 720}

local function set_host_title(title)
    host_title = title
    love.window.setTitle(title .. ' (hot reload on)' .. (profiler.active and ' [PROFILING - Ctrl+P to stop]' or ''))
end

local function save_profile_report()
    if not pending_profile_report then return true end
    local stem = source_dir .. '/host-' .. os.date('%Y%m%d-%H%M%S')
    local path, suffix = stem .. '.md', 1
    while true do
        local existing = io.open(path, 'rb')
        if not existing then break end
        existing:close()
        path = stem .. '-' .. suffix .. '.md'
        suffix = suffix + 1
    end
    local file, err = io.open(path, 'wb')
    if file then
        local ok, write_err = file:write(pending_profile_report)
        local close_ok, close_err = file:close()
        if ok and close_ok then
            pending_profile_report = nil
            print('Profile report saved: ' .. path)
            return true
        end
        err = write_err or close_err or 'write failed'
    end
    print('Could not save profile report: ' .. tostring(err) .. '. Press Ctrl+P to retry.')
    return false
end

local function stop_profiling()
    pending_profile_report = profiler:stop()
    set_host_title(host_title)
    save_profile_report()
end

local function toggle_profiling()
    if profiler.active then
        stop_profiling()
    elseif pending_profile_report then
        save_profile_report()
    else
        local ok, err = profiler:start()
        if ok then
            set_host_title(host_title)
            print('Profiling started. Press Ctrl+P to stop and save a Markdown report.')
        else
            print('Could not start profiling: ' .. tostring(err))
        end
    end
end

local function read_file_contents(path)
    local file = io.open(path, 'rb')
    if not file then return nil end
    local contents = file:read('*a')
    file:close()
    return contents
end

local function read_hot_reload_snapshot()
    local snapshot = {
        demo = read_file_contents(demo_path),
        base = read_file_contents(base_path),
        graphics = read_file_contents(graphics_build_path),
        ugui = read_file_contents(ugui_build_path),
        sources = {},
    }
    if not snapshot.demo or not snapshot.base then return nil end
    for i = 1, #amalgamation_sources do
        local contents = read_file_contents(repo_root .. '/' .. amalgamation_sources[i])
        if not contents then return nil end
        snapshot.sources[i] = contents
    end
    return snapshot
end

local function source_snapshots_equal(first, second)
    if not first or not second or #first ~= #second then return false end
    for i = 1, #first do
        if first[i] ~= second[i] then return false end
    end
    return true
end

local function snapshots_equal(first, second)
    return first and second
        and first.demo == second.demo
        and first.base == second.base
        and first.graphics == second.graphics
        and first.ugui == second.ugui
        and source_snapshots_equal(first.sources, second.sources)
end

local function rebuild_amalgamations()
    local windows = love.system.getOS() == 'Windows'
    local command
    if windows then
        command = 'cd /d "' .. repo_root .. '" && python build.py'
    else
        command = "cd '" .. repo_root:gsub("'", "'\\''") .. "' && python3 build.py"
    end
    local success, _, code = os.execute(command)
    if success == true or success == 0 then return true end
    print('Amalgamation rebuild failed: ' .. tostring(code or success))
    return false
end

local function reload_demo(snapshot)
    local previous_callbacks = {
        paint = callbacks.paint,
        key = callbacks.key,
        mouse = callbacks.mouse,
    }
    local previous_globals = {}
    local global_names = {'BreitbandGraphics', 'ugui', 'UIDProvider', 'begin_frame', 'end_frame', 'mouse_wheel'}
    for i = 1, #global_names do
        local name = global_names[i]
        previous_globals[name] = rawget(_G, name)
    end

    callbacks.paint, callbacks.key, callbacks.mouse = {}, {}, {}
    -- Execute exactly the files that passed the stability check, including nested dofile calls.
    reload_files = {
        [demo_path] = snapshot.demo,
        [base_path] = snapshot.base,
        [graphics_build_path] = snapshot.graphics,
        [ugui_build_path] = snapshot.ugui,
    }
    local ok, err = xpcall(function()
        BreitbandGraphics = dofile(graphics_build_path)
        dofile(demo_path)
    end, debug.traceback)
    reload_files = nil
    if ok then
        callback_error = false
        return true
    end

    callbacks.paint = previous_callbacks.paint
    callbacks.key = previous_callbacks.key
    callbacks.mouse = previous_callbacks.mouse
    for i = 1, #global_names do
        local name = global_names[i]
        rawset(_G, name, previous_globals[name])
    end
    print('Hot reload failed: ' .. tostring(err))
    set_host_title('ugui standalone host - reload failed')
    return false
end

local keycode_names = {
    up = 'SDLK_UP',
    down = 'SDLK_DOWN',
    left = 'SDLK_LEFT',
    right = 'SDLK_RIGHT',
    ['return'] = 'SDLK_RETURN',
    kpenter = 'SDLK_RETURN',
    backspace = 'SDLK_BACKSPACE',
    delete = 'SDLK_DELETE',
    pageup = 'SDLK_PAGEUP',
    pagedown = 'SDLK_PAGEDOWN',
    home = 'SDLK_HOME',
    ['end'] = 'SDLK_END',
    escape = 'SDLK_ESCAPE',
    tab = 'SDLK_TAB',
    space = 'SDLK_SPACE',
    insert = 'SDLK_INSERT',
}
local keycodes = {
    SDLK_UP = 1073741906,
    SDLK_DOWN = 1073741905,
    SDLK_LEFT = 1073741904,
    SDLK_RIGHT = 1073741903,
    SDLK_RETURN = 13,
    SDLK_BACKSPACE = 8,
    SDLK_DELETE = 127,
    SDLK_PAGEUP = 1073741899,
    SDLK_PAGEDOWN = 1073741902,
    SDLK_HOME = 1073741898,
    SDLK_END = 1073741901,
    SDLK_ESCAPE = 27,
    SDLK_TAB = 9,
    SDLK_SPACE = 32,
    SDLK_INSERT = 1073741897,
}
for letter = string.byte('A'), string.byte('Z') do keycodes['SDLK_' .. string.char(letter)] = letter end
for digit = 0, 9 do keycodes['SDLK_' .. digit] = string.byte(tostring(digit)) end

local function modifiers()
    return {
        ctrl = love.keyboard.isDown('lctrl', 'rctrl'),
        shift = love.keyboard.isDown('lshift', 'rshift'),
        alt = love.keyboard.isDown('lalt', 'ralt'),
        meta = love.keyboard.isDown('lgui', 'rgui'),
    }
end

local function report_callback_error(err)
    callback_error = true
    print('Demo callback failed: ' .. tostring(err))
    set_host_title('ugui standalone host - callback failed')
end

local function invoke(list, ...)
    if callback_error then return end
    local args = {...}
    local ok, err = xpcall(function()
        for i = 1, #list do list[i](unpack(args)) end
    end, debug.traceback)
    if not ok then report_callback_error(err) end
end

local function mouse_button_id(button)
    return type(button) == 'number' and button - 1 or button
end

local function key_args(key, pressed, repeated)
    local modifiers_now = modifiers()
    local name = keycode_names[key] or (key:match('^%a$') and ('SDLK_' .. key:upper()))
        or (key:match('^%d$') and ('SDLK_' .. key))
    return {
        keycode = key,
        keycode2 = name and keycodes[name] or nil,
        pressed = pressed,
        ['repeat'] = repeated or false,
        ctrl = modifiers_now.ctrl,
        shift = modifiers_now.shift,
        alt = modifiers_now.alt,
        meta = modifiers_now.meta,
    }
end

local function input_snapshot()
    local input = {xmouse = math.floor(mouse_x), ymouse = math.floor(mouse_y), ywmouse = 0}
    input.leftclick = love.mouse.isDown(1)
    input.middleclick = love.mouse.isDown(3)
    input.rightclick = love.mouse.isDown(2)
    for key, down in pairs(keys_down) do
        if down then
            if key:match('^%a$') then
                input[key:upper()] = true
            elseif key:match('^%d$') then
                input[key] = true
            else
                input[key] = true
            end
        end
    end
    local mods = modifiers()
    input.shift, input.control, input.alt = mods.shift, mods.ctrl, mods.alt
    return input
end

local function replace_plain(text, needle, replacement)
    local pieces, start = {}, 1
    while true do
        local first, last = text:find(needle, start, true)
        if not first then
            pieces[#pieces + 1] = text:sub(start)
            break
        end
        pieces[#pieces + 1] = text:sub(start, first - 1)
        pieces[#pieces + 1] = replacement
        start = last + 1
    end
    return table.concat(pieces)
end

local function adapt_color_float_checks(source)
    -- LuaJIT loses numeric subtypes. Prefer normalized colors when every channel
    -- fits [0, 1], including endpoint-only colors and fractional alpha.
    local channel_sets = {
        {'source[1]', 'source[2]', 'source[3]', 'source[4]'},
        {'source.r', 'source.g', 'source.b', 'source.a'},
        {'r', 'g', 'b', 'a'},
    }
    for _, channels in ipairs(channel_sets) do
        local float_checks, normalized_checks = {}, {}
        for i, channel in ipairs(channels) do
            if i <= 3 then
                float_checks[#float_checks + 1] = "math.type(" .. channel .. ") == 'float'"
            end
            normalized_checks[#normalized_checks + 1] = '(' .. channel .. ' == nil or (type('
                .. channel .. ") == 'number' and " .. channel .. ' >= 0 and ' .. channel .. ' <= 1))'
        end
        local original = table.concat(float_checks, ' or ')
        source = replace_plain(source, original,
            '(' .. original .. ' or (' .. table.concat(normalized_checks, ' and ') .. '))')
    end
    return source
end

local function load_compat_file(path)
    path = path:gsub('\\', '/')
    local source = reload_files and reload_files[path]
    if not source then
        local file, message = io.open(path, 'rb')
        assert(file, message)
        source = file:read('*a')
        file:close()
    end
    source = source:gsub('<const>', '')
    source = replace_plain(source, '((source >> 24) & 0xFF)', 'math.floor(source / 16777216) % 256')
    source = replace_plain(source, '((source >> 16) & 0xFF)', 'math.floor(source / 65536) % 256')
    source = replace_plain(source, '((source >> 8) & 0xFF)', 'math.floor(source / 256) % 256')
    source = replace_plain(source, '(source & 0xFF)', 'source % 256')
    source = adapt_color_float_checks(source)
    local chunk, err = loadstring(source, '@' .. path)
    assert(chunk, err)
    return chunk()
end

local function install_api()
    if math.atan(0, -1) == 0 then
        local atan, atan2 = math.atan, math.atan2
        math.atan = function(y, x)
            if x ~= nil then return atan2(y, x) end
            return atan(y)
        end
    end
    if not math.mininteger then math.mininteger = -9007199254740991 end
    if not math.maxinteger then math.maxinteger = 9007199254740991 end
    if not math.type then
        -- LuaJIT has no numeric subtypes; treat whole-number values as integers.
        math.type = function(value)
            if type(value) ~= 'number' then return nil end
            if value % 1 ~= 0 then return 'float' end
            return 'integer'
        end
    end
    if not math.tointeger then
        math.tointeger = function(value)
            if type(value) == 'number' and value % 1 == 0 then return value end
            return nil
        end
    end
    dofile = load_compat_file
    PainterHost.install()
    Mupen = {keycode = keycodes}
    emu = {
        atpaint = function(callback, unregister)
            if unregister then
                for i = #callbacks.paint, 1, -1 do if callbacks.paint[i] == callback then table.remove(callbacks.paint, i) end end
            else
                callbacks.paint[#callbacks.paint + 1] = callback
            end
        end,
        atkey = function(callback, unregister)
            if unregister then
                for i = #callbacks.key, 1, -1 do if callbacks.key[i] == callback then table.remove(callbacks.key, i) end end
            else
                callbacks.key[#callbacks.key + 1] = callback
            end
        end,
        atmouse = function(callback, unregister)
            if unregister then
                for i = #callbacks.mouse, 1, -1 do if callbacks.mouse[i] == callback then table.remove(callbacks.mouse, i) end end
            else
                callbacks.mouse[#callbacks.mouse + 1] = callback
            end
        end,
        atwindowmessage = function() end,
        console = print,
        statusbar = function(message) set_host_title('ugui - ' .. tostring(message)) end,
        getversion = function() return 'Love2D standalone host' end,
    }
    input = {
        get = input_snapshot,
        diff = function(current, previous)
            local result = {}
            for key, value in pairs(current) do if previous[key] ~= value then result[key] = value end end
            for key, value in pairs(previous) do if current[key] ~= value then result[key] = false end end
            return result
        end,
        prompt = function(_, placeholder) return placeholder or '' end,
        get_key_name_text = function(key) return tostring(key) end,
    }
    wgui = {
        info = function() return {width = current_window.width, height = current_window.height + 23} end,
    }
    clipboard = {
        get = function(kind) return kind == 'text' and love.system.getClipboardText() or nil end,
        get_content_type = function() return 'text' end,
        set = function(kind, text) if kind == 'text' then love.system.setClipboardText(text) end end,
        clear = function() love.system.setClipboardText('') end,
    }
end

local hot_reload_snapshot
local hot_reload_candidate
local hot_reload_failed_snapshot
local hot_reload_candidate_stable_polls = 0
local hot_reload_poll_elapsed = 0

function love.load()
    set_host_title('ugui standalone host')
    love.window.setMode(current_window.width, current_window.height, {resizable = true, minwidth = 640, minheight = 480, vsync = 1, stencil = 8})
    love.graphics.setLineStyle('smooth')
    install_api()

    local built = rebuild_amalgamations()
    local snapshot = read_hot_reload_snapshot()
    if built and snapshot and snapshot.graphics and snapshot.ugui then
        hot_reload_snapshot = snapshot
        if not reload_demo(snapshot) then hot_reload_failed_snapshot = snapshot end
    else
        hot_reload_failed_snapshot = snapshot
        print('Host startup failed: could not build or read demo files; waiting for changes.')
        set_host_title('ugui standalone host - reload failed')
    end
end

local function poll_hot_reload()
    local snapshot = read_hot_reload_snapshot()
    if not snapshot then
        hot_reload_candidate = nil
        hot_reload_candidate_stable_polls = 0
        return
    end
    if snapshots_equal(snapshot, hot_reload_snapshot) then
        hot_reload_candidate = nil
        hot_reload_candidate_stable_polls = 0
        return
    end

    if snapshots_equal(snapshot, hot_reload_candidate) then
        hot_reload_candidate_stable_polls = hot_reload_candidate_stable_polls + 1
    else
        hot_reload_candidate = snapshot
        hot_reload_candidate_stable_polls = 0
    end

    if hot_reload_candidate_stable_polls >= hot_reload_stable_polls then
        if not snapshots_equal(hot_reload_candidate, hot_reload_failed_snapshot) then
            local reload_snapshot = hot_reload_candidate
            local source_changed = not source_snapshots_equal(
                hot_reload_candidate.sources,
                hot_reload_snapshot and hot_reload_snapshot.sources
            )
            local needs_build = source_changed or not reload_snapshot.graphics or not reload_snapshot.ugui
            if needs_build then
                if rebuild_amalgamations() then
                    reload_snapshot = read_hot_reload_snapshot()
                    if reload_snapshot and (not reload_snapshot.graphics or not reload_snapshot.ugui) then
                        reload_snapshot = nil
                    end
                else
                    reload_snapshot = nil
                end
            end

            if reload_snapshot and needs_build
                and (not source_snapshots_equal(reload_snapshot.sources, hot_reload_candidate.sources)
                    or reload_snapshot.demo ~= hot_reload_candidate.demo
                    or reload_snapshot.base ~= hot_reload_candidate.base)
            then
                hot_reload_candidate = reload_snapshot
                hot_reload_candidate_stable_polls = 0
                return
            end

            if reload_snapshot then
                if reload_demo(reload_snapshot) then
                    hot_reload_snapshot = reload_snapshot
                    hot_reload_failed_snapshot = nil
                    set_host_title('ugui standalone host')
                else
                    hot_reload_failed_snapshot = reload_snapshot
                end
            else
                hot_reload_failed_snapshot = hot_reload_candidate
                set_host_title('ugui standalone host - reload failed')
            end
        end
        hot_reload_candidate = nil
        hot_reload_candidate_stable_polls = 0
    end
end

function love.update(dt)
    mouse_x, mouse_y = love.mouse.getPosition()
    current_window.width, current_window.height = love.graphics.getDimensions()

    hot_reload_poll_elapsed = hot_reload_poll_elapsed + (dt or 0)
    if hot_reload_poll_elapsed >= hot_reload_poll_interval then
        hot_reload_poll_elapsed = 0
        poll_hot_reload()
    end
    profiler:sample_memory()
end

function love.quit()
    if profiler.active then
        stop_profiling()
    elseif pending_profile_report then
        save_profile_report()
    end
end

function love.focus(focused)
    if focused then
        hot_reload_poll_elapsed = 0
        poll_hot_reload()
    end
end

function love.draw()
    if callback_error then return end
    local depth = love.graphics.getStackDepth()
    local canvas = love.graphics.getCanvas()
    love.graphics.push('all')
    local ok, err = xpcall(function()
        PainterHost.begin(function() invoke(callbacks.paint) end)
    end, debug.traceback)
    while love.graphics.getStackDepth() > depth do love.graphics.pop() end
    love.graphics.setCanvas(canvas)
    if not ok then report_callback_error(err) end
end

function love.keypressed(key, scancode, isrepeat)
    if key == 'p' and (profile_key_down or love.keyboard.isDown('lctrl', 'rctrl')) then
        profile_key_down = true
        if not isrepeat then toggle_profiling() end
        return
    end
    keys_down[key] = true
    local event = key_args(key, true, isrepeat)
    invoke(callbacks.key, event)
end

function love.keyreleased(key)
    if key == 'p' and profile_key_down then
        profile_key_down = false
        return
    end
    keys_down[key] = nil
    local event = key_args(key, false, false)
    invoke(callbacks.key, event)
end

function love.textinput(text)
    local mods = modifiers()
    local event = {text = text, pressed = true, ['repeat'] = false, ctrl = mods.ctrl, shift = mods.shift, alt = mods.alt, meta = mods.meta}
    invoke(callbacks.key, event)
end

function love.mousemoved(x, y)
    mouse_x, mouse_y = x, y
end

function love.mousepressed(x, y, button, istouch, presses)
    mouse_x, mouse_y = x, y
    local mods = modifiers()
    local event = {
        x = x,
        y = y,
        button = mouse_button_id(button),
        pressed = true,
        double_click = presses == 2,
        triple_click = presses >= 3,
        ctrl = mods.ctrl,
        alt = mods.alt,
        shift = mods.shift,
        meta = mods.meta,
    }
    invoke(callbacks.mouse, event)
end

function love.mousereleased(x, y, button)
    mouse_x, mouse_y = x, y
    local mods = modifiers()
    local event = {
        x = x,
        y = y,
        button = mouse_button_id(button),
        pressed = false,
        ctrl = mods.ctrl,
        alt = mods.alt,
        shift = mods.shift,
        meta = mods.meta,
    }
    invoke(callbacks.mouse, event)
end

function love.wheelmoved(x, y)
    local mods = modifiers()
    local event = {
        x = mouse_x,
        y = mouse_y,
        x_wheel = x,
        y_wheel = y,
        ctrl = mods.ctrl,
        alt = mods.alt,
        shift = mods.shift,
        meta = mods.meta,
    }
    invoke(callbacks.mouse, event)
end

function love.resize(width, height)
    current_window.width, current_window.height = width, height
end
