--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

local Benchmark = {}

Benchmark.usage = [[Usage: lua test/harness.lua --bench [options]
  --only stress1|stress2  Run one workload (default: both)
  --warmup N             Untimed warmup frames (default: 10, minimum: 1)
  --samples N            Timed batches (default: 7, minimum: 3)
  --frames N             Frames per batch (default: 10, minimum: 1)
  --help                 Show this help
Build first: python build.py]]

function Benchmark.options(args)
    local options = {warmup = 10, samples = 7, frames = 10}
    local index = 1
    while index <= #args do
        local flag = args[index]
        if flag == '--help' then
            options.help = true
        elseif flag == '--only' then
            index = index + 1
            local name = args[index]
            assert(name == 'stress1' or name == 'stress2', '--only must be stress1 or stress2')
            options.only = name
        elseif flag == '--warmup' or flag == '--samples' or flag == '--frames' then
            index = index + 1
            local value = tonumber(args[index])
            local minimum = flag == '--samples' and 3 or 1
            assert(value and value < math.huge and value % 1 == 0 and value >= minimum,
                flag .. ' requires an integer >= ' .. minimum)
            options[flag:sub(3)] = value
        else
            error('Unknown benchmark option: ' .. tostring(flag))
        end
        index = index + 1
    end
    return options
end

function Benchmark.summarize(values)
    assert(#values > 0, 'no timing samples')
    local sorted, sum = {}, 0
    for i, value in ipairs(values) do
        assert(value >= 0 and value < math.huge, 'invalid timing sample')
        sorted[i], sum = value, sum + value
    end
    table.sort(sorted)
    local count = #sorted
    local middle = math.floor(count / 2)
    local median = count % 2 == 0 and (sorted[middle] + sorted[middle + 1]) / 2 or sorted[middle + 1]
    return {
        min = sorted[1],
        median = median,
        p95 = sorted[math.ceil(count * 0.95)],
        max = sorted[count],
        mean = sum / count,
    }
end

local function run_workload(root, options, name)
    local HeadlessHost = dofile(root .. '/test/headless_host.lua')
    local workload = dofile(root .. '/test/' .. name .. '.lua')
    local env = HeadlessHost.new(root, {record_drawings = false})
    local chunk, message = loadfile(root .. '/build/ugui-amalgamated.lua', 't', env)
    assert(chunk, tostring(message) .. '\nBuild first: python build.py')
    local u, host = chunk(), env.host
    u.DEBUG = false
    local core = {
        plaintext = true,
        text_antialiased = false,
        text_color = '#000000',
        font_size = 12,
        font_name = 'Headless monospace',
        icon_size = 12,
    }

    local function frame(index, timed)
        host.begin_frame()
        host.reset_stats()
        local input = {
            mouse_position = {x = -1000, y = -1000},
            mouse_events = {},
            key_events = {},
            window_size = {x = 1280, y = 900},
            scale = 1,
        }
        local properties = {}
        for key, value in pairs(core) do properties[key] = value end
        local start = timed and os.clock()
        u.begin_frame(input, properties)
        workload.place(u, index)
        local placed = timed and os.clock()
        u.end_frame()
        local finished = timed and os.clock()
        host.assert_balanced()
        assert(not u.internal.frame_in_progress, 'frame did not finish')
        if timed then return finished - start, placed - start, finished - placed end
    end

    print('\n' .. workload.name .. ': ' .. workload.description)
    print(('  %d explicit controls; warming up %d frames'):format(workload.expected_controls, options.warmup))
    io.stdout:flush()
    for index = 1, options.warmup do frame((index - 1) % options.frames + 1, false) end
    workload.validate(u)
    collectgarbage('collect')
    local baseline_kib = collectgarbage('count')
    local total, placement, ending, raw = {}, {}, {}, {}
    for sample = 1, options.samples do
        collectgarbage('collect')
        local batch_total, batch_place, batch_end = 0, 0, 0
        for index = 1, options.frames do
            local elapsed, place, finish = frame(index, true)
            batch_total, batch_place, batch_end = batch_total + elapsed, batch_place + place, batch_end + finish
        end
        workload.validate(u)
        assert(host.stats.draw_calls > 0, 'benchmark did not render')
        total[sample] = batch_total * 1000 / options.frames
        placement[sample] = batch_place * 1000 / options.frames
        ending[sample] = batch_end * 1000 / options.frames
        raw[sample] = ('%.3f'):format(total[sample])
        io.stdout:write('.')
        io.stdout:flush()
    end
    collectgarbage('collect')
    local retained_kib = collectgarbage('count') - baseline_kib
    local result = Benchmark.summarize(total)
    assert(result.min > 0, 'timer resolution too low; increase --frames')
    print(('\n  CPU ms/frame: median %.3f | p95 %.3f | min %.3f | max %.3f | mean %.3f')
        :format(result.median, result.p95, result.min, result.max, result.mean))
    print(('  Median begin+placement %.3f ms | end_frame %.3f ms')
        :format(Benchmark.summarize(placement).median, Benchmark.summarize(ending).median))
    print('  Batch averages (ms/frame): ' .. table.concat(raw, ', '))
    print(('  Last-frame painter calls: %d | retained Lua heap change: %+.1f KiB')
        :format(host.stats.draw_calls, retained_kib))
    if result.max / result.min > 1.25 then
        print('  NOTE: >25% timing spread; close background workloads and rerun before comparing.')
    end
    if result.min * options.frames < 100 then
        print('  NOTE: batches below 100 ms; increase --frames for more stable comparisons.')
    end
    return result
end

function Benchmark.run(root, options)
    assert(collectgarbage('isrunning'), 'benchmarks require automatic garbage collection enabled')
    print(('ugui benchmark | %s | 1280x900 | DEBUG=false | %d samples x %d frames')
        :format(_VERSION, options.samples, options.frames))
    local failed = 0
    for _, name in ipairs(options.only and {options.only} or {'stress1', 'stress2'}) do
        local ok, err = xpcall(function() return run_workload(root, options, name) end, debug.traceback)
        if not ok then
            failed = failed + 1
            io.stderr:write('FAILED benchmark: ' .. name .. '\n' .. err .. '\n')
        end
    end
    return failed == 0
end

return Benchmark
