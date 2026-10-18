--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

local source = debug.getinfo(1, 'S').source:sub(2):gsub('\\', '/')
local directory = source:match('^(.*)/') or 'test'
local root = directory:match('^(.*)/test$') or '.'
local suite = dofile(directory .. '/harness.lua').suite('benchmark_checks')
local Benchmark = dofile(directory .. '/benchmark.lua')

suite.case('options validate arguments and preserve defaults', function(t)
    local defaults = Benchmark.options({})
    t:equal(defaults.warmup, 10)
    t:equal(defaults.samples, 7)
    t:equal(defaults.frames, 10)
    local options = Benchmark.options({'--only', 'stress2', '--samples', '3', '--frames', '2', '--warmup', '1'})
    t:equal(options.only, 'stress2')
    t:equal(options.samples, 3)
    t:equal(options.frames, 2)
    t:equal(options.warmup, 1)
    for _, args in ipairs({
        {'--only'}, {'--only', 'unknown'}, {'--frames'}, {'--frames', '0'},
        {'--frames', '1.5'}, {'--frames', 'inf'}, {'--warmup', '-1'},
        {'--samples', '2'}, {'--unknown'},
    }) do
        assert(not pcall(Benchmark.options, args), 'accepted invalid arguments: ' .. table.concat(args, ' '))
    end
    assert(Benchmark.options({'--help'}).help)
end)

suite.case('statistics use median and nearest-rank p95 without mutating samples', function(t)
    local values = {5, 1, 4, 2, 3}
    local result = Benchmark.summarize(values)
    t:equal(result.min, 1)
    t:equal(result.median, 3)
    t:equal(result.p95, 5)
    t:equal(result.max, 5)
    t:equal(result.mean, 3)
    t:equal(values[1], 5)
    t:equal(Benchmark.summarize({4, 1, 3, 2}).median, 2.5)
    assert(not pcall(Benchmark.summarize, {}))
    assert(not pcall(Benchmark.summarize, {-1}))
end)

suite.case('drawing history can be disabled without suppressing rendering counters', function(t)
    local HeadlessHost = dofile(directory .. '/headless_host.lua')
    for _, enabled in ipairs({true, false}) do
        local env = HeadlessHost.new(root, {record_drawings = enabled})
        local p = env.painter.current()
        p:begin_path()
        p:rect({x = 0, y = 0, w = 10, h = 10})
        p:fill({r = 1, g = 0, b = 0, a = 1})
        assert(env.host.stats.draw_calls > 0)
        t:equal(#env.host.drawings > 0, enabled)
        env.host.assert_balanced()
    end
end)

local controls = {
    'button', 'carrousel_button', 'checkbox', 'colorpicker', 'combobox', 'joystick',
    'label', 'listbox', 'menu', 'numberbox', 'panel', 'scrollbar', 'spinner',
    'tabcontrol', 'textbox', 'toggle_button', 'trackbar', 'window',
}
for _, name in ipairs({'stress1', 'stress2'}) do
    suite.case(name .. ' has exact explicit counts and stable unique UIDs', function(t)
        local workload = dofile(directory .. '/' .. name .. '.lua')
        local mock = setmetatable({}, {__index = t.ugui})
        local seen, counts, count, max_depth, depth
        for _, control in ipairs(controls) do
            mock[control] = function(props, children)
                assert(not seen[props.uid], 'duplicate explicit UID ' .. props.uid)
                seen[props.uid] = true
                counts[control] = (counts[control] or 0) + 1
                count = count + 1
                if children then
                    depth = depth + 1
                    max_depth = math.max(depth, max_depth)
                    children()
                    depth = depth - 1
                end
            end
        end
        local first
        for _, frame in ipairs({0, 137}) do
            seen, counts, count, max_depth, depth = {}, {}, 0, 0, 0
            workload.place(mock, frame)
            t:equal(count, workload.expected_controls)
            assert(max_depth >= 11, 'missing ten-level nesting plus viewport')
            if first then
                for uid in pairs(first) do assert(seen[uid], 'unstable explicit UID') end
            end
            first = seen
            if name == 'stress1' then
                for _, control in ipairs(controls) do
                    t:equal(counts[control], control == 'panel' and 61 or 50, control)
                end
            else
                t:equal(counts.panel, 1501)
                t:equal(counts.label, 3051)
            end
        end
    end)
    suite.case(name .. ' completes real frames and validates arranged geometry', function(t)
        local workload = dofile(directory .. '/' .. name .. '.lua')
        for _, frame in ipairs({0, 137}) do
            t:frame({window_size = {x = 1280, y = 900}}, function(u) workload.place(u, frame) end)
            assert(workload.validate(t.ugui))
        end
    end)
end

os.exit(suite.run(arg and arg[1]) and 0 or 1)
