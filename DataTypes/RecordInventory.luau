--!strict

local DataType = require(script.Parent.DataType)

local RecordInventory = setmetatable({}, { __index = DataType })
RecordInventory.__index = RecordInventory

function RecordInventory.new(key: string)
	local self: any = setmetatable(DataType.new(key), RecordInventory)
	self._value = {}
	return self
end

function RecordInventory:Has(id: string): boolean
	return (self :: any)._value[id] ~= nil
end

function RecordInventory:Get(id: string): any
	return (self :: any)._value[id]
end

function RecordInventory:GetOwned(): { [string]: any }
	return table.clone((self :: any)._value)
end

function RecordInventory:Count(): number
	local s: any = self
	local n = 0
	for _ in pairs(s._value) do
		n += 1
	end
	return n
end

function RecordInventory:Set(id: string, record: any): boolean
	local s: any = self
	s._value[id] = record
	if s._write then s._write({ s._key, id }, record) end
	s:_emit({ id = id, record = record })
	return true
end

function RecordInventory:Update(id: string, patchFn: (any) -> any): boolean
	local s: any = self
	local current = s._value[id]
	if current == nil then return false end
	local updated = patchFn(table.clone(current))
	s._value[id] = updated
	if s._write then s._write({ s._key, id }, updated) end
	s:_emit({ id = id, record = updated })
	return true
end

function RecordInventory:Remove(id: string): boolean
	local s: any = self
	if s._value[id] == nil then return false end
	s._value[id] = nil
	if s._write then s._write({ s._key, id }, nil) end
	s:_emit({ id = id, record = nil })
	return true
end

function RecordInventory:_clone(): any
	local s: any = self
	local c: any = setmetatable(DataType.new(s._key), RecordInventory)
	c._value = {}
	for _, g in ipairs(s._guards) do
		table.insert(c._guards, g)
	end
	return c
end

function RecordInventory:_getDefault(): any
	return {}
end

function RecordInventory:_load(value: any)
	local s: any = self
	s._value = if type(value) == "table" then table.clone(value) else {}
end

return RecordInventory
