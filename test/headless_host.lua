--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

-- Headless adapter for the real host painter; requires Lua 5.4 or newer.
-- Usage: local env = dofile('test/headless_host.lua').new(root)
--        local u = assert(loadfile(root .. '/build/ugui-amalgamated.lua', 't', env))()
-- Libraries are deliberately not loaded here. Each new() owns its painter,
-- graphics state, font cache, clipboard and globals (standard globals fall back).
local HeadlessHost = {}
local module_source = debug.getinfo(1, 'S').source:sub(2):gsub('\\', '/')
local default_root = module_source:match('^(.*)/test/headless_host%.lua$') or '.'

local function copy(value)
    if type(value) ~= 'table' then return value end
    local result = {}
    for key, item in pairs(value) do result[key] = copy(item) end
    return result
end

local function identity() return {1, 0, 0, 1, 0, 0} end

local function multiply(a, b)
    return {
        a[1] * b[1] + a[3] * b[2], a[2] * b[1] + a[4] * b[2],
        a[1] * b[3] + a[3] * b[4], a[2] * b[3] + a[4] * b[4],
        a[1] * b[5] + a[3] * b[6] + a[5], a[2] * b[5] + a[4] * b[6] + a[6],
    }
end

local function new_font(size)
    -- One Unicode codepoint occupies size * 0.6 units; no font files or locale.
    local advance = size * 0.6
    local function length(text)
        local _, count = text:gsub('[^\128-\191]', '')
        return count
    end
    local font = {}
    function font:getWidth(text)
        local width = 0
        for line in (text .. '\n'):gmatch('(.-)\n') do width = math.max(width, length(line) * advance) end
        return width
    end

    function font:getHeight() return size end

    function font:getAscent() return size * 0.8 end

    function font:getWrap(text, limit)
        -- Character wrapping is intentionally deterministic, not font/word dependent.
        local columns = math.max(1, math.floor(limit / advance))
        local lines, width = {}, 0
        for line in (text .. '\n'):gmatch('(.-)\n') do
            local pieces, count = {}, 0
            for character in line:gmatch('[%z\1-\127\194-\244][\128-\191]*') do
                pieces[#pieces + 1], count = character, count + 1
                if count == columns then
                    lines[#lines + 1] = table.concat(pieces)
                    width = math.max(width, count * advance)
                    pieces, count = {}, 0
                end
            end
            if count > 0 or line == '' then
                lines[#lines + 1] = table.concat(pieces)
                width = math.max(width, count * advance)
            end
        end
        return width, lines
    end

    return font
end

function HeadlessHost.new(root, options)
    root = root or default_root
    options = options or {}
    local env = setmetatable({}, {__index = _G})
    env._G = env
    env.math = copy(math)
    env.math.pow = math.pow or function(a, b) return a ^ b end
    local host = {stats = {calls = {}, draw_calls = 0}, drawings = {}}
    env.host = host
    local graphics, stack = {}, {}
    local canvas, next_canvas_id = nil, 0
    local resources = setmetatable({}, {__mode = 'k'})
    local function fresh_state()
        return {transform = identity(), color = {1, 1, 1, 1}, line_width = 1, line_style = 'smooth'}
    end
    local state = fresh_state()
    local function record(name, ...)
        host.stats.calls[name] = (host.stats.calls[name] or 0) + 1
        host.stats.draw_calls = host.stats.draw_calls + 1
        if options.record_drawings == false then return end
        host.drawings[#host.drawings + 1] = {
            kind = name,
            args = copy(table.pack(...)),
            transform = copy(state.transform),
            color = copy(state.color),
            scissor = copy(state.scissor),
            line_width = state.line_width,
            font_size = state.font_size,
            canvas = canvas and canvas.id or nil,
        }
    end
    function graphics.newFont(size)
        host.stats.calls.newFont = (host.stats.calls.newFont or 0) + 1
        return new_font(size)
    end

    function graphics.setFont(font)
        state.font, state.font_size = font, font:getHeight()
    end

    function graphics.setColor(r, g, b, a) state.color = {r, g, b, a == nil and 1 or a} end

    function graphics.setLineWidth(width) state.line_width = width end

    function graphics.setLineStyle(style) state.line_style = style end

    function graphics.push(mode)
        assert(mode == nil or mode == 'all' or mode == 'transform', 'unsupported graphics.push mode')
        stack[#stack + 1] = {mode = mode or 'transform', state = copy(state)}
    end

    function graphics.pop()
        local saved = table.remove(stack)
        assert(saved, 'headless graphics stack underflow')
        if saved.mode == 'all' then state = saved.state else state.transform = saved.state.transform end
    end

    function graphics.getStackDepth() return #stack end

    function graphics.origin() state.transform = identity() end

    function graphics.translate(x, y) state.transform = multiply(state.transform, {1, 0, 0, 1, x, y}) end

    function graphics.rotate(angle)
        local c, s = math.cos(angle), math.sin(angle)
        state.transform = multiply(state.transform, {c, s, -s, c, 0, 0})
    end

    function graphics.scale(x, y) state.transform = multiply(state.transform, {x, 0, 0, y or x, 0, 0}) end

    function graphics.transformPoint(x, y)
        local matrix = state.transform
        return matrix[1] * x + matrix[3] * y + matrix[5],
            matrix[2] * x + matrix[4] * y + matrix[6]
    end

    function graphics.getTransform()
        local matrix = copy(state.transform)
        return {getMatrix = function() return table.unpack(matrix) end}
    end

    function graphics.applyTransform(transform)
        state.transform = multiply(state.transform, {transform:getMatrix()})
    end

    function graphics.setScissor(x, y, w, h) state.scissor = x and {x, y, w, h} or nil end

    function graphics.intersectScissor(x, y, w, h)
        local old = state.scissor
        if old then
            local right, bottom = math.min(x + w, old[1] + old[3]), math.min(y + h, old[2] + old[4])
            x, y = math.max(x, old[1]), math.max(y, old[2])
            w, h = math.max(0, right - x), math.max(0, bottom - y)
        end
        graphics.setScissor(x, y, w, h)
    end

    function graphics.rectangle(...) record('rectangle', ...) end

    function graphics.ellipse(...) record('ellipse', ...) end

    function graphics.line(...) record('line', ...) end

    function graphics.polygon(...) record('polygon', ...) end

    function graphics.printf(...) record('printf', ...) end

    function graphics.clear(...) record('clear', ...) end

    function graphics.newMesh(vertices, mode, usage)
        return {vertices = copy(vertices), mode = mode, usage = usage}
    end

    function graphics.newCanvas(width, height)
        assert(type(width) == 'number' and width > 0 and width < math.huge and width % 1 == 0,
            'headless canvas width must be a positive integer')
        assert(type(height) == 'number' and height > 0 and height < math.huge and height % 1 == 0,
            'headless canvas height must be a positive integer')
        next_canvas_id = next_canvas_id + 1
        local texture = {id = next_canvas_id, width = width, height = height, filter = {'linear', 'linear'}}
        function texture:getWidth() return self.width end

        function texture:getHeight() return self.height end

        function texture:getDimensions() return self.width, self.height end

        function texture:typeOf(name)
            return name == 'Canvas' or name == 'Texture' or name == 'Drawable' or name == 'Object'
        end

        function texture:setFilter(min, mag)
            assert(not self.released, 'headless canvas has been released')
            assert((min == 'linear' or min == 'nearest') and (mag == nil or mag == 'linear' or mag == 'nearest'),
                'unsupported headless texture filter')
            self.filter = {min, mag or min}
        end

        function texture:release() self.released = true end

        resources[texture] = 'Canvas'
        host.stats.calls.newCanvas = (host.stats.calls.newCanvas or 0) + 1
        return texture
    end

    function graphics.getCanvas() return canvas end

    function graphics.setCanvas(target)
        if target and resources[target] ~= 'Canvas' then
            assert(type(target) == 'table' and target[1] and target[2] == nil,
                'headless host supports a single canvas target')
            target = target[1]
        end
        assert(target == nil or (resources[target] == 'Canvas' and not target.released),
            'invalid or released headless canvas target')
        canvas = target
    end

    function graphics.reset()
        state, canvas = fresh_state(), nil
    end

    function graphics.newQuad(x, y, w, h, texture_width, texture_height)
        assert(type(x) == 'number' and type(y) == 'number' and type(w) == 'number' and type(h) == 'number'
            and w > 0 and h > 0 and type(texture_width) == 'number' and texture_width > 0
            and type(texture_height) == 'number' and texture_height > 0, 'invalid headless quad dimensions')
        local quad = {x = x, y = y, w = w, h = h, texture_width = texture_width, texture_height = texture_height}
        resources[quad] = 'Quad'
        return quad
    end

    function graphics.draw(drawable, ...)
        if resources[drawable] == 'Canvas' then
            assert(not drawable.released, 'headless canvas has been released')
            assert(drawable ~= canvas, 'cannot draw a headless canvas onto itself')
            local quad = select(1, ...)
            assert(type(quad) ~= 'table' or resources[quad] == 'Quad', 'invalid headless draw quad')
        else
            assert(type(drawable) == 'table' and drawable.vertices,
                'headless graphics.draw only supports meshes and headless canvases')
        end
        record('draw', drawable, ...)
    end

    function graphics.stencil(callback, action, value, keep)
        record('stencil', action, value, keep)
        callback()
    end

    function graphics.setStencilTest(compare, value) state.stencil = compare and {compare, value} or nil end

    local function unsupported_asset()
        error('headless host does not load image assets', 2)
    end
    graphics.newImage = unsupported_asset
    env.love = {
        graphics = graphics,
        filesystem = {newFileData = unsupported_asset},
        math = {
            newTransform = function(x, y, angle, sx, sy)
                local c, s = math.cos(angle or 0), math.sin(angle or 0)
                local matrix = {c * (sx or 1), s * (sx or 1), -s * (sy or sx or 1), c * (sy or sx or 1), x or 0, y or 0}
                return {getMatrix = function() return table.unpack(matrix) end}
            end
        },
    }

    local clipboard_text = ''
    env.clipboard = {
        get = function(kind) return kind == 'text' and clipboard_text or nil end,
        get_content_type = function() return 'text' end,
        set = function(kind, text) if kind == 'text' then clipboard_text = text end end,
        clear = function() clipboard_text = '' end,
    }
    env.Mupen = {
        keycode = {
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
    }
    for letter = string.byte('A'), string.byte('Z') do env.Mupen.keycode['SDLK_' .. string.char(letter)] = letter end
    for digit = 0, 9 do env.Mupen.keycode['SDLK_' .. digit] = string.byte(tostring(digit)) end
    local key_names = {
        up = 'UP',
        down = 'DOWN',
        left = 'LEFT',
        right = 'RIGHT',
        ['return'] = 'RETURN',
        kpenter = 'RETURN',
        backspace = 'BACKSPACE',
        delete = 'DELETE',
        pageup = 'PAGEUP',
        pagedown = 'PAGEDOWN',
        home = 'HOME',
        ['end'] = 'END',
        escape = 'ESCAPE',
        tab = 'TAB',
        space = 'SPACE',
        insert = 'INSERT',
    }
    local function modifiers(options)
        options = options or {}
        return {
            ctrl = not not options.ctrl,
            shift = not not options.shift,
            alt = not not options.alt,
            meta = not not options.meta
        }
    end
    -- These construct host events only; ugui still processes all input itself.
    function host.key_event(key, pressed, options)
        options = options or {}
        local event = modifiers(options)
        local name = key_names[key] or (key:match('^%w$') and key:upper())
        event.keycode, event.keycode2 = key, name and env.Mupen.keycode['SDLK_' .. name] or nil
        event.pressed, event['repeat'] = pressed, options['repeat'] or false
        return event
    end

    -- Numeric buttons use Love's 1/2/3 convention, converted to host's 0/1/2.
    function host.mouse_event(x, y, button, pressed, options)
        options = options or {}
        local event = modifiers(options)
        event.x, event.y = x, y
        event.button = type(button) == 'number' and button - 1 or button
        event.pressed = pressed
        if pressed then
            event.double_click = options.presses == 2
            event.triple_click = (options.presses or 1) >= 3
        end
        return event
    end

    function host.wheel_event(x, y, x_wheel, y_wheel, options)
        local event = modifiers(options)
        event.x, event.y, event.x_wheel, event.y_wheel = x, y, x_wheel, y_wheel
        return event
    end

    local PainterHost = assert(loadfile(root .. '/host/painter.lua', 't', env))()
    PainterHost.install()
    local paint_thread
    function host.assert_balanced()
        assert(#stack == 0, 'unbalanced headless graphics stack: ' .. #stack)
        assert(#env.painter.current().stack == 0, 'unbalanced host painter save/restore stack')
        assert(state.scissor == nil, 'headless scissor was not restored')
        assert(state.stencil == nil, 'headless stencil test was not restored')
        assert(canvas == nil, 'headless canvas target was not restored')
        for i, expected in ipairs(identity()) do
            assert(math.abs(state.transform[i] - expected) < 1e-9, 'headless transform was not restored')
        end
        return true
    end

    function host.reset_stats()
        host.stats.calls, host.stats.draw_calls, host.drawings = {}, 0, {}
    end

    function host.begin_frame()
        if paint_thread then
            host.assert_balanced()
            local ok, message = coroutine.resume(paint_thread)
            assert(ok, message)
        end
        state = fresh_state()
        -- Suspend inside the real paint callback so painter.current() remains
        -- valid while the caller executes the actual ugui frame synchronously.
        paint_thread = coroutine.create(function()
            PainterHost.begin(function() coroutine.yield() end)
        end)
        local ok, message = coroutine.resume(paint_thread)
        assert(ok, message)
        return env.painter.current()
    end

    host.begin_frame()
    return env
end

return HeadlessHost
