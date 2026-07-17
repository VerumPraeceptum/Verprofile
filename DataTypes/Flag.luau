--!strict

local DataType = require(script.Parent.DataType)

local Flag = setmetatable({}, { __index = DataType })
Flag.__index = Flag

function Flag.new(key: string, default: boolean?)
	local self: any = setmetatable(DataType.new(key), Flag)
	self._default = if default ~= nil then default else false
	self._value = self._default
	return self
end

function Flag:Get(): boolean
	return (self :: any)._value
end

function Flag:Set(v: boolean): boolean
	local s: any = self
	local ok, resolved = s:_run(s._value, v)
	if not ok then return false end
	s._value = resolved :: boolean
	if s._write then s._write({ s._key }, resolved) end
	s:_emit(resolved)
	return true
end

function Flag:Toggle(): boolean
	local s: any = self
	return s:Set(not s._value)
end

function Flag:_clone(): any
	local s: any = self
	local c: any = setmetatable(DataType.new(s._key), Flag)
	c._default = s._default
	c._value = s._default
	for _, g in ipairs(s._guards) do
		table.insert(c._guards, g)
	end
	return c
end

function Flag:_getDefault(): any
	return (self :: any)._default
end

function Flag:_load(value: any)
	local s: any = self
	s._value = if type(value) == "boolean" then value else s._default
end

return Flag
