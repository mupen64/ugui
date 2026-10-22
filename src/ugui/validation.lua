--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

---@type table<string, fun(o: any)>
local validators = {}


---Registers or replaces the validator for a type.
---@param type_name string
---@param validator fun(o: any) Raises an error if the object is invalid. The validator should not check the object itself against nil.
function ugui.internal.register_validator(type_name, validator)
    assert(type(type_name) == 'string' and type_name ~= '',
        'expected validator type name to be non-empty string')
    assert(type(validator) == 'function', 'expected validator to be function')
    validators[type_name] = validator
    validators[type_name .. '?'] = function(o)
        if o ~= nil then validator(o) end
    end
end

---Validates an object, raising an error if its type is unknown or validation fails.
---@param type_name string The type name. Trailing `?` means nullable.
---@param o any
function ugui.internal.validate(type_name, o)
    if not ugui.VALIDATION then return end
    assert(type(type_name) == 'string', 'expected validator type name to be string')
    local validator = validators[type_name]
    if not validator then
        assert(false, 'unknown validator: ' .. type_name)
    end
    validator(o)
end

---Validates type/value pairs in order, stopping at the first failure.
---@param checks { [1]: string, [2]: any }[]
function ugui.internal.validate_many(checks)
    if not ugui.VALIDATION then return end
    for _, check in ipairs(checks) do
        ugui.internal.validate(check[1], check[2])
    end
end

for _, type_name in ipairs({'boolean', 'number', 'string', 'function', 'table'}) do
    local message = 'expected ' .. type_name
    ugui.internal.register_validator(type_name, function(o)
        assert(type(o) == type_name, message)
    end)
end

ugui.internal.register_validator('non-empty string', function(o)
    ugui.internal.validate('string', o)
    assert(o ~= '', 'expected non-empty string')
end)


ugui.internal.register_validator('integer', function(o)
    ugui.internal.validate('number', o)
    assert(o % 1 == 0, 'expected integer')
end)

ugui.internal.register_validator('positive integer', function(o)
    ugui.internal.validate('integer', o)
    assert(o > 0, 'expected positive integer')
end)

ugui.internal.register_validator('non-negative integer', function(o)
    ugui.internal.validate('integer', o)
    assert(o >= 0, 'expected non-negative integer')
end)

