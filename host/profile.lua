local selected_tab = os.getenv('UGUI_PROFILE_TAB')
if not selected_tab then return end

local output_path = assert(os.getenv('UGUI_PROFILE_OUTPUT'))
local warmup_seconds, profile_seconds = 5, 5
local sample_interval_ms = 2
local get_time = love.timer.getTime
local profiler
local warmup_started, profile_started
local tabs
local samples_by_function = {}

local function write_output(write)
    local file = assert(io.open(output_path, 'w'))
    write(file)
    assert(file:close())
end

return {
    select_tab = function(names)
        tabs = names
        if selected_tab == '--list' then return 1 end
        for i, name in ipairs(names) do
            if name == selected_tab then return i end
        end
        error('Unknown demo tab: ' .. selected_tab)
    end,
    start = function()
        assert(tabs, 'The demo did not register its tabs')
        if selected_tab == '--list' then
            write_output(function(file)
                assert(file:write(table.concat(tabs, '\n'), '\n'))
            end)
            love.event.quit()
            return
        end
        profiler = require('jit.profile')
        warmup_started = get_time()
    end,
    update = function()
        if not warmup_started then return end
        local now = get_time()
        if not profile_started then
            if now - warmup_started < warmup_seconds then return end
            profiler.start('fi' .. sample_interval_ms, function(thread, count, state)
                local name
                if state == 'G' then
                    name = '[Lua GC]'
                elseif state == 'J' then
                    name = '[JIT compiler]'
                else
                    name = profiler.dumpstack(thread, 'FZ', 1)
                    if name == '' then name = '[No Lua frame]' end
                end
                samples_by_function[name] = (samples_by_function[name] or 0) + count
            end)
            profile_started = now
        elseif now - profile_started >= profile_seconds then
            profiler.stop()
            warmup_started = nil
            write_output(function(file)
                assert(file:write(now - profile_started, '\n'))
                for name, count in pairs(samples_by_function) do
                    assert(file:write(count, '\t', name, '\n'))
                end
            end)
            love.event.quit()
        end
    end,
}
