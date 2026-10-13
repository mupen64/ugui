--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

local source_path = debug.getinfo(1).source:sub(2):gsub('\\', '/')
local path_root = assert(source_path:match('^(.*)/demos/[^/]+$')) .. '/'
local test_root = assert(source_path:match('^(.*)/[^/]+$')) .. '/'


---@module "ugui"
ugui = dofile(path_root .. 'build/ugui-amalgamated.lua')

ugui.DEBUG = false

local key_events = {}
local mouse_events = {}

local uid_enumerator = 1

local function enum_next(count)
    local current = uid_enumerator
    uid_enumerator = uid_enumerator + (count or 1)
    return current
end

local allocated = {}

local function allocate_once(key, allocator)
    if not allocated[key] then allocated[key] = allocator(enum_next) end
    return allocated[key]
end

UIDProvider = {
    allocate_once = allocate_once,
}

---@param core_properties UguiCoreProperties
function begin_frame(core_properties)
    local window_size = wgui.info()

    local p = painter.current()
    p:clear({r = 253 / 255, g = 253 / 255, b = 253 / 255})

    local mup_input = input.get()
    local mouse_x = mup_input.xmouse
    local mouse_y = mup_input.ymouse
    local lmb_down = mup_input.leftclick
    ugui.begin_frame({
        mouse_position = {
            x = mouse_x,
            y = mouse_y,
        },
        wheel = mouse_wheel,
        is_primary_down = lmb_down,
        key_events = key_events,
        mouse_events = mouse_events,
        window_size = {
            x = window_size.width,
            y = window_size.height - 23,
        },
        shift = mup_input.shift,
    }, core_properties)
    mouse_wheel = 0
end

function end_frame()
    ugui.end_frame()
    key_events = {}
    mouse_events = {}
end

emu.atwindowmessage(function(_, msg_id, wparam, _)
    if msg_id == 522 then
        local scroll = math.floor(wparam / 65536)
        if scroll == 120 then
            mouse_wheel = 1
        elseif scroll == 65416 then
            mouse_wheel = -1
        end
    end
end)

emu.atkey(function(args)
    key_events[#key_events + 1] = args
end)

emu.atmouse(function(args)
    mouse_events[#mouse_events + 1] = args
end)
