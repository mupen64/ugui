--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

local path_root = debug.getinfo(1).source:sub(2):gsub('\\[^\\]+\\[^\\]+$', '\\') .. 'demos\\'
dofile(path_root .. 'base.lua')

local button_uid_count = ugui.registry.button.uids()
local UID = UIDProvider.allocate_once('StressTestDemo', function(enum_next)
    return {
        ButtonGrid = enum_next(button_uid_count * math.floor((wgui.info().width / 20) * (wgui.info().height / 20))),
    }
end)

emu.atpaint(function()
    begin_frame()
    local i = 0
    local size = wgui.info()
    local count = (size.width / 20) * (size.height / 20)
    for x = 1, size.width / 20, 1 do
        for y = 1, size.height / 20, 1 do
            local styler_mixin = i < count / 2 and {
                button = {
                    back = {
                        [1] = {r = 255, g = 0, b = 0},
                    },
                },
            } or nil

            ugui.button({
                uid = UID.ButtonGrid + (i - 1) * button_uid_count,
                rectangle = {
                    x = (x - 1) * 20,
                    y = (y - 1) * 20,
                    width = 20,
                    height = 20,
                },
                text = ':)',
                styler_mixin = styler_mixin,
            })
            i = i + 1
        end
    end

    end_frame()
end)
