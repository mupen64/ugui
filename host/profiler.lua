--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

local love = rawget(_G, 'love')
local Profiler = {}
Profiler.__index = Profiler

local interval_ms = 1
local stack_depth = 128

local function cell(text)
    return tostring(text):gsub('[\r\n]', ' '):gsub('|', '\\|'):gsub('`', "'")
end

function Profiler.new(options)
    options = options or {}
    local backend = options.backend
    if backend == nil then
        local ok, result = pcall(require, 'jit.profile')
        backend = ok and result or false
    end
    return setmetatable({
        backend = backend,
        clock = options.clock or os.clock,
        wall_clock = options.wall_clock or function() return love.timer.getTime() end,
        heap = options.heap or function() return collectgarbage('count') end,
        active = false,
    }, Profiler)
end

function Profiler:sample_memory()
    if not self.active then return end
    local heap = self.heap()
    local delta = heap - self.heap_last
    self.heap_growth = self.heap_growth + math.max(0, delta)
    self.heap_falls = self.heap_falls + math.max(0, -delta)
    self.heap_peak = math.max(self.heap_peak, heap)
    self.heap_last = heap
    self.memory_samples = self.memory_samples + 1
end

function Profiler:start()
    if self.active then return nil, 'Profiling is already active.' end
    if not self.backend then return nil, 'Profiling requires a LuaJIT build with jit.profile support.' end
    self.rows, self.states, self.samples, self.truncated = {}, {}, 0, 0
    self.heap_start = self.heap()
    self.heap_last, self.heap_peak = self.heap_start, self.heap_start
    self.heap_growth, self.heap_falls, self.memory_samples = 0, 0, 1
    self.cpu_start, self.wall_start = self.clock(), self.wall_clock()
    local ok, err = pcall(self.backend.start, 'fi' .. interval_ms, function(thread, samples, state)
        self.samples = self.samples + samples
        self.states[state] = (self.states[state] or 0) + samples
        local stack = self.backend.dumpstack(thread, 'pFZ\n', stack_depth)
        local seen, depth = {}, 0
        for frame in stack:gmatch('([^\n]+)') do
            depth = depth + 1
            local row = self.rows[frame]
            if not row then
                row = {name = frame, total = 0, own = 0}
                self.rows[frame] = row
            end
            if not seen[frame] then row.total = row.total + samples end
            if depth == 1 then row.own = row.own + samples end
            seen[frame] = true
        end
        if depth == 0 then
            local name = '(unresolved stack)'
            local row = self.rows[name] or {name = name, total = 0, own = 0}
            row.total, row.own = row.total + samples, row.own + samples
            self.rows[name] = row
        elseif depth >= stack_depth then
            self.truncated = self.truncated + samples
        end
    end)
    if not ok then return nil, tostring(err) end
    self.active = true
    return true
end

function Profiler:stop()
    if not self.active then return nil, 'Profiling is not active.' end
    self.backend.stop()
    local cpu = math.max(0, self.clock() - self.cpu_start)
    local wall = math.max(0, self.wall_clock() - self.wall_start)
    self:sample_memory()
    self.active = false
    local lines = {'# Host profiling report', '', os.date('Captured: %Y-%m-%d %H:%M:%S'), '',
        '| Metric | Value |', '| --- | ---: |',
        string.format('| Elapsed wall time | %.3f s |', wall),
        string.format('| Process CPU time | %.3f s |', cpu),
        string.format('| CPU samples | %d |', self.samples),
        string.format('| Sampling interval | %d ms |', interval_ms),
        string.format('| Samples at stack depth limit (%d) | %d |', stack_depth, self.truncated),
        '', '## Lua memory pressure', '', '| Metric | KiB |', '| --- | ---: |',
        string.format('| Heap at start | %.2f |', self.heap_start),
        string.format('| Heap at stop | %.2f |', self.heap_last),
        string.format('| Peak observed heap | %.2f |', self.heap_peak),
        string.format('| Net heap change | %+.2f |', self.heap_last - self.heap_start),
        string.format('| Sum of observed heap increases | %.2f |', self.heap_growth),
        string.format('| Sum of observed heap decreases | %.2f |', self.heap_falls),
        '', '## CPU by function', '',
        '| Function / source | Total CPU (ms, est.) | Self CPU (ms, est.) | Total % | Self % |',
        '| --- | ---: | ---: | ---: | ---: |'}
    local rows = {}
    for _, row in pairs(self.rows) do rows[#rows + 1] = row end
    table.sort(rows, function(a, b)
        if a.total ~= b.total then return a.total > b.total end
        if a.own ~= b.own then return a.own > b.own end
        return a.name < b.name
    end)
    local denominator = math.max(1, self.samples)
    for _, row in ipairs(rows) do
        lines[#lines + 1] = string.format('| %s | %.3f | %.3f | %.2f | %.2f |',
            cell(row.name), cpu * 1000 * row.total / denominator, cpu * 1000 * row.own / denominator,
            100 * row.total / denominator, 100 * row.own / denominator)
    end
    if self.samples == 0 then lines[#lines + 1] = '| No samples collected; capture a longer session. | 0 | 0 | 0 | 0 |' end
    lines[#lines + 1] = ''
    lines[#lines + 1] = '## VM activity'
    lines[#lines + 1] = ''
    lines[#lines + 1] = '| State | Samples | Share |'
    lines[#lines + 1] = '| --- | ---: | ---: |'
    local states = {N = 'JIT-compiled Lua', I = 'Interpreted Lua', C = 'Native / C', G = 'Garbage collector', J = 'JIT compiler'}
    for _, state in ipairs({'N', 'I', 'C', 'G', 'J'}) do
        local count = self.states[state] or 0
        lines[#lines + 1] = string.format('| %s | %d | %.2f%% |', states[state], count, 100 * count / denominator)
    end
    return table.concat(lines, '\n') .. '\n'
end

return Profiler
