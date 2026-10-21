local Painter = {}
local active_painter
local fonts = {}

local function font_for(style)
    local size = math.max(1, math.floor((style and style.size) or 12))
    local key = tostring(size) .. ':' .. tostring(style and style.weight or 400) .. ':' .. tostring(style and style.slant or 'normal')
    if not fonts[key] then
        fonts[key] = love.graphics.newFont(size)
    end
    return fonts[key]
end

local function color_components(color)
    if type(color) == 'string' then
        local hex = color:match('^#([%da-fA-F]+)$')
        if hex and (#hex == 6 or #hex == 8) then
            return tonumber(hex:sub(1, 2), 16) / 255,
                tonumber(hex:sub(3, 4), 16) / 255,
                tonumber(hex:sub(5, 6), 16) / 255,
                (#hex == 8 and tonumber(hex:sub(7, 8), 16) / 255 or 1)
        end
    end
    if type(color) == 'table' then
        return color.r or 0, color.g or 0, color.b or 0, color.a == nil and 1 or color.a
    end
    return 0, 0, 0, 1
end

local function rgba(color, alpha)
    local r, g, b, a = color_components(color)
    return r, g, b, a * alpha
end

local function normalized_rect(rect)
    local x2, y2 = rect.x + rect.w, rect.y + rect.h
    return {
        x = math.min(rect.x, x2),
        y = math.min(rect.y, y2),
        w = math.abs(rect.w),
        h = math.abs(rect.h),
    }
end

local function clip_transformed_rect(rect)
    local x1, y1 = love.graphics.transformPoint(rect.x, rect.y)
    local x2, y2 = love.graphics.transformPoint(rect.x + rect.w, rect.y)
    local x3, y3 = love.graphics.transformPoint(rect.x, rect.y + rect.h)
    local x4, y4 = love.graphics.transformPoint(rect.x + rect.w, rect.y + rect.h)
    local left, top = math.min(x1, x2, x3, x4), math.min(y1, y2, y3, y4)
    local right, bottom = math.max(x1, x2, x3, x4), math.max(y1, y2, y3, y4)
    love.graphics.intersectScissor(left, top, right - left, bottom - top)
end

local function points_on_circle(cx, cy, rx, ry, start_angle, end_angle, steps)
    local points = {}
    for i = 0, steps do
        local angle = start_angle + (end_angle - start_angle) * i / steps
        points[#points + 1] = cx + math.cos(angle) * rx
        points[#points + 1] = cy + math.sin(angle) * ry
    end
    return points
end

local function draw_shape(shape, mode)
    if shape.kind == 'text' then
        if mode ~= 'fill' then return end
        local style, rect = shape.style, shape.rect
        local text = shape.text or ''
        local wrap = style.wrap ~= 'none' and rect.w > 0
        local font_size = style.size or 12
        local fit_style = {size = font_size, weight = style.weight, slant = style.slant}
        local font = font_for(fit_style)

        local function layout_text()
            local lines = {}
            local width = 0
            if wrap then
                local wrapped_width
                wrapped_width, lines = font:getWrap(text, rect.w)
                width = wrapped_width
            else
                for line in (text .. '\n'):gmatch('(.-)\n') do
                    lines[#lines + 1] = line
                    width = math.max(width, font:getWidth(line))
                end
            end
            local line_height = font:getHeight() * (style.line_height or 1)
            return lines, width, #lines * line_height, line_height
        end

        local lines, text_width, text_height, line_height = layout_text()
        if style.fit then
            local width_scale = text_width > 0 and math.max(0, rect.w) / text_width or 1
            local height_scale = text_height > 0 and math.max(0, rect.h) / text_height or 1
            local scale = math.min(1, width_scale, height_scale)
            if scale < 1 then
                font_size = math.max(1, math.floor(font_size * scale))
                fit_style.size = font_size
                font = font_for(fit_style)
                lines, text_width, text_height, line_height = layout_text()
                while font_size > 1 and (text_width > rect.w or text_height > rect.h) do
                    font_size = font_size - 1
                    fit_style.size = font_size
                    font = font_for(fit_style)
                    lines, text_width, text_height, line_height = layout_text()
                end
            end
        end

        love.graphics.setFont(font)
        local y = rect.y
        if style.align_y == 'center' then
            y = y + (rect.h - text_height) / 2
        elseif style.align_y == 'bottom' then
            y = y + rect.h - text_height
        end
        if style.clip or style.overflow == 'clip' then
            love.graphics.push('all')
            clip_transformed_rect(rect)
        end
        love.graphics.setColor(rgba(shape.color, shape.alpha))
        for i = 1, #lines do
            love.graphics.printf(lines[i], rect.x, y + (i - 1) * line_height, rect.w,
                style.align_x == 'right' and 'right' or style.align_x == 'center' and 'center' or 'left')
        end
        if style.underline or style.strikethrough then
            love.graphics.setLineWidth(1)
            local line_y = style.underline and (y + text_height - 1) or (y + font:getHeight() * 0.55)
            love.graphics.line(rect.x, line_y, rect.x + math.min(rect.w, text_width), line_y)
        end
        if style.clip or style.overflow == 'clip' then love.graphics.pop() end
        return
    end

    love.graphics.setColor(rgba(shape.color, shape.alpha))
    if shape.kind == 'rect' then
        love.graphics.rectangle(mode, shape.x, shape.y, shape.w, shape.h)
    elseif shape.kind == 'round_rect' then
        love.graphics.rectangle(mode, shape.x, shape.y, shape.w, shape.h, shape.radius, shape.radius, 8)
    elseif shape.kind == 'ellipse' then
        love.graphics.ellipse(mode, shape.x + shape.w / 2, shape.y + shape.h / 2, math.abs(shape.w / 2), math.abs(shape.h / 2))
    elseif shape.kind == 'line' then
        love.graphics.line(shape.x1, shape.y1, shape.x2, shape.y2)
    elseif shape.kind == 'polyline' then
        if mode == 'fill' and #shape.points >= 6 then
            love.graphics.polygon('fill', shape.points)
        elseif #shape.points >= 4 then
            love.graphics.line(shape.points)
        end
    elseif shape.kind == 'polygon' then
        if #shape.points >= 6 then love.graphics.polygon(mode, shape.points) end
    end
end

local function stroke_points(shape)
    if shape.kind == 'line' then
        return {shape.x1, shape.y1, shape.x2, shape.y2}
    elseif shape.kind == 'polyline' then
        return shape.points
    elseif shape.kind == 'polygon' then
        local points = {}
        for i = 1, #shape.points do points[i] = shape.points[i] end
        if #points >= 4 and (points[1] ~= points[#points - 1] or points[2] ~= points[#points]) then
            points[#points + 1] = points[1]
            points[#points + 1] = points[2]
        end
        return points
    elseif shape.kind == 'rect' then
        return {shape.x, shape.y, shape.x + shape.w, shape.y, shape.x + shape.w, shape.y + shape.h,
            shape.x, shape.y + shape.h, shape.x, shape.y}
    elseif shape.kind == 'round_rect' then
        local left, top = math.min(shape.x, shape.x + shape.w), math.min(shape.y, shape.y + shape.h)
        local right, bottom = math.max(shape.x, shape.x + shape.w), math.max(shape.y, shape.y + shape.h)
        local radius = math.max(0, math.min(shape.radius, (right - left) / 2, (bottom - top) / 2))
        if radius == 0 then
            return {left, top, right, top, right, bottom, left, bottom, left, top}
        end
        local points = {}
        local corners = {
            {right - radius, top + radius, -math.pi / 2, 0},
            {right - radius, bottom - radius, 0, math.pi / 2},
            {left + radius, bottom - radius, math.pi / 2, math.pi},
            {left + radius, top + radius, math.pi, math.pi * 1.5},
        }
        for corner_index = 1, #corners do
            local corner = corners[corner_index]
            local arc = points_on_circle(corner[1], corner[2], radius, radius, corner[3], corner[4], 8)
            local first_point = corner_index == 1 and 1 or 3
            for i = first_point, #arc do
                points[#points + 1] = arc[i]
            end
        end
        points[#points + 1] = points[1]
        points[#points + 1] = points[2]
        return points
    elseif shape.kind == 'ellipse' then
        return points_on_circle(shape.x + shape.w / 2, shape.y + shape.h / 2,
            math.abs(shape.w / 2), math.abs(shape.h / 2), 0, math.pi * 2, 64)
    end
end

local function valid_dashes(dashes)
    if type(dashes) ~= 'table' or #dashes == 0 then return nil end
    local pattern = {}
    for i = 1, #dashes do
        local length = dashes[i]
        if type(length) == 'number' and length > 0 and length < math.huge then
            pattern[#pattern + 1] = length
        end
    end
    if #pattern == 0 then return nil end
    if #pattern % 2 == 1 then
        local count = #pattern
        for i = 1, count do pattern[#pattern + 1] = pattern[i] end
    end
    return pattern
end

local function draw_dashed_path(points, pattern, dash_offset)
    if not points or #points < 4 then return false end
    local period = 0
    for i = 1, #pattern do period = period + pattern[i] end
    if period <= 0 then return false end

    local offset = (dash_offset or 0) % period
    local pattern_index = 1
    while offset >= pattern[pattern_index] do
        offset = offset - pattern[pattern_index]
        pattern_index = pattern_index % #pattern + 1
    end
    local pattern_remaining = pattern[pattern_index] - offset

    for i = 1, #points - 2, 2 do
        local x1, y1 = points[i], points[i + 1]
        local x2, y2 = points[i + 2], points[i + 3]
        local dx, dy = x2 - x1, y2 - y1
        local length = math.sqrt(dx * dx + dy * dy)
        if length > 0 then
            local distance = 0
            while distance < length do
                local segment_length = math.min(pattern_remaining, length - distance)
                if pattern_index % 2 == 1 and segment_length > 0 then
                    local start_ratio, end_ratio = distance / length, (distance + segment_length) / length
                    love.graphics.line(x1 + dx * start_ratio, y1 + dy * start_ratio,
                        x1 + dx * end_ratio, y1 + dy * end_ratio)
                end
                distance = distance + segment_length
                pattern_remaining = pattern_remaining - segment_length
                if pattern_remaining <= 0.000001 then
                    pattern_index = pattern_index % #pattern + 1
                    pattern_remaining = pattern[pattern_index]
                end
            end
        end
    end
    return true
end

local function gradient_color(gradient, t)
    local stops = gradient.stops
    if t <= stops[1].offset then return color_components(stops[1].color) end
    for i = 1, #stops - 1 do
        local first, second = stops[i], stops[i + 1]
        if t <= second.offset then
            local r1, g1, b1, a1 = color_components(first.color)
            local r2, g2, b2, a2 = color_components(second.color)
            local span = second.offset - first.offset
            local amount = span == 0 and 1 or (t - first.offset) / span
            return r1 + (r2 - r1) * amount, g1 + (g2 - g1) * amount,
                b1 + (b2 - b1) * amount, a1 + (a2 - a1) * amount
        end
    end
    return color_components(stops[#stops].color)
end

local function shape_bounds(shape)
    if shape.kind == 'rect' or shape.kind == 'round_rect' or shape.kind == 'ellipse' then
        local x2, y2 = shape.x + shape.w, shape.y + shape.h
        return math.min(shape.x, x2), math.min(shape.y, y2), math.max(shape.x, x2), math.max(shape.y, y2)
    elseif shape.kind == 'polygon' then
        local min_x, min_y, max_x, max_y = math.huge, math.huge, -math.huge, -math.huge
        for i = 1, #shape.points, 2 do
            min_x, min_y = math.min(min_x, shape.points[i]), math.min(min_y, shape.points[i + 1])
            max_x, max_y = math.max(max_x, shape.points[i]), math.max(max_y, shape.points[i + 1])
        end
        if min_x < math.huge then return min_x, min_y, max_x, max_y end
    end
end

local function radial_gradient_mesh(shape, gradient, alpha)
    local min_x, min_y, max_x, max_y = shape_bounds(shape)
    if not min_x then return nil end
    local rx, ry = math.abs(gradient.radius_x), math.abs(gradient.radius_y)
    if rx < 0.000001 or ry < 0.000001 then return nil end
    local cx, cy = gradient.center_x, gradient.center_y
    local x = math.max(math.abs(min_x - cx), math.abs(max_x - cx)) / rx
    local y = math.max(math.abs(min_y - cy), math.abs(max_y - cy)) / ry
    local segments = 64
    local extent = math.sqrt(x * x + y * y) / math.cos(math.pi / segments)
    local boundaries = {0, extent}
    for i = 1, #gradient.stops do
        local offset = gradient.stops[i].offset
        if offset > 0 and offset < extent then boundaries[#boundaries + 1] = offset end
    end
    table.sort(boundaries)
    local vertices = {}
    local function vertex(radius, angle, color)
        return {cx + math.cos(angle) * rx * radius, cy + math.sin(angle) * ry * radius,
            0, 0, color[1], color[2], color[3], color[4] * alpha}
    end
    for i = 1, #boundaries - 1 do
        local r0, r1 = boundaries[i], boundaries[i + 1]
        if r1 > r0 then
            local c0, c1 = {gradient_color(gradient, r0)}, {gradient_color(gradient, r1)}
            for j = 0, segments - 1 do
                local a0, a1 = j * math.pi * 2 / segments, (j + 1) * math.pi * 2 / segments
                local v1, v2 = vertex(r0, a0, c0), vertex(r1, a0, c1)
                local v3, v4 = vertex(r1, a1, c1), vertex(r0, a1, c0)
                vertices[#vertices + 1] = v1
                vertices[#vertices + 1] = v2
                vertices[#vertices + 1] = v3
                vertices[#vertices + 1] = v1
                vertices[#vertices + 1] = v3
                vertices[#vertices + 1] = v4
            end
        end
    end
    if #vertices == 0 then return nil end
    return love.graphics.newMesh(vertices, 'triangles', 'static')
end

local function gradient_mesh(shape, gradient, alpha)
    local min_x, min_y, max_x, max_y = shape_bounds(shape)
    if not min_x then return nil end
    local dx, dy = gradient.x1 - gradient.x0, gradient.y1 - gradient.y0
    local length = math.sqrt(dx * dx + dy * dy)
    if length < 0.000001 then return nil end
    local ux, uy = dx / length, dy / length
    local nx, ny = -uy, ux
    local min_along, max_along, min_across, max_across = math.huge, -math.huge, math.huge, -math.huge
    local corners = {{min_x, min_y}, {max_x, min_y}, {max_x, max_y}, {min_x, max_y}}
    for i = 1, #corners do
        local corner = corners[i]
        local x, y = corner[1] - gradient.x0, corner[2] - gradient.y0
        local along, across = x * ux + y * uy, x * nx + y * ny
        min_along, max_along = math.min(min_along, along), math.max(max_along, along)
        min_across, max_across = math.min(min_across, across), math.max(max_across, across)
    end

    local boundaries = {min_along, max_along}
    for i = 1, #gradient.stops do
        local position = gradient.stops[i].offset * length
        if position > min_along and position < max_along then boundaries[#boundaries + 1] = position end
    end
    table.sort(boundaries)

    local vertices = {}
    local function vertex(along, across, color)
        local r, g, b, a = color[1], color[2], color[3], color[4]
        return {gradient.x0 + ux * along + nx * across, gradient.y0 + uy * along + ny * across,
            0, 0, r, g, b, a * alpha}
    end
    for i = 1, #boundaries - 1 do
        local a0, a1 = boundaries[i], boundaries[i + 1]
        if a1 > a0 then
            local c0 = {gradient_color(gradient, a0 / length)}
            local c1 = {gradient_color(gradient, a1 / length)}
            local v1 = vertex(a0, min_across, c0)
            local v2 = vertex(a1, min_across, c1)
            local v3 = vertex(a1, max_across, c1)
            local v4 = vertex(a0, max_across, c0)
            vertices[#vertices + 1] = v1
            vertices[#vertices + 1] = v2
            vertices[#vertices + 1] = v3
            vertices[#vertices + 1] = v1
            vertices[#vertices + 1] = v3
            vertices[#vertices + 1] = v4
        end
    end
    if #vertices == 0 then return nil end
    return love.graphics.newMesh(vertices, 'triangles', 'static')
end

local function draw_gradient(shape, gradient, alpha)
    if shape.kind == 'text' or shape.kind == 'line' or shape.kind == 'polyline' then return end
    local mesh
    if gradient.type == 'radial_gradient' then
        mesh = radial_gradient_mesh(shape, gradient, alpha)
    else
        mesh = gradient_mesh(shape, gradient, alpha)
    end
    if not mesh then return end
    local old_color, old_alpha = shape.color, shape.alpha
    shape.color, shape.alpha = {r = 1, g = 1, b = 1, a = 1}, 1
    love.graphics.stencil(function() draw_shape(shape, 'fill') end, 'replace', 1, true)
    shape.color, shape.alpha = old_color, old_alpha
    love.graphics.setStencilTest('equal', 1)
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(mesh)
    love.graphics.setStencilTest()
end

local methods = {}
function methods:get_transform()
    local dx, dy = love.graphics.transformPoint(0, 0)
    local xx, xy = love.graphics.transformPoint(1, 0)
    local yx, yy = love.graphics.transformPoint(0, 1)
    local m11, m12, m21, m22 = xx - dx, xy - dy, yx - dx, yy - dy
    return {
        m11 = m11,
        m12 = m12,
        m21 = m21,
        m22 = m22,
        m31 = dx,
        m32 = dy,
        dx = function(transform) return transform.m31 end,
        dy = function(transform) return transform.m32 end,
        sx = function(transform) return math.sqrt(transform.m11 * transform.m11 + transform.m12 * transform.m12) end,
        sy = function(transform) return math.sqrt(transform.m21 * transform.m21 + transform.m22 * transform.m22) end,
    }
end

function methods:set_transform(transform)
    local matrix = love.math.newTransform()
    matrix:setMatrix('row',
        transform.m11 or 1, transform.m21 or 0, 0, transform.m31 or 0,
        transform.m12 or 0, transform.m22 or 1, 0, transform.m32 or 0,
        0, 0, 1, 0,
        0, 0, 0, 1)
    love.graphics.origin()
    love.graphics.applyTransform(matrix)
end

function methods:clear(color)
    love.graphics.push('all')
    love.graphics.origin()
    love.graphics.setScissor()
    love.graphics.clear(rgba(color, 1))
    love.graphics.pop()
end

function methods:begin_path() self.path, self.current, self.subpath_start = {}, nil, nil end

function methods:move_to(x, y)
    self.current = {x, y}
    self.subpath_start = {x, y}
    self.path[#self.path + 1] = {kind = 'polyline', points = {x, y}}
end

function methods:line_to(x, y)
    if not self.current then return self:move_to(x, y) end
    local shape = self.path[#self.path]
    if not shape or shape.kind ~= 'polyline' then
        shape = {kind = 'polyline', points = {self.current[1], self.current[2]}}
        self.path[#self.path + 1] = shape
    end
    shape.points[#shape.points + 1] = x
    shape.points[#shape.points + 1] = y
    self.current = {x, y}
end

function methods:cubic_to(c1x, c1y, c2x, c2y, x, y)
    local start = self.current or {c1x, c1y}
    for i = 1, 16 do
        local t, u = i / 16, 1 - i / 16
        self:line_to(u ^ 3 * start[1] + 3 * u ^ 2 * t * c1x + 3 * u * t ^ 2 * c2x + t ^ 3 * x,
            u ^ 3 * start[2] + 3 * u ^ 2 * t * c1y + 3 * u * t ^ 2 * c2y + t ^ 3 * y)
    end
end

function methods:quadratic_to(cx, cy, x, y)
    local start = self.current or {cx, cy}
    for i = 1, 12 do
        local t, u = i / 12, 1 - i / 12
        self:line_to(u * u * start[1] + 2 * u * t * cx + t * t * x, u * u * start[2] + 2 * u * t * cy + t * t * y)
    end
end

function methods:arc(x, y, radius, start_angle, end_angle, ccw)
    if ccw and end_angle > start_angle then end_angle = end_angle - math.pi * 2 end
    local pts = points_on_circle(x, y, radius, radius, start_angle, end_angle, 32)
    if self.current then self:line_to(pts[1], pts[2]) else self:move_to(pts[1], pts[2]) end
    for i = 3, #pts, 2 do self:line_to(pts[i], pts[i + 1]) end
end

function methods:close_path()
    if self.current and self.subpath_start then self:line_to(self.subpath_start[1], self.subpath_start[2]) end
end

function methods:get_alpha() return self.alpha end

function methods:set_alpha(alpha) self.alpha = math.max(0, math.min(1, alpha or 1)) end

function methods:save()
    love.graphics.push('all')
    self.stack[#self.stack + 1] = {alpha = self.alpha, current = self.current, subpath_start = self.subpath_start}
end

function methods:restore()
    local state = table.remove(self.stack)
    if state then
        love.graphics.pop()
        self.alpha, self.current, self.subpath_start = state.alpha, state.current, state.subpath_start
    end
end

function methods:clip(rect)
    clip_transformed_rect(rect)
end

function methods:translate(x, y) love.graphics.translate(x, y) end

function methods:rotate(angle) love.graphics.rotate(angle) end

function methods:scale(x, y) love.graphics.scale(x, y) end

function methods:stroke(color, style)
    love.graphics.push('all')
    style = style or {}
    love.graphics.setLineWidth(style.width or 1)
    if style.cap and love.graphics.setLineStyle then love.graphics.setLineStyle('rough') end
    local pattern = valid_dashes(style.dashes)
    for i = 1, #self.path do
        local shape = self.path[i]
        shape.color, shape.alpha = color, self.alpha
        local points = pattern and stroke_points(shape) or nil
        if points then love.graphics.setColor(rgba(color, self.alpha)) end
        if not points or not draw_dashed_path(points, pattern, style.dash_offset) then
            draw_shape(shape, 'line')
        end
    end
    love.graphics.pop()
end

function methods:fill(color)
    love.graphics.push('all')
    for i = 1, #self.path do
        local shape = self.path[i]
        shape.color, shape.alpha = color, self.alpha
        if type(color) == 'table' and (color.type == 'linear_gradient' or color.type == 'radial_gradient') then
            draw_gradient(shape, color, self.alpha)
        else
            draw_shape(shape, 'fill')
        end
    end
    love.graphics.pop()
end

function methods:text(text, rect, style)
    self.path[#self.path + 1] = {kind = 'text', text = text, rect = rect, style = style or {}}
end

function methods:rect(rect) self.path[#self.path + 1] = {kind = 'rect', x = rect.x, y = rect.y, w = rect.w, h = rect.h} end

function methods:round_rect(rect, radius)
    self.path[#self.path + 1] = {kind = 'round_rect', x = rect.x, y = rect.y, w = rect.w, h = rect.h, radius = radius}
end

function methods:circle(rect)
    local diameter = math.min(math.abs(rect.w), math.abs(rect.h))
    self.path[#self.path + 1] = {
        kind = 'ellipse',
        x = rect.x + rect.w / 2 - diameter / 2,
        y = rect.y + rect.h / 2 - diameter / 2,
        w = diameter,
        h = diameter,
    }
end

function methods:line(x1, y1, x2, y2) self.path[#self.path + 1] = {kind = 'line', x1 = x1, y1 = y1, x2 = x2, y2 = y2} end

function methods:polyline(points) self.path[#self.path + 1] = {kind = 'polyline', points = points} end

function methods:polygon(points) self.path[#self.path + 1] = {kind = 'polygon', points = points} end

local function draw_patch(image, sx, sy, sw, sh, dx, dy, dw, dh, tint, opacity, sampling)
    if sw <= 0 or sh <= 0 or dw <= 0 or dh <= 0 then return end
    local quad = love.graphics.newQuad(sx, sy, sw, sh, image.w, image.h)
    love.graphics.setColor(rgba(tint, opacity))
    image.texture:setFilter(sampling == 'nearest' and 'nearest' or 'linear', sampling == 'nearest' and 'nearest' or 'linear')
    love.graphics.draw(image.texture, quad, dx, dy, 0, dw / sw, dh / sh)
end
function methods:image(image, destination, options)
    options = options or {}
    local source = options.source or {x = 0, y = 0, w = image.w, h = image.h}
    local tint, opacity = options.tint or {r = 1, g = 1, b = 1, a = 1}, (options.opacity or 1) * self.alpha
    local center = options.center
    love.graphics.push('all')
    if not center then
        draw_patch(image, source.x, source.y, source.w, source.h, destination.x, destination.y, destination.w, destination.h, tint, opacity, options.sampling)
    else
        local sx = {source.x, source.x + center.x, source.x + center.x + center.w, source.x + source.w}
        local sy = {source.y, source.y + center.y, source.y + center.y + center.h, source.y + source.h}
        local dx = {destination.x, destination.x + center.x, destination.x + destination.w - (source.w - center.x - center.w), destination.x + destination.w}
        local dy = {destination.y, destination.y + center.y, destination.y + destination.h - (source.h - center.y - center.h), destination.y + destination.h}
        for row = 1, 3 do
            for col = 1, 3 do
                draw_patch(image, sx[col], sy[row], sx[col + 1] - sx[col], sy[row + 1] - sy[row],
                    dx[col], dy[row], dx[col + 1] - dx[col], dy[row + 1] - dy[row], tint, opacity, options.sampling)
            end
        end
    end
    love.graphics.pop()
end

local function make_painter()
    local painter = setmetatable({path = {}, stack = {}, alpha = 1, current = nil}, {__index = methods})
    return painter
end

local function wrap_image(texture)
    return setmetatable({texture = texture, w = texture:getWidth(), h = texture:getHeight()}, {
        __index = {
            close = function(self)
                if self.texture and self.texture.release then self.texture:release() end
                self.texture = nil
            end,
            paint = function(self, callback)
                local old_canvas = love.graphics.getCanvas()
                local old_painter = active_painter
                local depth = love.graphics.getStackDepth()
                love.graphics.push('all')
                local ok, err = xpcall(function()
                    love.graphics.reset()
                    love.graphics.setCanvas({self.texture, stencil = true})
                    love.graphics.clear(0, 0, 0, 0)
                    local p = make_painter()
                    active_painter = p
                    callback(p)
                end, debug.traceback)
                active_painter = old_painter
                while love.graphics.getStackDepth() > depth do love.graphics.pop() end
                love.graphics.setCanvas(old_canvas)
                if not ok then error(err, 0) end
            end,
        },
    })
end

function Painter.install()
    painter = {}
    painter.current = function()
        assert(active_painter, 'painter.current() is only valid during a paint callback')
        return active_painter
    end

    painter.load_image = function(path)
        path = path:gsub('\\', '/')
        local file, message = io.open(path, 'rb')
        if not file then return nil, message end
        local contents = file:read('*a')
        file:close()
        local ok, result = pcall(function()
            return wrap_image(love.graphics.newImage(love.filesystem.newFileData(contents, path:match('([^/]+)$') or 'image')))
        end)
        if not ok then return nil, result end
        return result
    end
    painter.decode_image = function(data)
        local ok, result = pcall(function()
            return wrap_image(love.graphics.newImage(love.filesystem.newFileData(data, 'image')))
        end)
        if not ok then return nil, result end
        return result
    end
    painter.new_image = function(width, height)
        return wrap_image(love.graphics.newCanvas(width, height))
    end
    painter.measure_text = function(text, style, constraints)
        style, constraints = style or {}, constraints or {}
        local font = font_for(style)
        local width = font:getWidth(text or '')
        local lines, layout_width = 1, width
        if constraints.w and constraints.w > 0 and constraints.wrap ~= 'none' and style.wrap ~= 'none' then
            local wrapped_width, wrapped = font:getWrap(text or '', constraints.w)
            lines, layout_width = #wrapped, math.min(constraints.w, wrapped_width)
        end
        local height = lines * font:getHeight() * (style.line_height or 1)
        local truncated = (constraints.w and width > constraints.w and not constraints.wrap) or (constraints.h and height > constraints.h) or false
        if constraints.h then height = math.min(height, constraints.h) end
        return {w = layout_width, h = height, line_count = lines, baseline = font:getAscent(), truncated = truncated}
    end
    painter.hittest_text_position = function(text, x, y, style, options)
        local font = font_for(style or {})
        local index = 1
        while index <= #text do
            local width = font:getWidth(text:sub(1, index))
            if x < width then
                if x < width - font:getWidth(text:sub(index, index)) / 2 then break end
                index = index + 1
                break
            end
            index = index + 1
        end
        return {index = math.min(index, #text + 1), line = 1, inside = x >= 0 and y >= 0 and (not options or not options.w or x <= options.w) and (not options or not options.h or y <= options.h)}
    end
    painter.hittest_text_index = function(text, index, style)
        local prefix = text:sub(1, math.max(0, index - 1))
        local font = font_for(style or {})
        return {x = font:getWidth(prefix), y = 0, line = 1}
    end
    painter.hitest_text_index = painter.hittest_text_index
    return painter
end

function Painter.begin(callback)
    local p = make_painter()
    active_painter = p
    local ok, err = xpcall(callback, debug.traceback)
    active_painter = nil
    if not ok then error(err) end
end

return Painter
