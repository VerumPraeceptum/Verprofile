--!strict

local DataType = require(script.Parent.DataType)

local EquippedSlot = setmetatable({}, { __index = DataType })
EquippedSlot.__index = EquippedSlot

function EquippedSlot.new(key: string, slots: { string }?)
	local self: any = setmetatable(DataType.new(key), EquippedSlot)
	self._slots = slots
	self._value = if slots then {} else nil
	return self
end

function EquippedSlot:_runSlot(slot: string?, current: string?, incoming: string?): boolean
	local s: any = self
	for _, guard in ipairs(s._guards) do
		local r: any = (guard :: any)(slot, current, incoming)
		if r == false then return false end
	end
	return true
end

function EquippedSlot:Equip(id: string, slot: string?): boolean
	local s: any = self
	if s._slots ~= nil then
		assert(slot ~= nil, "EquippedSlot multi-mode requires a slot")
		local current = s._value[slot]
		if not s:_runSlot(slot, current, id) then return false end
		s._value[slot] = id
		if s._write then s._write({ s._key, slot }, id) end
		s:_emit({ slot = slot, id = id })
	else
		local current = s._value
		if not s:_runSlot(nil, current, id) then return false end
		s._value = id
		if s._write then s._write({ s._key }, id) end
		s:_emit({ slot = nil, id = id })
	end
	return true
end

function EquippedSlot:Unequip(slot: string?): boolean
	local s: any = self
	if s._slots ~= nil then
		assert(slot ~= nil, "EquippedSlot multi-mode requires a slot")
		local current = s._value[slot]
		if not s:_runSlot(slot, current, nil) then return false end
		s._value[slot] = nil
		if s._write then s._write({ s._key, slot }, nil) end
		s:_emit({ slot = slot, id = nil })
	else
		local current = s._value
		if not s:_runSlot(nil, current, nil) then return false end
		s._value = nil
		if s._write then s._write({ s._key }, nil) end
		s:_emit({ slot = nil, id = nil })
	end
	return true
end

function EquippedSlot:IsEquipped(id: string): boolean
	local s: any = self
	if s._slots ~= nil then
		for _, equipped in pairs(s._value) do
			if equipped == id then return true end
		end
		return false
	end
	return s._value == id
end

function EquippedSlot:GetEquipped(slot: string?): any
	local s: any = self
	if s._slots ~= nil then
		return if slot then s._value[slot] else table.clone(s._value)
	end
	return s._value
end

function EquippedSlot:_clone(): any
	local s: any = self
	local c: any = setmetatable(DataType.new(s._key), EquippedSlot)
	c._slots = s._slots
	c._value = if s._slots then {} else nil
	for _, g in ipairs(s._guards) do
		table.insert(c._guards, g)
	end
	return c
end

function EquippedSlot:_getDefault(): any
	local s: any = self
	return if s._slots then {} else nil
end

function EquippedSlot:_load(value: any)
	local s: any = self
	if s._slots ~= nil then
		s._value = if type(value) == "table" then table.clone(value) else {}
	else
		s._value = if type(value) == "string" then value else nil
	end
end

return EquippedSlot
