--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

---@type table<string, fun(o: any)>
local validators = {}

---@type table<string, {validator: fun(o: any), nullable: boolean}>
local resolved_validators = {}

---Registers or replaces the validator for a type.
---@param type_name string
---@param validator fun(o: any) Raises an error if the object is invalid. The validator should not check the object itself against nil.
function ugui.internal.register_validator(type_name, validator)
    ugui.internal.assert(type(type_name) == 'string' and type_name ~= '',
        'expected validator type name to be non-empty string')
    ugui.internal.assert(type(validator) == 'function', 'expected validator to be function')
    validators[type_name] = validator
    -- A replacement can also change how an already-resolved nullable name is dispatched.
    resolved_validators = {}
end

---Validates an object, raising an error if its type is unknown or validation fails.
---@param type_name string The type name. Trailing `?` means nullable.
---@param o any
function ugui.internal.validate(type_name, o)
    local resolved = resolved_validators[type_name]
    if not resolved then
        ugui.internal.assert(type(type_name) == 'string', 'expected validator type name to be string')
        local nullable = type_name:sub(-1) == '?'
        local validator = validators[type_name]
        if not validator and nullable then
            validator = validators[type_name:sub(1, -2)]
        end
        if not validator then
            ugui.internal.assert(false, 'unknown validator: ' .. type_name)
        end
        resolved = {validator = validator, nullable = nullable}
        resolved_validators[type_name] = resolved
    end
    if resolved.nullable and o == nil then return end
    resolved.validator(o)
end

---Validates type/value pairs in order, stopping at the first failure.
---@param checks { [1]: string, [2]: any }[]
function ugui.internal.validate_many(checks)
    for _, check in ipairs(checks) do
        ugui.internal.validate(check[1], check[2])
    end
end

for _, type_name in ipairs({'boolean', 'number', 'string', 'function', 'table'}) do
    local message = 'expected ' .. type_name
    ugui.internal.register_validator(type_name, function(o)
        ugui.internal.assert(type(o) == type_name, message)
    end)
end

ugui.internal.register_validator('non-empty string', function(o)
    ugui.internal.validate('string', o)
    ugui.internal.assert(o ~= '', 'expected non-empty string')
end)


ugui.internal.register_validator('integer', function(o)
    ugui.internal.validate('number', o)
    ugui.internal.assert(o % 1 == 0, 'expected integer')
end)

ugui.internal.register_validator('positive integer', function(o)
    ugui.internal.validate('integer', o)
    ugui.internal.assert(o > 0, 'expected positive integer')
end)

ugui.internal.register_validator('non-negative integer', function(o)
    ugui.internal.validate('integer', o)
    ugui.internal.assert(o >= 0, 'expected non-negative integer')
end)

ugui.internal.register_validator('non-negative number', function(o)
    ugui.internal.validate('number', o)
    ugui.internal.assert(o >= 0, 'expected non-negative number')
end)

ugui.internal.register_validator('UguiRGBAF', function(o)
    ugui.internal.validate('table', o)
    local r, g, b, a = o.r, o.g, o.b, o.a
    ugui.internal.validate('number', r)
    ugui.internal.validate('number', g)
    ugui.internal.validate('number', b)
    ugui.internal.validate('number?', a)
end)

local function valid_color_channel(channel, maximum, is_float)
    return type(channel) == 'number' and channel >= 0 and channel <= maximum
        and (is_float or math.type(channel) == 'integer')
end

