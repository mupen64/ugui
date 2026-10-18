--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

---@alias UguiFlexDirection 'row'|'row-reverse'|'column'|'column-reverse'
---@alias UguiFlexWrap 'nowrap'|'wrap'|'wrap-reverse'
---@alias UguiFlexJustify 'start'|'flex-start'|'end'|'flex-end'|'center'|'space-between'|'space-around'|'space-evenly'
---@alias UguiFlexAlign 'start'|'flex-start'|'end'|'flex-end'|'center'|'stretch'
---@alias UguiFlexAlignContent UguiFlexAlign|'space-between'|'space-around'|'space-evenly'
---@alias UguiFlexAlignSelf UguiFlexAlign|'auto'

---@class UguiLayoutParams
---@field _direction UguiFlexDirection
---@field _wrap UguiFlexWrap
---@field _gap number|UguiUnit
---@field _cross_gap number|UguiUnit
---@field _justify_content UguiFlexJustify
---@field _align_items UguiFlexAlign
---@field _align_content UguiFlexAlignContent
---@field _basis number|UguiUnit
---@field _grow number
---@field _shrink number
---@field _align_self UguiFlexAlignSelf
---Public API: don't construct this manually.
---Construct using `ugui.flex()`.

local flex_mt = {}
flex_mt.__index = flex_mt

local flex_directions = {row = true, ['row-reverse'] = true, column = true, ['column-reverse'] = true}
local flex_wraps = {nowrap = true, wrap = true, ['wrap-reverse'] = true}
local flex_justify = {
    start = true,
    ['end'] = true,
    center = true,
    ['space-between'] = true,
    ['space-around'] = true,
    ['space-evenly'] = true,
}
local flex_align = {start = true, ['end'] = true, center = true, stretch = true}
local flex_content = {
    start = true,
    ['end'] = true,
    center = true,
    stretch = true,
    ['space-between'] = true,
    ['space-around'] = true,
    ['space-evenly'] = true,
}
local flex_self = {auto = true, start = true, ['end'] = true, center = true, stretch = true}

---@param value any
---@param choices table<string, boolean>
---@param name string
---@return string
local function flex_choice(value, choices, name)
    if value == 'flex-start' then value = 'start' end
    if value == 'flex-end' then value = 'end' end
    assert(type(value) == 'string' and choices[value], 'invalid flex ' .. name)
    return value
end

---@param value any
---@param name string
local function flex_unit(value, name)
    assert(type(value) == 'number'
        or (type(value) == 'table' and getmetatable(value) == getmetatable(ugui.auto())),
        'expected flex ' .. name .. ' to be a number or UguiUnit')
end

---Sets the main-axis direction.
---@param value UguiFlexDirection
---@return UguiLayoutParams self
function flex_mt:direction(value)
    self._direction = flex_choice(value, flex_directions, 'direction')
    return self
end

---Sets wrapping.
---@param value boolean|UguiFlexWrap
---@return UguiLayoutParams self
function flex_mt:wrap(value)
    if type(value) == 'boolean' then value = value and 'wrap' or 'nowrap' end
    self._wrap = flex_choice(value, flex_wraps, 'wrap')
    return self
end

---Sets item and line gaps.
---@param value number|UguiUnit
---@param cross_gap number|UguiUnit? If `nil`, the same value is used for both axes.
---@return UguiLayoutParams self
function flex_mt:gap(value, cross_gap)
    flex_unit(value, 'gap')
    if cross_gap == nil then cross_gap = value end
    flex_unit(cross_gap, 'cross gap')
    self._gap, self._cross_gap = value, cross_gap
    return self
end

---Sets main-axis distribution of items.
---@param value UguiFlexJustify
---@return UguiLayoutParams self
function flex_mt:justify_content(value)
    self._justify_content = flex_choice(value, flex_justify, 'justify_content')
    return self
end

---Sets default cross-axis alignment of items.
---@param value UguiFlexAlign
---@return UguiLayoutParams self
function flex_mt:align_items(value)
    self._align_items = flex_choice(value, flex_align, 'align_items')
    return self
end

---Sets cross-axis distribution of wrapped lines.
---@param value UguiFlexAlignContent
---@return UguiLayoutParams self
function flex_mt:align_content(value)
    self._align_content = flex_choice(value, flex_content, 'align_content')
    return self
end

---Sets the initial main-axis content size before growing or shrinking.
---@param value number|UguiUnit Use ugui.auto() to derive the basis from dimensions or contents.
---@return UguiLayoutParams self
function flex_mt:basis(value)
    flex_unit(value, 'basis')
    self._basis = value
    return self
end

---Sets the item's growth factor.
---@param value number
---@return UguiLayoutParams self
function flex_mt:grow(value)
    assert(type(value) == 'number' and value >= 0, 'expected flex grow to be a non-negative number')
    self._grow = value
    return self
end

---Sets the item's shrink factor. Zero preserves its main size.
---@param value number
---@return UguiLayoutParams self
function flex_mt:shrink(value)
    assert(type(value) == 'number' and value >= 0, 'expected flex shrink to be a non-negative number')
    self._shrink = value
    return self
end

---Overrides the parent's item alignment. Auto inherits align_items.
---@param value UguiFlexAlignSelf
---@return UguiLayoutParams self
function flex_mt:align_self(value)
    self._align_self = flex_choice(value, flex_self, 'align_self')
    return self
end

---A flex layout. Can be configured using its methods.
---@return UguiLayoutParams
function ugui.flex()
    return setmetatable({
        _direction = 'row',
        _wrap = 'nowrap',
        _gap = 0,
        _cross_gap = 0,
        _justify_content = 'start',
        _align_items = 'stretch',
        _align_content = 'stretch',
        _basis = ugui.auto(),
        _grow = 0,
        _shrink = 1,
        _align_self = 'auto',
    }, flex_mt)
end
