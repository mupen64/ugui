--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

local source = debug.getinfo(1, 'S').source:sub(2):gsub('\\', '/')
local root = source:match('^(.*)/test/harness%.lua$') or '.'
local HeadlessHost = dofile(root .. '/test/headless_host.lua')
local Harness = {}

local function copy(value)
    if type(value) ~= 'table' then return value end
    local result = setmetatable({}, getmetatable(value))
    for key, item in pairs(value) do result[key] = copy(item) end
    return result
end

local function context()
    local env = HeadlessHost.new(root)
    local path = root .. '/build/ugui-amalgamated.lua'
    local chunk, message = loadfile(path, 't', env)
    assert(chunk, tostring(message) .. '\nBuild first: python build.py')
    local t = {env = env, host = env.host, ugui = chunk()}
    local mouse = {x = -1000, y = -1000}
    local core = {
        plaintext = true,
        text_antialiased = false,
        text_color = '#000000',
        font_size = 12,
        font_name = 'Headless monospace',
        icon_size = 12,
    }

    function t:frame(input, draw)
        if type(input) == 'function' then input, draw = {}, input end
        input = copy(input or {})
        assert(type(draw) == 'function', 'frame requires a placement callback')
        input.mouse_events = input.mouse_events or {}
        input.key_events = input.key_events or {}
        local last = input.mouse_events[#input.mouse_events]
        mouse = copy(input.mouse_position or (last and {x = last.x, y = last.y}) or mouse)
        input.mouse_position = copy(mouse)
        input.window_size = input.window_size or {x = 640, y = 480}
        input.scale = input.scale or 1
        self.host.begin_frame()
        self.host.reset_stats()
        self.ugui.begin_frame(input, copy(core))
        local results = table.pack(draw(self.ugui))
        self.ugui.end_frame()
        self.host.assert_balanced()
        return table.unpack(results, 1, results.n)
    end

    function t:down(x, y, button, options)
        return self.host.mouse_event(x, y, (button or 0) + 1, true, options)
    end

    function t:up(x, y, button, options)
        return self.host.mouse_event(x, y, (button or 0) + 1, false, options)
    end

    function t:click(x, y, button, options)
        return {self:down(x, y, button, options), self:up(x, y, button, options)}
    end

    function t:equal(actual, expected, message)
        assert(actual == expected, (message or 'values differ')
            .. ': expected ' .. tostring(expected) .. ', got ' .. tostring(actual))
    end

    return t
end

function Harness.suite(name)
    local cases = {}
    local suite = {}
    function suite.case(description, run)
        cases[#cases + 1] = {name = description, run = run}
    end

    function suite.run(filter)
        local passed, failed = 0, 0
        for _, case in ipairs(cases) do
            if not filter or case.name:find(filter, 1, true) then
                local ok, err = xpcall(function() case.run(context()) end, debug.traceback)
                if ok then
                    passed = passed + 1
                    print('PASS ' .. name .. ': ' .. case.name)
                else
                    failed = failed + 1
                    io.stderr:write('FAIL ' .. name .. ': ' .. case.name .. '\n' .. err .. '\n')
                end
            end
        end
        print(('%d passed, %d failed'):format(passed, failed))
        if passed + failed == 0 then io.stderr:write('No cases matched the filter.\n') end
        return failed == 0 and passed > 0
    end

    return suite
end

if arg and arg[0] and arg[0]:gsub('\\', '/') == source then
    if arg[1] == '--bench' then
        local Benchmark = dofile(root .. '/test/benchmark.lua')
        local args = {}
        for index = 2, #arg do args[#args + 1] = arg[index] end
        local ok, options = pcall(Benchmark.options, args)
        if not ok then
            io.stderr:write(tostring(options) .. '\n\n' .. Benchmark.usage .. '\n')
            os.exit(2)
        end
        if options.help then
            print(Benchmark.usage); os.exit(0)
        end
        os.exit(Benchmark.run(root, options) and 0 or 1)
    elseif arg[1] then
        io.stderr:write('Unknown option: ' .. arg[1] .. '\nUse --bench --help for benchmark options.\n')
        os.exit(2)
    end
    local windows = package.config:sub(1, 1) == '\\'
    local function quote(value)
        if windows then return '"' .. value:gsub('"', '""') .. '"' end
        return "'" .. value:gsub("'", "'\\''") .. "'"
    end
    local index = -1
    while arg[index - 1] do index = index - 1 end
    local executable = arg[index] or 'lua'
    local suites = {
        'core', 'button', 'carrousel_button', 'checkbox', 'colorpicker',
        'combobox', 'joystick', 'label', 'listbox', 'menu', 'numberbox',
        'scrollbar', 'spinner', 'tabcontrol', 'textbox', 'toggle_button',
        'trackbar', 'window', 'controls_uid', 'flex', 'scroll_bounds', 'benchmark_checks',
    }
    local passed, failed = 0, 0
    for _, name in ipairs(suites) do
        print('\nRunning ' .. name)
        io.stdout:flush()
        local command = quote(executable) .. ' ' .. quote(root .. '/test/' .. name .. '.lua')
        if windows then command = '"' .. command .. '"' end
        local ok = os.execute(command)
        if ok then
            passed = passed + 1
        else
            failed = failed + 1
            io.stderr:write('FAILED suite: ' .. name .. '\n')
        end
    end
    print(('\n%d suites passed, %d failed'):format(passed, failed))
    os.exit(failed == 0 and 0 or 1)
end

return Harness