ugui.internal.register_validator('UguiColorSource', function(source)
    if math.type(source) == 'integer' then
        ugui.internal.assert(source >= 0 and source <= 0xFFFFFFFF, 'expected UguiColorSource')
        return
    end

    if type(source) == 'string' then
        ugui.internal.assert((#source == 7 or #source == 9) and source:match('^#%x+$') ~= nil,
            'expected UguiColorSource')
        return
    end

    ugui.internal.assert(type(source) == 'table', 'expected UguiColorSource')
    local r, g, b, a
    if source[1] ~= nil or source[2] ~= nil or source[3] ~= nil or source[4] ~= nil then
        r, g, b, a = source[1], source[2], source[3], source[4]
    else
        r, g, b, a = source.r, source.g, source.b, source.a
    end

    local is_float = math.type(r) == 'float' or math.type(g) == 'float' or math.type(b) == 'float'
    local maximum = is_float and 1.0 or 255
    ugui.internal.assert(valid_color_channel(r, maximum, is_float)
        and valid_color_channel(g, maximum, is_float) and valid_color_channel(b, maximum, is_float)
        and (a == nil or valid_color_channel(a, maximum, is_float)), 'expected UguiColorSource')
end)

ugui.internal.register_validator('UguiUnit', function(o)
    ugui.internal.assert(type(o) == 'table' and getmetatable(o) == getmetatable(ugui.auto()),
        'expected UguiUnit')
end)

ugui.internal.register_validator('number or UguiUnit', function(o)
    if type(o) ~= 'number' then ugui.internal.validate('UguiUnit', o) end
end)

ugui.internal.register_validator('UguiVector2', function(o)
    ugui.internal.assert(type(o) == 'table' and type(o.x) == 'number' and type(o.y) == 'number',
        'expected UguiVector2')
end)

ugui.internal.register_validator('PainterRect', function(o)
    ugui.internal.assert(type(o) == 'table' and type(o.x) == 'number' and type(o.y) == 'number'
        and type(o.w) == 'number' and type(o.h) == 'number', 'expected PainterRect')
end)

ugui.internal.register_validator('UguiOverflow', function(o)
    ugui.internal.assert(o == 'visible' or o == 'clip' or o == 'scroll', 'expected UguiOverflow')
end)

ugui.internal.register_validator('h or v', function(o)
    ugui.internal.assert(o == 'h' or o == 'v', 'expected h or v')
end)

ugui.internal.register_validator('string or PainterImage', function(o)
    ugui.internal.assert(type(o) == 'string' or type(o) == 'table' or type(o) == 'userdata',
        'expected string or PainterImage')
end)

ugui.internal.register_validator('UguiBackgroundRepeat', function(o)
    ugui.internal.assert(o == 'repeat' or o == 'repeat-x' or o == 'repeat-y' or o == 'no-repeat',
        'expected UguiBackgroundRepeat')
end)

ugui.internal.register_validator('UguiBackgroundSize', function(o)
    if o ~= 'auto' and o ~= 'cover' and o ~= 'contain' then
        ugui.internal.validate('UguiVector2', o)
    end
end)

ugui.internal.register_validator('VisualState', function(o)
    ugui.internal.assert(o == ugui.visual_states.disabled or o == ugui.visual_states.normal
        or o == ugui.visual_states.hovered or o == ugui.visual_states.active, 'expected VisualState')
end)

local control_prop_schema = {
    boolean = {'plaintext', 'text_antialiased', 'hittestable'},
    number = {'font_size', 'icon_size', 'pl', 'pr', 'pt', 'pb', 'px', 'py', 'p',
        'stack_gap', 'z_index', 'rotate_z'},
    string = {'font_name', 'tooltip'},
    ['function'] = {'draw', 'hittest', 'measure', 'logic'},
    table = {'states', 'context_menu', 'stroke_style'},
    ['number or UguiUnit'] = {'x', 'y', 'w', 'h'},
    UguiOverflow = {'x_overflow', 'y_overflow'},
    ['h or v'] = {'stack'},
    UguiColorSource = {'text_color', 'fill', 'stroke'},
    UguiVector2 = {'border_radius', 'background_position'},
    PainterRect = {'background_nineslice_source', 'background_nineslice_center'},
    ['string or PainterImage'] = {'background_image'},
    UguiBackgroundRepeat = {'background_repeat'},
    UguiBackgroundSize = {'background_size'},
}

for _, event in ipairs({'mousedown', 'mouseup', 'mousemove', 'mouseenter', 'mouseleave',
    'click', 'wheel', 'keydown', 'keyup', 'text', 'focus', 'focuslost'}) do
    table.insert(control_prop_schema['function'], 'on' .. event)
    table.insert(control_prop_schema['function'], 'on' .. event .. 'capture')
end

local control_prop_checks = {}
for expected, fields in pairs(control_prop_schema) do
    control_prop_checks[#control_prop_checks + 1] = {
        type_name = expected .. '?',
        fields = fields,
        compound = expected == 'UguiColorSource' or expected == 'UguiVector2'
            or expected == 'PainterRect' or expected == 'UguiBackgroundSize',
    }
end

ugui.internal.register_validator('UguiControlProps', function(o)
    ugui.internal.validate('table', o)
    for i = 1, #control_prop_checks do
        local check = control_prop_checks[i]
        for j = 1, #check.fields do
            local value = o[check.fields[j]]
            if value ~= nil then
                ugui.internal.validate(check.type_name, value)
            end
        end
    end
    ugui.internal.assert((o.background_nineslice_source == nil) == (o.background_nineslice_center == nil),
        'background_nineslice_source and background_nineslice_center must be set together')
end)


ugui.internal.register_validator('UguiControl', function(o)
    ugui.internal.validate('table', o)
    ugui.internal.assert(type(o.uid) == 'number' and o.uid == o.uid, 'expected uid to be number')
    ugui.internal.validate('UguiControlProps', o)
    ugui.internal.validate('boolean?', o.is_enabled)
    ugui.internal.validate('number?', o.opacity)
    if not o.states then return end

    for state, props in pairs(o.states) do
        ugui.internal.validate('VisualState', state)
        ugui.internal.validate('table', props)

        local resolved = setmetatable({}, {__index = o})
        for i = 1, #control_prop_checks do
            local check = control_prop_checks[i]
            for j = 1, #check.fields do
                local field = check.fields[j]
                local value = props[field]
                if value ~= nil then
                    if check.compound and type(value) == 'table' and type(o[field]) == 'table' then
                        value = ugui.internal.deep_merge(o[field], value)
                    end
                    resolved[field] = value
                end
            end
        end
        ugui.internal.validate('UguiControlProps', resolved)
    end
end)