ugui.internal.register_validator('non-negative number', function(o)
    ugui.internal.validate('number', o)
    assert(o >= 0, 'expected non-negative number')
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
        assert(source >= 0 and source <= 0xFFFFFFFF, 'expected UguiColorSource')
        return
    end

    if type(source) == 'string' then
        assert((#source == 7 or #source == 9) and source:match('^#%x+$') ~= nil,
            'expected UguiColorSource')
        return
    end

    assert(type(source) == 'table', 'expected UguiColorSource')
    local r, g, b, a
    if source[1] ~= nil or source[2] ~= nil or source[3] ~= nil or source[4] ~= nil then
        r, g, b, a = source[1], source[2], source[3], source[4]
    else
        r, g, b, a = source.r, source.g, source.b, source.a
    end

    local is_float = math.type(r) == 'float' or math.type(g) == 'float' or math.type(b) == 'float'
    local maximum = is_float and 1.0 or 255
    assert(valid_color_channel(r, maximum, is_float)
        and valid_color_channel(g, maximum, is_float) and valid_color_channel(b, maximum, is_float)
        and (a == nil or valid_color_channel(a, maximum, is_float)), 'expected UguiColorSource')
end)

ugui.internal.register_validator('UguiUnit', function(o)
    assert(type(o) == 'table' and getmetatable(o) == getmetatable(ugui.auto()),
        'expected UguiUnit')
end)

ugui.internal.register_validator('number or UguiUnit', function(o)
    if type(o) ~= 'number' then ugui.internal.validate('UguiUnit', o) end
end)

ugui.internal.register_validator('UguiVector2', function(o)
    assert(type(o) == 'table' and type(o.x) == 'number' and type(o.y) == 'number',
        'expected UguiVector2')
end)

ugui.internal.register_validator('PainterRect', function(o)
    assert(type(o) == 'table' and type(o.x) == 'number' and type(o.y) == 'number'
        and type(o.w) == 'number' and type(o.h) == 'number', 'expected PainterRect')
end)

ugui.internal.register_validator('UguiOverflow', function(o)
    assert(o == 'visible' or o == 'clip' or o == 'scroll', 'expected UguiOverflow')
end)

ugui.internal.register_validator('UguiLayoutParams', function(o)
    assert(type(o) == 'table' and getmetatable(o) == flex_mt, 'expected UguiLayoutParams from ugui.flex()')
    flex_choice(o._direction, flex_directions, 'direction')
    flex_choice(o._wrap, flex_wraps, 'wrap')
    flex_unit(o._gap, 'gap')
    flex_unit(o._cross_gap, 'cross gap')
    flex_choice(o._justify_content, flex_justify, 'justify_content')
    flex_choice(o._align_items, flex_align, 'align_items')
    flex_choice(o._align_content, flex_content, 'align_content')
    flex_unit(o._basis, 'basis')
    ugui.internal.validate('non-negative number', o._grow)
    ugui.internal.validate('non-negative number', o._shrink)
    flex_choice(o._align_self, flex_self, 'align_self')
end)

ugui.internal.register_validator('string or PainterImage', function(o)
    assert(type(o) == 'string' or type(o) == 'table' or type(o) == 'userdata',
        'expected string or PainterImage')
end)

ugui.internal.register_validator('UguiBackgroundRepeat', function(o)
    assert(o == 'repeat' or o == 'repeat-x' or o == 'repeat-y' or o == 'no-repeat',
        'expected UguiBackgroundRepeat')
end)

ugui.internal.register_validator('UguiBackgroundSize', function(o)
    if o ~= 'auto' and o ~= 'cover' and o ~= 'contain' then
        ugui.internal.validate('UguiVector2', o)
    end
end)

ugui.internal.register_validator('UguiVisualState', function(o)
    assert(o == ugui.visual_states.disabled or o == ugui.visual_states.normal
        or o == ugui.visual_states.hovered or o == ugui.visual_states.active, 'expected UguiVisualState')
end)

ugui.internal.register_validator('UguiTransition', function(o)
    ugui.internal.validate('table', o)
    ugui.internal.validate('function', o.tick)
    for _, name in ipairs({'duration', 'delay'}) do
        local value = o[name]
        assert(value == nil or (type(value) == 'number' and value >= 0 and value < math.huge),
            'expected transition ' .. name .. ' to be a finite non-negative number')
    end
    ugui.internal.validate('function?', o.easing)
end)

local control_prop_schema = {
    boolean = {'plaintext', 'text_antialiased', 'hittestable'},
    number = {'font_size', 'icon_size', 'pl', 'pr', 'pt', 'pb', 'px', 'py', 'p',
        'z_index', 'rotate_z', 'tx', 'ty', 'cx', 'cy', 'sx', 'sy'},
    string = {'font_name', 'tooltip'},
    ['function'] = {'draw', 'hittest', 'measure', 'logic'},
    table = {'states', 'context_menu', 'stroke_style'},
    UguiTransition = {'transition', 'in_transition', 'out_transition'},
    ['number or UguiUnit'] = {'x', 'y', 'w', 'h', 'minw', 'maxw', 'minh', 'maxh'},
    UguiOverflow = {'x_overflow', 'y_overflow'},
    UguiLayoutParams = {'layout'},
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

ugui.internal.register_validator('UguiEnvironment', function(o)
    ugui.internal.validate('table', o)
    ugui.internal.validate_many({
        {'UguiVector2', o.mouse_position},
        {'table', o.key_events},
        {'table', o.mouse_events},
        {'number?', o.scale},
        {'number?', o.time},
        {'UguiVector2?', o.window_size},
        {'boolean?', o.shift},
    })
end)

ugui.internal.register_validator('UguiCoreProperties', function(o)
    ugui.internal.validate_many({
        {'boolean', o.text_antialiased},
        {'UguiColorSource', o.text_color},
        {'number', o.font_size},
        {'string', o.font_name},
        {'number', o.icon_size},
        {'boolean', o.plaintext},
    })
end)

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
    assert((o.background_nineslice_source == nil) == (o.background_nineslice_center == nil),
        'background_nineslice_source and background_nineslice_center must be set together')
end)


ugui.internal.register_validator('UguiControl', function(o)
    ugui.internal.validate('table', o)
    assert(type(o.uid) == 'string' or (type(o.uid) == 'number' and o.uid == o.uid
        and math.abs(o.uid) ~= math.huge), 'expected uid to be a finite number or private resolved string')
    ugui.internal.validate('UguiControlProps', o)
    ugui.internal.validate('boolean?', o.is_enabled)
    ugui.internal.validate('number?', o.opacity)
    if not o.states then return end

    for state, props in pairs(o.states) do
        ugui.internal.validate('UguiVisualState', state)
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
