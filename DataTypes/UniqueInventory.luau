--!strict

local DataType = require(script.Parent.DataType)

local UniqueInventory = setmetatable({}, { __index = DataType })
UniqueInventory.__index = UniqueInventory

function UniqueInventory.new(key: string)
	local self: any = setmetatable(DataType.new(key), UniqueInventory)
	self._value = {}
	return self
end

function UniqueInventory:_runUnique(id: string, adding: boolean): boolean
	local s: any = self
	for _, guard in ipairs(s._guards) do
		local r: any = (guard :: any)(id, adding)
		if r == false then return false end
	end
	return true
end

function UniqueInventory:Has(id: string): boolean
	return (self :: any)._value[id] == true
end

function UniqueInventory:GetOwned(): { string }
	local s: any = self
	local result: { string } = {}
	for id in pairs(s._value) do
		table.insert(result, id)
	end
	return result
end

function UniqueInventory:Add(id: string): boolean
	local s: any = self
	if not s:_runUnique(id, true) then return false end
	s._value[id] = true
	if s._write then s._write({ s._key, id }, true) end
	s:_emit({ id = id, added = true })
	return true
end

function UniqueInventory:Remove(id: string): boolean
	local s: any = self
	if not s:_runUnique(id, false) then return false end
	s._value[id] = nil
	if s._write then s._write({ s._key, id }, nil) end
	s:_emit({ id = id, added = false })
	return true
end

function UniqueInventory:_clone(): any
	local s: any = self
	local c: any = setmetatable(DataType.new(s._key), UniqueInventory)
	c._value = {}
	for _, g in ipairs(s._guards) do
		table.insert(c._guards, g)
	end
	return c
end

function UniqueInventory:_getDefault(): any
	return {}
end

function UniqueInventory:_load(value: any)
	local s: any = self
	s._value = if type(value) == "table" then table.clone(value) else {}
end

return UniqueInventory
