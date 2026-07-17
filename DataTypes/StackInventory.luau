--!strict

local DataType = require(script.Parent.DataType)

local StackInventory = setmetatable({}, { __index = DataType })
StackInventory.__index = StackInventory

function StackInventory.new(key: string)
	local self: any = setmetatable(DataType.new(key), StackInventory)
	self._value = {}
	return self
end

function StackInventory:_runStack(id: string, current: number, incoming: number): (boolean, number)
	local s: any = self
	local resolved: number = incoming
	for _, guard in ipairs(s._guards) do
		local r: any = (guard :: any)(id, current, resolved)
		if r == false then return false, current end
		if r ~= nil then resolved = r :: number end
	end
	return true, resolved
end

function StackInventory:GetCount(id: string): number
	local s: any = self
	local v = s._value[id]
	if type(v) == "number" then return v end
	if v then return 1 end
	return 0
end

function StackInventory:Has(id: string): boolean
	return (self :: any):GetCount(id) > 0
end

function StackInventory:GetOwned(): { [string]: number }
	return table.clone((self :: any)._value)
end

function StackInventory:Add(id: string, count: number?): boolean
	local s: any = self
	local current = s:GetCount(id)
	local ok, resolved = s:_runStack(id, current, current + (count or 1))
	if not ok then return false end
	s._value[id] = if resolved > 0 then resolved else nil
	if s._write then s._write({ s._key, id }, s._value[id]) end
	s:_emit({ id = id, count = resolved })
	return true
end

function StackInventory:Remove(id: string, count: number?): boolean
	local s: any = self
	local current = s:GetCount(id)
	local ok, resolved = s:_runStack(id, current, math.max(0, current - (count or 1)))
	if not ok then return false end
	s._value[id] = if resolved > 0 then resolved else nil
	if s._write then s._write({ s._key, id }, s._value[id]) end
	s:_emit({ id = id, count = resolved })
	return true
end

function StackInventory:_clone(): any
	local s: any = self
	local c: any = setmetatable(DataType.new(s._key), StackInventory)
	c._value = {}
	for _, g in ipairs(s._guards) do
		table.insert(c._guards, g)
	end
	return c
end

function StackInventory:_getDefault(): any
	return {}
end

function StackInventory:_load(value: any)
	local s: any = self
	s._value = {}
	if type(value) ~= "table" then return end

	for id, v in pairs(value) do
		if type(v) == "number" then
			s._value[id] = v
		elseif v then
			s._value[id] = 1
		end
	end
end

return StackInventory
