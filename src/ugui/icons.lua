--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

ugui.icons = {}

local icon_color = {r = 0, g = 0, b = 0, a = 1}

local function stroke_lines(p, lines, width)
    p:begin_path()
    for i = 1, #lines do
        local line = lines[i]
        p:line(line[1], line[2], line[3], line[4])
    end
    p:stroke(icon_color, {width = width or 6.4})
end

local arrow_left_image

function ugui.icons.arrow_left()
    if not arrow_left_image then
        local image = painter.new_image(64, 64)
        image:paint(function(p)
            p:begin_path()
            p:move_to(19.04, 32)
            p:line_to(44.96, 14.72)
            p:line_to(44.96, 49.28)
            p:close_path()
            p:fill(icon_color)
        end)
        arrow_left_image = image
    end
    return arrow_left_image
end

local arrow_right_image

function ugui.icons.arrow_right()
    if not arrow_right_image then
        local image = painter.new_image(64, 64)
        image:paint(function(p)
            p:begin_path()
            p:move_to(44.96, 32)
            p:line_to(19.04, 14.72)
            p:line_to(19.04, 49.28)
            p:close_path()
            p:fill(icon_color)
        end)
        arrow_right_image = image
    end
    return arrow_right_image
end

local arrow_up_image

function ugui.icons.arrow_up()
    if not arrow_up_image then
        local image = painter.new_image(64, 64)
        image:paint(function(p)
            p:begin_path()
            p:move_to(32, 19.04)
            p:line_to(49.28, 44.96)
            p:line_to(14.72, 44.96)
            p:close_path()
            p:fill(icon_color)
        end)
        arrow_up_image = image
    end
    return arrow_up_image
end

local arrow_down_image

function ugui.icons.arrow_down()
    if not arrow_down_image then
        local image = painter.new_image(64, 64)
        image:paint(function(p)
            p:begin_path()
            p:move_to(32, 44.96)
            p:line_to(49.28, 19.04)
            p:line_to(14.72, 19.04)
            p:close_path()
            p:fill(icon_color)
        end)
        arrow_down_image = image
    end
    return arrow_down_image
end

local checkmark_image

function ugui.icons.checkmark()
    if not checkmark_image then
        local image = painter.new_image(64, 64)
        image:paint(function(p)
            p:begin_path()
            p:move_to(6.4, 30.72)
            p:line_to(25.6, 48.64)
            p:line_to(57.6, 15.36)
            p:stroke(icon_color, {width = 4.608})
        end)
        checkmark_image = image
    end
    return checkmark_image
end

local hgrip_image

function ugui.icons.hgrip()
    if not hgrip_image then
        local image = painter.new_image(64, 64)
        image:paint(function(p)
            local lines = {}
            for i = -1, 1 do
                local x = 32 + i * 11.52
                lines[#lines + 1] = {x, 12.8, x, 51.2}
            end
            stroke_lines(p, lines)
        end)
        hgrip_image = image
    end
    return hgrip_image
end

local vgrip_image

function ugui.icons.vgrip()
    if not vgrip_image then
        local image = painter.new_image(64, 64)
        image:paint(function(p)
            local lines = {}
            for i = -1, 1 do
                local y = 32 + i * 11.52
                lines[#lines + 1] = {12.8, y, 51.2, y}
            end
            stroke_lines(p, lines)
        end)
        vgrip_image = image
    end
    return vgrip_image
end

local function draw_diagonal_arrow(p, direction_x, direction_y)
    local unit_x = direction_x / math.sqrt(2)
    local unit_y = direction_y / math.sqrt(2)
    local tip_x = 32 + unit_x * 23.04
    local tip_y = 32 + unit_y * 23.04
    local base_x = tip_x - unit_x * 17.92
    local base_y = tip_y - unit_y * 17.92
    local x1 = base_x - unit_y * 17.92
    local y1 = base_y + unit_x * 17.92
    local x2 = base_x + unit_y * 17.92
    local y2 = base_y - unit_x * 17.92
    local shift_x = 32 - (math.min(tip_x, x1, x2) + math.max(tip_x, x1, x2)) / 2
    local shift_y = 32 - (math.min(tip_y, y1, y2) + math.max(tip_y, y1, y2)) / 2
    p:begin_path()
    p:move_to(tip_x + shift_x, tip_y + shift_y)
    p:line_to(x1 + shift_x, y1 + shift_y)
    p:line_to(x2 + shift_x, y2 + shift_y)
    p:close_path()
    p:fill(icon_color)
end

local diagonal_grip_top_left_image

function ugui.icons.diagonal_grip_top_left()
    if not diagonal_grip_top_left_image then
        local image = painter.new_image(64, 64)
        image:paint(function(p)
            draw_diagonal_arrow(p, -1, -1)
        end)
        diagonal_grip_top_left_image = image
    end
    return diagonal_grip_top_left_image
end

local diagonal_grip_top_right_image

function ugui.icons.diagonal_grip_top_right()
    if not diagonal_grip_top_right_image then
        local image = painter.new_image(64, 64)
        image:paint(function(p)
            draw_diagonal_arrow(p, 1, -1)
        end)
        diagonal_grip_top_right_image = image
    end
    return diagonal_grip_top_right_image
end

local diagonal_grip_bottom_left_image

function ugui.icons.diagonal_grip_bottom_left()
    if not diagonal_grip_bottom_left_image then
        local image = painter.new_image(64, 64)
        image:paint(function(p)
            draw_diagonal_arrow(p, -1, 1)
        end)
        diagonal_grip_bottom_left_image = image
    end
    return diagonal_grip_bottom_left_image
end

local diagonal_grip_bottom_right_image

function ugui.icons.diagonal_grip_bottom_right()
    if not diagonal_grip_bottom_right_image then
        local image = painter.new_image(64, 64)
        image:paint(function(p)
            draw_diagonal_arrow(p, 1, 1)
        end)
        diagonal_grip_bottom_right_image = image
    end
    return diagonal_grip_bottom_right_image
end

local minimize_image

function ugui.icons.minimize()
    if not minimize_image then
        local image = painter.new_image(64, 64)
        image:paint(function(p)
            stroke_lines(p, {{11.52, 32, 52.48, 32}})
        end)
        minimize_image = image
    end
    return minimize_image
end

local maximize_image

function ugui.icons.maximize()
    if not maximize_image then
        local image = painter.new_image(64, 64)
        image:paint(function(p)
            p:begin_path()
            p:rect({x = 12.16, y = 12.16, w = 39.68, h = 39.68})
            p:stroke(icon_color, {width = 6.4})
        end)
        maximize_image = image
    end
    return maximize_image
end

local close_image

function ugui.icons.close()
    if not close_image then
        local image = painter.new_image(64, 64)
        image:paint(function(p)
            stroke_lines(p, {
                {12.8, 12.8, 51.2, 51.2},
                {51.2, 12.8, 12.8, 51.2},
            })
        end)
        close_image = image
    end
    return close_image
end
