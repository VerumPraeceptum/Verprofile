--!strict

local DataType = require(script.Parent.DataType)

local Currency = setmetatable({}, { __index = DataType })
Currency.__index = Currency

function Currency.new(key: string)
	local self: any = setmetatable(DataType.new(key), Currency)
	self._value = 0
	self:OnUpdate(function(_: any, incoming: any): any
		if (incoming :: number) < 0 then return 0 end
		return nil
	end)
	return self
end

function Currency:Get(): number
	return (self :: any)._value
end

function Currency:Set(n: number): boolean
	local s: any = self
	local ok, resolved = s:_run(s._value, n)
	if not ok then return false end
	s._value = resolved
	if s._write then s._write({ s._key }, resolved) end
	s:_emit(resolved)
	return true
end

function Currency:Add(n: number): boolean
	local s: any = self
	return s:Set(s._value + n)
end

function Currency:Subtract(n: number): boolean
	local s: any = self
	return s:Set(s._value - n)
end

function Currency:_clone(): any
	local s: any = self
	local c: any = setmetatable(DataType.new(s._key), Currency)
	c._value = 0
	for _, g in ipairs(s._guards) do
		table.insert(c._guards, g)
	end
	return c
end

function Currency:_getDefault(): any
	return 0
end

function Currency:_load(value: any)
	local s: any = self
	s._value = if type(value) == "number" then value else 0
end

return Currency
